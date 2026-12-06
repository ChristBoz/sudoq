// MODELS: plain data only. No Android calls, no UI, no rules.

import 'focus_settings.dart';
import 'tracked_app.dart';

/// Everything the user chose, which must survive closing the app.
class AppSettings {
  AppSettings({
    this.onboarded = false,
    this.monitoringPaused = false,
    this.notificationsEnabled = true,
    this.blockingEnabled = true,
    this.themeMode = 'system',
    this.historyStartMs,
    List<TrackedApp>? tracked,
    FocusSettings? focus,
  }) : tracked = tracked ?? [],
       focus = focus ?? FocusSettings();

  /// True once the user finished the first-run screens.
  bool onboarded;

  /// True while the user paused warnings, notices and blocking (FR09).
  bool monitoringPaused;

  bool notificationsEnabled;

  /// True when opening an app past its limit requires solving a Sudoku.
  bool blockingEnabled;

  /// 'system', 'light' or 'dark'.
  String themeMode;

  /// Set when the user deletes their history: usage before this moment is
  /// never read again. Milliseconds since 1970, or null if never deleted.
  int? historyStartMs;

  /// The apps with a daily limit.
  final List<TrackedApp> tracked;

  final FocusSettings focus;

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'monitoringPaused': monitoringPaused,
    'notificationsEnabled': notificationsEnabled,
    'blockingEnabled': blockingEnabled,
    'themeMode': themeMode,
    'historyStartMs': historyStartMs,
    'tracked': [for (final app in tracked) app.toJson()],
    'focus': focus.toJson(),
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    onboarded: json['onboarded'] as bool? ?? false,
    monitoringPaused: json['monitoringPaused'] as bool? ?? false,
    notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
    blockingEnabled: json['blockingEnabled'] as bool? ?? true,
    themeMode: json['themeMode'] as String? ?? 'system',
    historyStartMs: json['historyStartMs'] as int?,
    tracked: [
      for (final app in json['tracked'] as List? ?? const [])
        TrackedApp.fromJson(Map<String, dynamic>.from(app as Map)),
    ],
    focus: json['focus'] == null
        ? null
        : FocusSettings.fromJson(
            Map<String, dynamic>.from(json['focus'] as Map),
          ),
  );
}
