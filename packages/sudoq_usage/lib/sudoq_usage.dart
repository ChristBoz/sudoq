// DART SIDE OF THE KOTLIN BRIDGE.
// One method per Kotlin method, returning raw values. No app rules here:
// the app's services/ turn these into app models.

import 'package:flutter/services.dart';

/// One installed app, as reported by Android.
class RawInstalledApp {
  const RawInstalledApp({
    required this.packageName,
    required this.name,
    required this.category,
  });

  final String packageName;
  final String name;

  /// Android's ApplicationInfo.category: 0 game, 1 audio, 2 video, 3 image,
  /// 4 social, 5 news, 6 maps, 7 productivity, -1 not declared.
  final int category;
}

/// Raw usage between two moments.
class RawUsage {
  const RawUsage({
    required this.eventCount,
    required this.usageMs,
    required this.launches,
    required this.unlocks,
  });

  /// How many usage events Android returned. 0 = Android had no data.
  final int eventCount;

  /// Package name -> milliseconds in the foreground.
  final Map<String, int> usageMs;

  /// Package name -> how many times the app was opened.
  final Map<String, int> launches;

  /// How many times the phone was unlocked.
  final int unlocks;
}

/// An app the blocker just stopped, and why.
class RawGate {
  const RawGate({required this.packageName, required this.reason});

  final String packageName;

  /// "limit" (daily goal reached) or "focus" (focus mode is on).
  final String reason;
}

class SudoqUsage {
  static const _channel = MethodChannel('sudoq_usage');

  // ---- Usage ---------------------------------------------------------------

  /// Whether "Usage access" is switched on for this app.
  static Future<bool> hasUsageAccess() async =>
      await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;

  /// Opens the Android settings screen where the user grants usage access.
  static Future<void> openUsageSettings() =>
      _channel.invokeMethod<void>('openUsageSettings');

  /// Apps with a launcher icon, excluding this app and home-screen apps.
  static Future<List<RawInstalledApp>> getInstalledApps() async {
    final raw = await _channel.invokeListMethod<Map>('getInstalledApps') ?? [];
    return [
      for (final app in raw)
        RawInstalledApp(
          packageName: app['package'] as String,
          name: app['name'] as String,
          category: (app['category'] as int?) ?? -1,
        ),
    ];
  }

  /// Usage per app between [startMs] and [endMs] (milliseconds since 1970).
  static Future<RawUsage> getUsage({
    required int startMs,
    required int endMs,
  }) async {
    final raw = await _channel.invokeMapMethod<String, dynamic>('getUsage', {
      'start': startMs,
      'end': endMs,
    });
    Map<String, int> numbers(Object? value) => {
      for (final entry in ((value as Map?) ?? const {}).entries)
        entry.key as String: (entry.value as num).toInt(),
    };
    return RawUsage(
      eventCount: (raw?['eventCount'] as int?) ?? 0,
      usageMs: numbers(raw?['usageMs']),
      launches: numbers(raw?['launches']),
      unlocks: (raw?['unlocks'] as int?) ?? 0,
    );
  }

  /// Foreground milliseconds in each one-hour slice after [startMs].
  /// [packages] limits the count to those apps; null counts everything.
  static Future<List<int>> getHourlyUsage({
    required int startMs,
    required int endMs,
    List<String>? packages,
  }) async {
    final raw = await _channel.invokeListMethod<Object?>('getHourlyUsage', {
      'start': startMs,
      'end': endMs,
      'packages': packages,
    });
    return [for (final value in raw ?? const []) (value as num).toInt()];
  }

  /// An app's icon as PNG bytes, or null if the app is not found.
  static Future<Uint8List?> getAppIcon(String packageName, {int size = 96}) =>
      _channel.invokeMethod<Uint8List>('getAppIcon', {
        'package': packageName,
        'size': size,
      });

  // ---- Blocker -------------------------------------------------------------

  /// Whether "Display over other apps" is switched on for this app. The
  /// blocker needs it to bring the puzzle to the front.
  static Future<bool> hasOverlayPermission() async =>
      await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;

  /// Opens the Android screen where "Display over other apps" is granted.
  static Future<void> openOverlaySettings() =>
      _channel.invokeMethod<void>('openOverlaySettings');

  /// Whether battery optimisation is off for this app, so Android's
  /// battery saver will not stop the blocker in the background.
  static Future<bool> isBatteryUnrestricted() async =>
      await _channel.invokeMethod<bool>('isBatteryUnrestricted') ?? false;

  /// Opens this app's page in Android settings, to set battery usage to
  /// "Unrestricted".
  static Future<void> openBatterySettings() =>
      _channel.invokeMethod<void>('openBatterySettings');

  /// Saves the blocker's rules (see BlockerConfig.kt for the JSON shape)
  /// and starts or stops the background service to match.
  static Future<void> configureBlocker(String json) =>
      _channel.invokeMethod<void>('configureBlocker', {'json': json});

  /// The app the blocker just stopped, or null. Reading it clears it.
  static Future<RawGate?> takePendingGate() async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'takePendingGate',
    );
    final packageName = raw?['package'] as String?;
    if (packageName == null) return null;
    return RawGate(
      packageName: packageName,
      reason: raw?['reason'] as String? ?? 'limit',
    );
  }

  /// The puzzle for [packageName] was solved: allow the app until the user
  /// leaves it, and bring it back to the front.
  static Future<void> passGate(String packageName) =>
      _channel.invokeMethod<void>('passGate', {'package': packageName});

  /// Sends the user to the phone's home screen.
  static Future<void> goHome() => _channel.invokeMethod<void>('goHome');
}
