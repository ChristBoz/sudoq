// LOGIC: pure Dart rules. No Flutter, no Android, no storage.
// Decides when focus mode applies. The Kotlin blocker has the same rule
// (BlockerConfig.Focus.isActive), because it must also work while the
// Flutter app is closed. If one changes, change the other.

import '../models/focus_settings.dart';

/// True while a session started by hand is still running.
bool isSessionActive(FocusSettings focus, DateTime now) =>
    focus.sessionUntilMs > now.millisecondsSinceEpoch;

/// True while the weekly schedule covers [now].
bool isScheduleActive(FocusSettings focus, DateTime now) {
  if (!focus.scheduleEnabled || focus.startMinute == focus.endMinute) {
    return false;
  }
  final minute = now.hour * 60 + now.minute;
  final today = now.weekday; // 1 = Monday ... 7 = Sunday
  final yesterday = today == 1 ? 7 : today - 1;

  if (focus.startMinute < focus.endMinute) {
    return focus.days.contains(today) &&
        minute >= focus.startMinute &&
        minute < focus.endMinute;
  }
  // The window passes midnight, e.g. 22:00 to 07:00: the part after
  // midnight belongs to the day it started on.
  return (focus.days.contains(today) && minute >= focus.startMinute) ||
      (focus.days.contains(yesterday) && minute < focus.endMinute);
}

/// True while focus mode is blocking its apps: there must be apps to
/// block, and either a session or the schedule must be active.
bool isFocusActive(FocusSettings focus, DateTime now) =>
    focus.packages.isNotEmpty &&
    (isSessionActive(focus, now) || isScheduleActive(focus, now));
