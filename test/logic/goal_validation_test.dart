import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/goal_validation.dart';

void main() {
  group('AC05: invalid limits are refused', () {
    test('all zero or all empty', () {
      expect(validateDuration('0', '0', '0'), isNotNull);
      expect(validateDuration('', '', ''), isNotNull);
      expect(validateDuration(null, null, null), isNotNull);
    });

    test('text or negative numbers', () {
      expect(validateDuration('abc', '0', '0'), isNotNull);
      expect(validateDuration('0', '-5', '0'), isNotNull);
      expect(validateDuration('0', '1.5', '0'), isNotNull);
    });

    test('minutes or seconds above 59', () {
      expect(validateDuration('0', '60', '0'), isNotNull);
      expect(validateDuration('0', '0', '75'), isNotNull);
    });

    test('more than 24 hours', () {
      expect(validateDuration('24', '0', '1'), isNotNull);
      expect(validateDuration('25', '0', '0'), isNotNull);
    });
  });

  group('valid limits', () {
    test('empty boxes count as 0', () {
      expect(validateDuration('', '45', ''), isNull);
      expect(durationSeconds('', '45', ''), 45 * 60);
    });

    test('hours, minutes and seconds add up', () {
      expect(validateDuration('1', '30', '15'), isNull);
      expect(durationSeconds('1', '30', '15'), 3600 + 30 * 60 + 15);
    });

    test('seconds alone, and stray spaces', () {
      expect(validateDuration(' ', '', ' 30 '), isNull);
      expect(durationSeconds(' ', '', ' 30 '), 30);
    });

    test('exactly 24 hours is allowed', () {
      expect(validateDuration('24', '0', '0'), isNull);
      expect(durationSeconds('24', '0', '0'), maxLimitSeconds);
    });
  });
}
