// MODELS: plain data only. No Android calls, no UI, no rules.

/// An app the user chose to monitor, with its daily limit.
class TrackedApp {
  TrackedApp({
    required this.packageName,
    required this.name,
    this.limitSeconds,
  });

  /// Android's unique id for the app, e.g. "com.instagram.android".
  final String packageName;

  /// The name shown to the user, e.g. "Instagram".
  final String name;

  /// Daily limit in seconds. Null = no limit set yet.
  int? limitSeconds;

  Map<String, dynamic> toJson() => {
    'package': packageName,
    'name': name,
    'limitSeconds': limitSeconds,
  };

  factory TrackedApp.fromJson(Map<String, dynamic> json) {
    // Older versions saved the limit in whole minutes under "limit".
    final oldMinutes = json['limit'] as int?;
    return TrackedApp(
      packageName: json['package'] as String,
      name: json['name'] as String? ?? json['package'] as String,
      limitSeconds:
          json['limitSeconds'] as int? ??
          (oldMinutes == null ? null : oldMinutes * 60),
    );
  }
}
