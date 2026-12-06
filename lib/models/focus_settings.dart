// MODELS: plain data only. No Android calls, no UI, no rules.

/// Focus mode: chosen apps need a Sudoku to open during a time window,
/// whatever their usage. The window is either a weekly schedule or a
/// one-off session started by hand.
class FocusSettings {
  FocusSettings({
    this.scheduleEnabled = false,
    this.startMinute = 9 * 60,
    this.endMinute = 17 * 60,
    Set<int>? days,
    Set<String>? packages,
    this.sessionUntilMs = 0,
  }) : days = days ?? {1, 2, 3, 4, 5},
       packages = packages ?? {};

  /// Whether the weekly schedule is switched on.
  bool scheduleEnabled;

  /// Start and end of the daily window, in minutes after midnight.
  /// An end before the start means the window passes midnight.
  int startMinute;
  int endMinute;

  /// Days the schedule applies to: 1 = Monday ... 7 = Sunday.
  final Set<int> days;

  /// The apps focus mode covers.
  final Set<String> packages;

  /// End of a session started by hand (milliseconds since 1970), or 0.
  int sessionUntilMs;

  Map<String, dynamic> toJson() => {
    'scheduleEnabled': scheduleEnabled,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'days': days.toList()..sort(),
    'apps': packages.toList()..sort(),
    'sessionUntilMs': sessionUntilMs,
  };

  factory FocusSettings.fromJson(Map<String, dynamic> json) => FocusSettings(
    scheduleEnabled: json['scheduleEnabled'] as bool? ?? false,
    startMinute: json['startMinute'] as int? ?? 9 * 60,
    endMinute: json['endMinute'] as int? ?? 17 * 60,
    days: {
      ...(json['days'] as List? ?? const [1, 2, 3, 4, 5]).cast<int>(),
    },
    packages: {...(json['apps'] as List? ?? const []).cast<String>()},
    sessionUntilMs: json['sessionUntilMs'] as int? ?? 0,
  );
}
