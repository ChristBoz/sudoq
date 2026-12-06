// STATE: the single place the screens read from and write to.
// It holds what is currently true, asks the services to load and save,
// and tells the UI to redraw. Rules live in logic/, Android in services/.

import 'package:flutter/foundation.dart';

import '../logic/day_rollover.dart';
import '../logic/focus_logic.dart';
import '../logic/goal_suggestion.dart';
import '../logic/usage_check.dart';
import '../models/app_settings.dart';
import '../models/day_flags.dart';
import '../models/day_usage.dart';
import '../models/focus_settings.dart';
import '../models/gate_info.dart';
import '../models/installed_app.dart';
import '../models/tracked_app.dart';
import '../models/usage_result.dart';
import '../services/background_service.dart';
import '../services/blocker_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/usage_monitor.dart';
import '../services/usage_service.dart';

/// One line of a usage list: an app and its minutes.
typedef AppMinutes = ({String packageName, int minutes});

class AppState extends ChangeNotifier {
  AppState({
    required UsageService usage,
    required StorageService storage,
    required this._notifications,
    required this._background,
    required this._blocker,
    DateTime Function()? clock,
  }) : _usage = usage,
       _storage = storage,
       _clock = clock ?? DateTime.now,
       _monitor = UsageMonitor(usage: usage, storage: storage);

  final UsageService _usage;
  final StorageService _storage;
  final NotificationService _notifications;
  final BackgroundService _background;
  final BlockerService _blocker;
  final DateTime Function() _clock;
  final UsageMonitor _monitor;

  AppSettings _settings = AppSettings();
  DayFlags? _flags;
  Future<List<TriggeredEvent>>? _refreshing;
  final Map<String, Future<Uint8List?>> _icons = {};
  Map<String, String> _names = {};

  // ---- Settings the screens read -----------------------------------------

  bool get onboarded => _settings.onboarded;
  bool get monitoringPaused => _settings.monitoringPaused;
  bool get notificationsEnabled => _settings.notificationsEnabled;

  /// Whether opening a blocked app requires solving a Sudoku.
  bool get blockingEnabled => _settings.blockingEnabled;

  /// 'system', 'light' or 'dark'.
  String get themeMode => _settings.themeMode;

  /// The apps with a daily limit.
  List<TrackedApp> get trackedApps => List.unmodifiable(_settings.tracked);

  FocusSettings get focus => _settings.focus;

  // ---- Permissions -------------------------------------------------------

  /// Whether "Usage access" is switched on in Android settings.
  bool usageAccessGranted = false;

  /// Whether "Display over other apps" is switched on. The blocker cannot
  /// bring the puzzle to the front without it.
  bool overlayGranted = false;

  /// Whether battery optimisation is off for suDOq. When it is on, the
  /// phone may stop the blocker and the Sudoku silently stops appearing.
  bool batteryUnrestricted = true;

  /// True when blocking is wanted but the battery saver could stop it.
  bool get batteryRisk =>
      blockingEnabled &&
      !monitoringPaused &&
      !batteryUnrestricted &&
      (trackedApps.any((a) => a.limitSeconds != null) ||
          focus.packages.isNotEmpty);

  Future<void> openBatterySettings() => _blocker.openBatterySettings();

  // ---- Usage -------------------------------------------------------------

  /// Today's usage, or the reason there is none.
  UsageResult usage = const UsageUnavailable(UsageProblem.noPermission);

  /// Apps on the phone. Null until loaded.
  List<InstalledApp>? installedApps;

  /// The six days before today. Null until loaded.
  List<DayUsage>? pastDays;

  /// Demo mode lets a presenter add clearly labelled simulated minutes.
  /// It is never saved and is off after every restart.
  bool demoMode = false;
  final Map<String, int> _simulated = {};

  bool isTracked(String packageName) =>
      _settings.tracked.any((app) => app.packageName == packageName);

  TrackedApp? trackedApp(String packageName) {
    for (final app in _settings.tracked) {
      if (app.packageName == packageName) return app;
    }
    return null;
  }

  /// The name to show for a package.
  String appName(String packageName) =>
      _names[packageName] ?? trackedApp(packageName)?.name ?? packageName;

  /// The app's icon as PNG bytes. Each icon is fetched once.
  Future<Uint8List?> iconFor(String packageName) =>
      _icons.putIfAbsent(packageName, () => _usage.appIcon(packageName));

  int simulatedMinutes(String packageName) => _simulated[packageName] ?? 0;

