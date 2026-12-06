// LOGIC: pure Dart rules. No Flutter, no Android, no storage.
// How durations and times of day are written on screen.

/// "2h 15m", "45m" or "0m".
String formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}

/// "1h 30m 15s", "45m", "30s", "0s". Parts that are 0 are left out.
String formatDuration(int seconds) {
  if (seconds <= 0) return '0s';
  final h = seconds ~/ 3600;
  final m = seconds % 3600 ~/ 60;
  final s = seconds % 60;
  return [if (h > 0) '${h}h', if (m > 0) '${m}m', if (s > 0) '${s}s'].join(' ');
}

/// Minutes after midnight as "09:00".
String formatClock(int minuteOfDay) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(minuteOfDay ~/ 60)}:${two(minuteOfDay % 60)}';
}

const List<String> weekdayShort = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// "Mon" for a date.
String weekdayLabel(DateTime day) => weekdayShort[day.weekday - 1];
