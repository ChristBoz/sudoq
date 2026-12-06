import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/time_format.dart';

void main() {
  test('durations', () {
    expect(formatMinutes(0), '0m');
    expect(formatMinutes(45), '45m');
    expect(formatMinutes(60), '1h');
    expect(formatMinutes(135), '2h 15m');
  });

  test('durations with seconds', () {
    expect(formatDuration(0), '0s');
    expect(formatDuration(30), '30s');
    expect(formatDuration(45 * 60), '45m');
    expect(formatDuration(3600), '1h');
    expect(formatDuration(3600 + 30 * 60 + 15), '1h 30m 15s');
    expect(formatDuration(3600 + 15), '1h 15s');
  });

  test('times of day', () {
    expect(formatClock(0), '00:00');
    expect(formatClock(9 * 60 + 5), '09:05');
    expect(formatClock(23 * 60 + 59), '23:59');
  });

  test('weekday labels', () {
    expect(weekdayLabel(DateTime(2026, 11, 16)), 'Mon');
    expect(weekdayLabel(DateTime(2026, 11, 22)), 'Sun');
  });
}
