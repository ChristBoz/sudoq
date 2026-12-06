import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/focus_logic.dart';
import 'package:sudoq/models/focus_settings.dart';

// 2026-11-16 is a Monday.
final monday = DateTime(2026, 11, 16);
DateTime at(DateTime day, int hour, [int minute = 0]) =>
    DateTime(day.year, day.month, day.day, hour, minute);

FocusSettings schedule({
  int start = 9 * 60,
  int end = 17 * 60,
  Set<int> days = const {1, 2, 3, 4, 5},
  bool enabled = true,
}) => FocusSettings(
  scheduleEnabled: enabled,
  startMinute: start,
  endMinute: end,
  days: {...days},
  packages: {'app.video'},
);

void main() {
  group('schedule during the day', () {
    test('is on inside the window, off outside it', () {
      final focus = schedule();
      expect(isScheduleActive(focus, at(monday, 8, 59)), isFalse);
      expect(isScheduleActive(focus, at(monday, 9, 0)), isTrue);
      expect(isScheduleActive(focus, at(monday, 16, 59)), isTrue);
      expect(isScheduleActive(focus, at(monday, 17, 0)), isFalse);
    });

    test('only applies on the chosen days', () {
      final focus = schedule();
      final saturday = monday.add(const Duration(days: 5));
      expect(isScheduleActive(focus, at(saturday, 12)), isFalse);
    });

    test('is off when switched off', () {
      expect(
        isScheduleActive(schedule(enabled: false), at(monday, 12)),
        isFalse,
      );
    });

    test('an empty window (start = end) is never on', () {
      final focus = schedule(start: 600, end: 600);
      expect(isScheduleActive(focus, at(monday, 10)), isFalse);
    });
  });

  group('schedule passing midnight (22:00 to 07:00)', () {
    final focus = schedule(start: 22 * 60, end: 7 * 60, days: {1});
    final tuesday = monday.add(const Duration(days: 1));

    test('is on from the start time on the chosen day', () {
      expect(isScheduleActive(focus, at(monday, 21, 59)), isFalse);
      expect(isScheduleActive(focus, at(monday, 22, 0)), isTrue);
    });

    test('continues after midnight into the next morning', () {
      expect(isScheduleActive(focus, at(tuesday, 6, 59)), isTrue);
      expect(isScheduleActive(focus, at(tuesday, 7, 0)), isFalse);
    });

    test('does not start again the next evening', () {
      expect(isScheduleActive(focus, at(tuesday, 23)), isFalse);
    });

    test('the early morning of the chosen day itself is off', () {
      // Monday 03:00 would belong to Sunday night, which is not chosen.
      expect(isScheduleActive(focus, at(monday, 3)), isFalse);
    });
  });

  group('session started by hand', () {
    test('is on until its end time', () {
      final focus = FocusSettings(
        packages: {'app.video'},
        sessionUntilMs: at(monday, 10, 30).millisecondsSinceEpoch,
      );
      expect(isSessionActive(focus, at(monday, 10, 29)), isTrue);
      expect(isSessionActive(focus, at(monday, 10, 30)), isFalse);
    });
  });

  group('focus mode as a whole', () {
    test('is on for a session even when the schedule is off', () {
      final focus = FocusSettings(
        packages: {'app.video'},
        sessionUntilMs: at(monday, 23).millisecondsSinceEpoch,
      );
      expect(isFocusActive(focus, at(monday, 22)), isTrue);
    });

    test('is never on with no apps chosen', () {
      final focus = schedule()..packages.clear();
      expect(isFocusActive(focus, at(monday, 12)), isFalse);
    });
  });
}
