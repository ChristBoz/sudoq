import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/threshold_logic.dart';
import 'package:sudoq/models/app_event.dart';

/// [used] and [limit] are in seconds.
AppEvent check(
  int used,
  int? limit, {
  bool warned80 = false,
  bool notified100 = false,
}) => checkThreshold(
  usedSeconds: used,
  limitSeconds: limit,
  warned80: warned80,
  notified100: notified100,
);

void main() {
  test('no limit set: never an event', () {
    expect(check(50000, null), AppEvent.none);
  });

  test('below 80%: nothing', () {
    expect(check(35 * 60, 45 * 60), AppEvent.none);
  });

  test('AC02: 36 of 45 min is the 80% warning', () {
    expect(check(36 * 60, 45 * 60), AppEvent.warning80);
  });

  test('AC02: warning is not repeated the same day', () {
    expect(check(40 * 60, 45 * 60, warned80: true), AppEvent.none);
  });

  test('AC01: 45 of 45 min is limit reached', () {
    expect(check(45 * 60, 45 * 60, warned80: true), AppEvent.limitReached);
  });

  test('jumping straight past 100% reports limit reached, not the warning', () {
    expect(check(60 * 60, 45 * 60), AppEvent.limitReached);
  });

  test('limit reached is not repeated the same day', () {
    expect(
      check(90 * 60, 45 * 60, warned80: true, notified100: true),
      AppEvent.none,
    );
  });

  group('limits with seconds', () {
    // 1 min 30 s = 90 s; 80% of it is 72 s.
    test('one second short of the limit is not reached', () {
      expect(check(89, 90, warned80: true), AppEvent.none);
    });

    test('the exact second reaches the limit', () {
      expect(check(90, 90, warned80: true), AppEvent.limitReached);
    });

    test('the 80% warning is exact to the second', () {
      expect(check(71, 90), AppEvent.none);
      expect(check(72, 90), AppEvent.warning80);
    });

    test('a limit of a few seconds works', () {
      expect(check(5, 5, warned80: true), AppEvent.limitReached);
    });
  });
}