  /// Minutes to show for an app today, or null when there is no reading
  /// (AC06: missing data is never shown as 0 minutes).
  int? minutesToday(String packageName) {
    final simulated = simulatedMinutes(packageName);
    final reading = usage;
    if (reading is UsageData) {
      return reading.minutesFor(packageName) + simulated;
    }
    return simulated > 0 ? simulated : null;
  }

  /// Seconds used today, for comparing with a limit, or null when there
  /// is no reading.
  int? secondsToday(String packageName) {
    final simulated = simulatedMinutes(packageName) * 60;
    final reading = usage;
    if (reading is UsageData) {
      return reading.secondsFor(packageName) + simulated;
    }
    return simulated > 0 ? simulated : null;
  }

  /// How many times an app was opened today, or null without a reading.
  int? launchesToday(String packageName) {
    final reading = usage;
    return reading is UsageData ? reading.launchesFor(packageName) : null;
  }

  /// How many times the phone was unlocked today, or null without a
  /// reading.
  int? get unlocksToday {
    final reading = usage;
    return reading is UsageData ? reading.unlocks : null;
  }

  /// Today's minutes for every app, including simulated minutes, or null
  /// when there is no reading.
  Map<String, int>? get todayMinutes {
    final reading = usage;
    if (reading is! UsageData && _simulated.isEmpty) return null;
    final minutes = <String, int>{if (reading is UsageData) ...reading.minutes};
    for (final entry in _simulated.entries) {
      minutes[entry.key] = (minutes[entry.key] ?? 0) + entry.value;
    }
    return minutes;
  }

  /// The apps used in [minutes], most used first. Home screens, system
  /// screens and suDOq itself are left out.
  List<AppMinutes> rank(Map<String, int> minutes) {
    final apps = <AppMinutes>[
      for (final entry in minutes.entries)
        if (entry.value > 0 && _isRealApp(entry.key))
          (packageName: entry.key, minutes: entry.value),
    ];
    apps.sort((a, b) {
      final byMinutes = b.minutes.compareTo(a.minutes);
      return byMinutes != 0
          ? byMinutes
          : appName(a.packageName).compareTo(appName(b.packageName));
    });
    return apps;
  }

  /// Total screen time in [minutes], counting the same apps as [rank].
  int totalOf(Map<String, int> minutes) =>
      rank(minutes).fold(0, (sum, app) => sum + app.minutes);

  /// The last seven days, oldest first, ending with today. Null until
  /// the past days are loaded.
  List<DayUsage>? get week {
    final past = pastDays;
    if (past == null) return null;
    return [
      ...past,
      DayUsage(day: startOfDay(_clock()), minutes: todayMinutes),
    ];
  }

  /// Minutes used in each hour of today (24 values), for one app or for
  /// all apps. Null when there is no reading.
  Future<List<int>?> hourlyToday({String? packageName}) async {
    final now = _clock();
    final midnight = startOfDay(now);
    final deletedToday =
        (_settings.historyStartMs ?? 0) > midnight.millisecondsSinceEpoch;
    if (deletedToday) return null; // would count usage that was deleted

    final packages = packageName != null ? [packageName] : _names.keys.toList();
    final slices = await _usage.hourlyUsage(midnight, now, packages: packages);
    if (slices == null) return null;
    return [for (var hour = 0; hour < 24; hour++) _at(slices, hour)];
  }

  int _at(List<int> values, int index) =>
      index < values.length ? values[index] : 0;

  bool _isRealApp(String packageName) {
    final installed = installedApps;
    if (installed == null || installed.isEmpty) return true;
    return _names.containsKey(packageName);
  }

  // ---- Goal suggestion ---------------------------------------------------

  /// A limit to offer in the editor, in seconds, or null if there is not enough
  /// history yet (FR05).
  int? suggestedGoal(String packageName) {
    final minutes = suggestGoal(_pastMinutes(packageName));
    return minutes == null ? null : minutes * 60;
  }

  /// The recent daily average behind [suggestedGoal].
  int recentAverage(String packageName) =>
      averageMinutes(_pastMinutes(packageName));

  int observedDays(String packageName) => _pastMinutes(packageName).length;

  List<int> _pastMinutes(String packageName) => [
    for (final day in pastDays ?? const <DayUsage>[])
      if (day.minutes != null) day.minutes![packageName] ?? 0,
  ];

  // ---- Starting up -------------------------------------------------------

