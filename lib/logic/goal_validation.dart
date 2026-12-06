// LOGIC: pure Dart rules. No Flutter, no Android, no storage.

/// The longest limit that can be set: a whole day.
const int maxLimitSeconds = 24 * 60 * 60;

/// Checks the hours, minutes and seconds typed into the limit editor
/// (AC05). Empty boxes count as 0.
///
/// Returns an error message to show, or null when they make a valid limit.
/// Rejects non-numeric text, negative numbers, minutes or seconds above
/// 59, a total of 0, and more than 24 hours.
String? validateDuration(String? hours, String? minutes, String? seconds) {
  final values = [hours, minutes, seconds].map(_parse).toList();
  if (values.contains(null)) return 'Use whole numbers only';

  final [h, m, s] = values.cast<int>();
  if (m > 59 || s > 59) return 'Minutes and seconds must be 0 to 59';

  final total = h * 3600 + m * 60 + s;
  if (total <= 0) return 'The limit must be greater than 0';
  if (total > maxLimitSeconds) return 'The limit cannot be more than 24 hours';
  return null;
}

/// The total in seconds. Call only after [validateDuration] returned null.
int durationSeconds(String? hours, String? minutes, String? seconds) =>
    _parse(hours)! * 3600 + _parse(minutes)! * 60 + _parse(seconds)!;

/// A non-negative whole number; an empty box is 0; anything else is null.
int? _parse(String? text) {
  final trimmed = (text ?? '').trim();
  if (trimmed.isEmpty) return 0;
  final value = int.tryParse(trimmed);
  return (value == null || value < 0) ? null : value;
}
