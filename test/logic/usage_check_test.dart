import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/usage_check.dart';
import 'package:sudoq/models/app_event.dart';
import 'package:sudoq/models/day_flags.dart';
import 'package:sudoq/models/tracked_app.dart';

void main() {
  final video = TrackedApp(packageName: 'app.video', name: 'Video')
    ..limitSeconds = 45 * 60;
  final social = TrackedApp(packageName: 'app.social', name: 'Social')
    ..limitSeconds = 30 * 60;
  final noGoal = TrackedApp(packageName: 'app.game', name: 'Game');

  DayFlags fresh() => DayFlags(day: '2026-11-14');

  test('each app is judged against its own goal', () {
    final outcome = evaluateUsage(
      tracked: [video, social, noGoal],
      seconds: {
        'app.video': 36 * 60,
        'app.social': 30 * 60,
        'app.game': 500 * 60,
      },
      flags: fresh(),
    );

    expect(outcome.events, hasLength(2));
    expect(outcome.events[0].app, video);
    expect(outcome.events[0].event, AppEvent.warning80);
    expect(outcome.events[0].usedSeconds, 36 * 60);
    expect(outcome.events[1].app, social);
    expect(outcome.events[1].event, AppEvent.limitReached);
  });

  test('what was triggered is recorded in the returned flags', () {
    final outcome = evaluateUsage(
      tracked: [video, social],
      seconds: {'app.video': 36 * 60, 'app.social': 30 * 60},
      flags: fresh(),
    );

    expect(outcome.flags.warned, {'app.video', 'app.social'});
    expect(outcome.flags.notified, {'app.social'});
  });

  test('a second check with the same usage triggers nothing', () {
    final seconds = {'app.video': 36 * 60};
    final first = evaluateUsage(
      tracked: [video],
      seconds: seconds,
      flags: fresh(),
    );
    final second = evaluateUsage(
      tracked: [video],
      seconds: seconds,
      flags: first.flags,
    );

    expect(second.events, isEmpty);
  });

  test('the flags passed in are not modified', () {
    final flags = fresh();
    evaluateUsage(
      tracked: [video],
      seconds: {'app.video': 45 * 60},
      flags: flags,
    );
    expect(flags.warned, isEmpty);
    expect(flags.notified, isEmpty);
  });

  test('apps missing from the usage map count as 0 minutes', () {
    final outcome = evaluateUsage(
      tracked: [video],
      seconds: const {},
      flags: fresh(),
    );
    expect(outcome.events, isEmpty);
  });
}