  /// Loads what was saved. Fast, so it runs before the first screen.
  Future<void> loadSaved() async {
    _settings = await _storage.loadSettings();
    notifyListeners();
  }

  /// Starts notifications, the background check and the blocker, then
  /// reads usage. Returns warnings that became due while the app was
  /// closed.
  Future<List<TriggeredEvent>> start({NotificationTapHandler? onTap}) async {
    await _notifications.init(onTap: onTap);
    await _syncBackground();
    await _syncBlocker();
    final events = await refresh();
    // Names, icons and the week chart arrive after the first numbers.
    await loadInstalledApps();
    await loadPastDays();
    return events;
  }

  /// Re-reads permissions and today's usage, and applies the limit rules.
  ///
  /// Returns the warnings and notices to show now. Each is returned only
  /// once per app per day.
  Future<List<TriggeredEvent>> refresh() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<List<TriggeredEvent>> _doRefresh() async {
    final result = await _monitor.check(
      _clock(),
      settings: _settings,
      extraMinutes: _simulated,
    );
    usageAccessGranted = result.hasAccess;
    usage = result.usage;
    _flags = result.flags;
    overlayGranted = await _blocker.hasOverlayPermission();
    batteryUnrestricted = await _blocker.isBatteryUnrestricted();
    notifyListeners();
    return _settings.notificationsEnabled ? result.events : const [];
  }

  /// Loads the six days before today for the charts.
  Future<void> loadPastDays() async {
    pastDays = await _monitor.pastDays(_clock(), _settings);
    notifyListeners();
  }

  Future<void> loadInstalledApps() async {
    final apps = await _usage.installedApps();
    installedApps = apps;
    _names = {for (final app in apps) app.packageName: app.name};
    notifyListeners();
  }

  Future<void> openUsageSettings() => _usage.openAccessSettings();
  Future<void> openOverlaySettings() => _blocker.openOverlaySettings();

  // ---- Onboarding and settings -------------------------------------------

  Future<void> completeOnboarding() async {
    _settings.onboarded = true;
    await _save();
    await _notifications.requestPermission();
    await _syncBackground();
  }

  Future<void> setMonitoringPaused(bool value) async {
    _settings.monitoringPaused = value;
    await _save();
    await _syncBackground();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _settings.notificationsEnabled = value;
    await _save();
    if (value) await _notifications.requestPermission();
  }

  Future<void> setBlockingEnabled(bool value) async {
    _settings.blockingEnabled = value;
    await _save();
  }

  Future<void> setThemeMode(String value) async {
    _settings.themeMode = value;
    await _save();
  }

  void setDemoMode(bool value) {
    demoMode = value;
    if (!value) _simulated.clear();
    notifyListeners();
    _syncBlocker();
  }

  // ---- Limits ------------------------------------------------------------

  /// Starts or stops monitoring an app (FR02).
  Future<void> setTracked(InstalledApp app, bool tracked) async {
    if (tracked && !isTracked(app.packageName)) {
      _settings.tracked.add(
        TrackedApp(packageName: app.packageName, name: app.name),
      );
    } else if (!tracked) {
      _settings.tracked.removeWhere((t) => t.packageName == app.packageName);
      _simulated.remove(app.packageName);
    }
    await _save();
  }

  /// Gives an app a daily limit, adding it to the monitored apps if
  /// needed (FR04). [seconds] is the limit; the caller validates it.
  Future<void> setLimitFor(String packageName, String name, int seconds) async {
    var app = trackedApp(packageName);
    if (app == null) {
      app = TrackedApp(packageName: packageName, name: name);
      _settings.tracked.add(app);
    }
    await setLimit(app, seconds);
  }

  /// Saves a new daily limit, in seconds, for a monitored app.
  Future<void> setLimit(TrackedApp app, int seconds) async {
    app.limitSeconds = seconds;

    // A new limit starts fresh: its warnings may be shown again today.
    final flags = flagsForToday(_flags, _clock()).copy()
      ..warned.remove(app.packageName)
      ..notified.remove(app.packageName);
    _flags = flags;
    await _storage.saveFlags(flags);
    await _save();
  }

  /// Removes an app's limit and stops monitoring it.
  Future<void> removeLimit(String packageName) async {
    _settings.tracked.removeWhere((t) => t.packageName == packageName);
    _simulated.remove(packageName);
    await _save();
  }

