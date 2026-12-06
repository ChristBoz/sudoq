import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  group('the list of apps used', () {
    test('is sorted by time, most used first', () async {
      final t = TestApp()
        ..usage.minutes = {'app.video': 20, 'app.social': 45, 'app.chat': 5};
      await t.state.start();

      final apps = t.state.rank(t.state.todayMinutes!);
      expect(apps.map((a) => a.packageName), [
        'app.social',
        'app.video',
        'app.chat',
      ]);
    });

    test('leaves out home screens, system screens and unused apps', () async {
      final t = TestApp()
        ..usage.minutes = {
          'app.video': 20,
          'com.android.launcher': 300, // not an app the user "uses"
          'app.social': 0,
        };
      await t.state.start();

      final minutes = t.state.todayMinutes!;
      expect(t.state.rank(minutes).map((a) => a.packageName), ['app.video']);
      expect(t.state.totalOf(minutes), 20);
    });

    test('shows names, falling back to the package name', () async {
      final t = TestApp();
      await t.state.start();

      expect(t.state.appName('app.video'), 'Video');
      expect(t.state.appName('unknown.app'), 'unknown.app');
    });

    test('AC06: no reading gives no list, not an empty one', () async {
      final t = TestApp()..usage.access = false;
      await t.state.start();

      expect(t.state.todayMinutes, isNull);
      expect(t.state.unlocksToday, isNull);
      expect(t.state.launchesToday('app.video'), isNull);
    });
  });

  group('counts', () {
    test('unlocks and times opened come from the reading', () async {
      final t = TestApp()
        ..usage.minutes = {'app.video': 20}
        ..usage.launches = {'app.video': 7}
        ..usage.unlocks = 31;
      await t.state.start();

      expect(t.state.unlocksToday, 31);
      expect(t.state.launchesToday('app.video'), 7);
      expect(t.state.launchesToday('app.social'), 0);
    });
  });

  group('today by hour', () {
    test('always has 24 values', () async {
      final t = TestApp(now: DateTime(2026, 11, 14, 15, 0))
        ..usage.hourly = [0, 0, 0, 0, 0, 0, 0, 0, 5, 30, 12];
      await t.state.start();

      final hours = await t.state.hourlyToday(packageName: 'app.video');
      expect(hours, hasLength(24));
      expect(hours![9], 30);
      expect(hours[23], 0);
    });

    test('is unavailable without usage access', () async {
      final t = TestApp()..usage.access = false;
      await t.state.start();
      expect(await t.state.hourlyToday(), isNull);
    });

    test('is hidden for the rest of the day after deleting history', () async {
      final t = TestApp(now: DateTime(2026, 11, 14, 15, 0))
        ..usage.hourly = List.filled(15, 10);
      await t.state.start();
      await t.state.clearUsageHistory();

      expect(await t.state.hourlyToday(), isNull);
    });
  });

  group('limits from an app page', () {
    test('setting a limit starts monitoring the app', () async {
      final t = TestApp();
      await t.state.completeOnboarding();
      await t.state.setLimitFor('app.social', 'Social', 30 * 60);

      expect(t.state.trackedApps.single.name, 'Social');
      expect(t.state.trackedApps.single.limitSeconds, 30 * 60);
      expect(t.blocker.rules['app.social']!.limitSeconds, 30 * 60);
    });

    test('removing the limit stops monitoring and blocking it', () async {
      final t = TestApp();
      await t.trackVideo(limit: 45);
      await t.state.removeLimit('app.video');

      expect(t.state.trackedApps, isEmpty);
      expect(t.blocker.rules, isEmpty);
    });
  });

  group('theme', () {
    test('the choice is saved', () async {
      final t = TestApp();
      await t.state.setThemeMode('dark');

      final restarted = t.newState();
      await restarted.loadSaved();
      expect(restarted.themeMode, 'dark');
    });
  });
}
