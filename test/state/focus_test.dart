import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  test('a session blocks the chosen apps until it ends', () async {
    final t = TestApp(now: DateTime(2026, 11, 16, 10, 0));
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    expect(t.state.focusActive, isFalse);

    await t.state.startFocusSession(30);
    expect(t.state.focusActive, isTrue);
    expect(t.state.focusSessionEnds, DateTime(2026, 11, 16, 10, 30));

    t.setNow(DateTime(2026, 11, 16, 10, 31));
    expect(t.state.focusActive, isFalse);
    expect(t.state.focusSessionEnds, isNull);
  });

  test('ending a session early switches focus mode off', () async {
    final t = TestApp(now: DateTime(2026, 11, 16, 10, 0));
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    await t.state.startFocusSession(60);
    await t.state.stopFocusSession();

    expect(t.state.focusActive, isFalse);
  });

  test('the schedule follows its window and days', () async {
    // 2026-11-16 is a Monday; the default schedule is Mon-Fri 09:00-17:00.
    final t = TestApp(now: DateTime(2026, 11, 16, 12, 0));
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    await t.state.setFocusScheduleEnabled(true);
    expect(t.state.focusActive, isTrue);

    await t.state.setFocusDay(1, false); // not on Mondays
    expect(t.state.focusActive, isFalse);

    await t.state.setFocusDay(1, true);
    await t.state.setFocusWindow(startMinute: 13 * 60);
    expect(t.state.focusActive, isFalse); // starts at 13:00 now
  });

  test('the blocker is told about every change', () async {
    final t = TestApp(now: DateTime(2026, 11, 16, 10, 0));
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    await t.state.setFocusApp('app.social', true);
    await t.state.setFocusApp('app.social', false);
    await t.state.setFocusScheduleEnabled(true);
    await t.state.setFocusWindow(startMinute: 8 * 60, endMinute: 12 * 60);
    await t.state.startFocusSession(15);

    final sent = t.blocker.focus;
    expect(sent.packages, {'app.video'});
    expect(sent.scheduleEnabled, isTrue);
    expect(sent.startMinute, 8 * 60);
    expect(sent.endMinute, 12 * 60);
    expect(
      sent.sessionUntilMs,
      DateTime(2026, 11, 16, 10, 15).millisecondsSinceEpoch,
    );
  });

  test(
    'focus mode needs no limit: the blocker runs with focus apps only',
    () async {
      final t = TestApp();
      await t.state.completeOnboarding();
      await t.state.setFocusApp('app.video', true);

      expect(t.blocker.enabled, isTrue);
      expect(t.blocker.rules, isEmpty);
      expect(t.blocker.focus.packages, {'app.video'});
    },
  );

  test('focus settings survive a restart', () async {
    final t = TestApp();
    await t.state.completeOnboarding();
    await t.state.setFocusApp('app.video', true);
    await t.state.setFocusScheduleEnabled(true);
    await t.state.setFocusDay(6, true);

    final restarted = t.newState();
    await restarted.loadSaved();
    expect(restarted.focus.packages, {'app.video'});
    expect(restarted.focus.scheduleEnabled, isTrue);
    expect(restarted.focus.days, {1, 2, 3, 4, 5, 6});
  });
}