  /// Demo mode only: adds simulated minutes and returns what to show.
  Future<List<TriggeredEvent>> simulateUsage(TrackedApp app, int minutes) {
    _simulated[app.packageName] = simulatedMinutes(app.packageName) + minutes;
    _syncBlocker(); // the blocker counts simulated minutes too
    // If a check is already running, wait for it so the new minutes count.
    final running = _refreshing;
    if (running != null) return running.then((_) => refresh());
    return refresh();
  }

  /// FR09: deletes the usage suDOq holds and stops it from reading any
  /// usage from before this moment.
  Future<void> clearUsageHistory() async {
    final now = _clock();
    _settings.historyStartMs = now.millisecondsSinceEpoch;
    _simulated.clear();
    pastDays = null;
    _flags = DayFlags(day: dayKey(now));
    await _storage.saveSummaries({});
    await _storage.saveFlags(_flags!);
    await _save();
    await refresh();
    await loadPastDays();
  }

  // ---- Focus mode --------------------------------------------------------

  /// True while focus mode is blocking its apps right now.
  bool get focusActive => isFocusActive(_settings.focus, _clock());

  /// When the session started by hand ends, or null if none is running.
  DateTime? get focusSessionEnds => isSessionActive(_settings.focus, _clock())
      ? DateTime.fromMillisecondsSinceEpoch(_settings.focus.sessionUntilMs)
      : null;

  Future<void> setFocusScheduleEnabled(bool value) async {
    _settings.focus.scheduleEnabled = value;
    await _save();
  }

  /// Sets the daily window, in minutes after midnight.
  Future<void> setFocusWindow({int? startMinute, int? endMinute}) async {
    if (startMinute != null) _settings.focus.startMinute = startMinute;
    if (endMinute != null) _settings.focus.endMinute = endMinute;
    await _save();
  }

  /// Switches a weekday (1 = Monday ... 7 = Sunday) on or off.
  Future<void> setFocusDay(int day, bool value) async {
    value ? _settings.focus.days.add(day) : _settings.focus.days.remove(day);
    await _save();
  }

  /// Adds an app to focus mode, or removes it.
  Future<void> setFocusApp(String packageName, bool value) async {
    value
        ? _settings.focus.packages.add(packageName)
        : _settings.focus.packages.remove(packageName);
    await _save();
  }

  /// Starts focus mode now, for [minutes] minutes.
  Future<void> startFocusSession(int minutes) async {
    _settings.focus.sessionUntilMs = _clock()
        .add(Duration(minutes: minutes))
        .millisecondsSinceEpoch;
    await _save();
  }

  Future<void> stopFocusSession() async {
    _settings.focus.sessionUntilMs = 0;
    await _save();
  }

  // ---- Blocker -----------------------------------------------------------

  /// The app the blocker just stopped, if any. The puzzle must be shown
  /// for it. Asking clears it, so it is reported only once.
  Future<GateInfo?> takePendingGate() async {
    final gate = await _blocker.takePendingGate();
    if (gate == null) return null;
    return GateInfo(
      packageName: gate.packageName,
      appName: appName(gate.packageName),
      reason: gate.reason,
      limitSeconds: trackedApp(gate.packageName)?.limitSeconds,
    );
  }

  /// The puzzle was solved: the app can be used until the user leaves it.
  Future<void> passGate(String packageName) => _blocker.passGate(packageName);

  /// The user chose not to solve the puzzle: back to the home screen.
  Future<void> leaveGate() => _blocker.goHome();

  /// Sends the current limits and focus mode to the blocker and switches
  /// it on or off.
  Future<void> _syncBlocker() => _blocker.configure(
    enabled:
        _settings.onboarded &&
        _settings.blockingEnabled &&
        !_settings.monitoringPaused,
    historyStartMs: _settings.historyStartMs,
    rules: {
      for (final app in _settings.tracked)
        if (app.limitSeconds != null)
          app.packageName: BlockRule(
            limitSeconds: app.limitSeconds!,
            extraSeconds: simulatedMinutes(app.packageName) * 60,
          ),
    },
    focus: _settings.focus,
  );

  // ---- Helpers -----------------------------------------------------------

  /// Every change to the settings goes through here, so the saved copy
  /// and the blocker's rules never fall behind.
  Future<void> _save() async {
    notifyListeners();
    await _storage.saveSettings(_settings);
    await _syncBlocker();
  }

  /// The background check runs only after onboarding and while not paused.
  Future<void> _syncBackground() async {
    if (_settings.onboarded && !_settings.monitoringPaused) {
      await _background.start();
    } else {
      await _background.stop();
    }
  }
}

/// The one shared instance the screens use. Created in main().
late AppState appState;
