// MODELS: plain data only. No Android calls, no UI, no rules.

/// Why an app was stopped by the blocker.
enum GateReason {
  /// Its daily limit is reached.
  limit,

  /// Focus mode is on and covers it.
  focus,
}

/// What the puzzle gate needs to show: which app was stopped and why.
class GateInfo {
  const GateInfo({
    required this.packageName,
    required this.appName,
    required this.reason,
    this.limitSeconds,
  });

  final String packageName;
  final String appName;
  final GateReason reason;

  /// The app's daily limit, when it has one.
  final int? limitSeconds;
}
