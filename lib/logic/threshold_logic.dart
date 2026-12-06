// LOGIC: pure Dart rules. No Flutter, no Android, no storage.
// Decides WHAT should happen; it never shows anything itself.

import '../models/app_event.dart';

/// Decides which event, if any, the current usage should trigger.
///
/// - 100% or more of the limit: [AppEvent.limitReached], once per day.
/// - 80% or more of the limit: [AppEvent.warning80], once per day.
/// - No limit set: always [AppEvent.none].
///
/// Both values are in seconds. The caller is responsible for remembering
/// that an event was shown (the [warned80] / [notified100] flags).
AppEvent checkThreshold({
  required int usedSeconds,
  required int? limitSeconds,
  required bool warned80,
  required bool notified100,
}) {
  if (limitSeconds == null || limitSeconds <= 0) return AppEvent.none;

  if (usedSeconds >= limitSeconds) {
    return notified100 ? AppEvent.none : AppEvent.limitReached;
  }

  // used / limit >= 80%, written with whole numbers to avoid rounding errors.
  if (usedSeconds * 5 >= limitSeconds * 4) {
    return warned80 ? AppEvent.none : AppEvent.warning80;
  }

  return AppEvent.none;
}
