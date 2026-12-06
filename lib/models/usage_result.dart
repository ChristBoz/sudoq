// MODELS: plain data only. No Android calls, no UI, no rules.

/// The answer to "how was the phone used?".
///
/// It is either real data or an explanation of why there is none. This is
/// what keeps "no reading" from ever being shown as "0 minutes" (AC06).
sealed class UsageResult {
  const UsageResult();
}

/// Android returned usage data. Apps missing from [minutes] were not used.
class UsageData extends UsageResult {
  /// [seconds] is the exact time, used for limits. When it is left out,
  /// it is taken as [minutes] × 60.
  const UsageData(
    this.minutes, {
    Map<String, int>? seconds,
    this.launches = const {},
    this.unlocks = 0,
  }) : _seconds = seconds; // ignore: prefer_initializing_formals

  /// Package name -> whole minutes in the foreground, for charts and lists.
  final Map<String, int> minutes;

  final Map<String, int>? _seconds;

  /// Package name -> seconds in the foreground, for limits.
  Map<String, int> get seconds =>
      _seconds ?? {for (final e in minutes.entries) e.key: e.value * 60};

  int secondsFor(String packageName) =>
      _seconds?[packageName] ?? minutesFor(packageName) * 60;

  /// Package name -> how many times the app was opened.
  final Map<String, int> launches;

  /// How many times the phone was unlocked.
  final int unlocks;

  int minutesFor(String packageName) => minutes[packageName] ?? 0;
  int launchesFor(String packageName) => launches[packageName] ?? 0;
}

/// There is no usage data to show.
class UsageUnavailable extends UsageResult {
  const UsageUnavailable(this.reason);

  final UsageProblem reason;
}

enum UsageProblem {
  /// The user has not switched on "Usage access" for suDOq.
  noPermission,

  /// Access is on, but Android returned nothing for this period.
  noData,

  /// Reading usage failed (for example, not running on Android).
  error,
}
