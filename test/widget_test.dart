import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/sudoku_game.dart';
import 'package:sudoq/main.dart';
import 'package:sudoq/models/gate_info.dart';
import 'package:sudoq/state/app_state.dart';
import 'package:sudoq/widgets/sudoku_board.dart';

import 'fakes.dart';

/// Finds the solution of a puzzle by trying digits cell by cell.
List<List<int>> solve(SudokuGame puzzle) {
  final work = SudokuGame([
    for (final row in puzzle.cells) [...row],
  ]);
  bool fill(int index) {
    if (index == 16) return true;
    final r = index ~/ 4, c = index % 4;
    if (work.isClue(r, c)) return fill(index + 1);
    for (var value = 1; value <= 4; value++) {
      work.setCell(r, c, value);
      if (!work.hasConflict(r, c) && fill(index + 1)) return true;
    }
    work.setCell(r, c, 0);
    return false;
  }

  fill(0);
  return work.cells;
}

/// Starts the whole app on fakes.
Future<TestApp> pumpApp(WidgetTester tester, {TestApp? app}) async {
  final t = app ?? TestApp();
  appState = t.state;
  await t.state.loadSaved();
  await tester.pumpWidget(const SudoqApp());
  await tester.pumpAndSettle();
  return t;
}

/// An app that already went through onboarding.
Future<TestApp> onboarded({Map<String, int>? minutes}) async {
  final t = TestApp();
  if (minutes != null) t.usage.minutes = minutes;
  await t.state.completeOnboarding();
  return t;
}

/// Scrolls the current list down until [finder] is on screen. Lists only
/// build what is visible, so items further down do not exist until then.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Scrolls the current list back to its top.
Future<void> scrollToTop(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon));
  await tester.pumpAndSettle();
}

void main() {
  group('onboarding', () {
    testWidgets('asks for both permissions and opens Android settings', (
      tester,
    ) async {
      final t = await pumpApp(
        tester,
        app: TestApp()
          ..usage.access = false
          ..blocker.overlay = false,
      );

      await scrollTo(tester, find.text('Grant usage access'));
      await tester.tap(find.text('Grant usage access'));
      expect(t.usage.settingsOpened, isTrue);

      await scrollTo(tester, find.text('Allow display over other apps'));
      await tester.tap(find.text('Allow display over other apps'));
      expect(t.blocker.overlaySettingsOpened, isTrue);
    });

    testWidgets('FR01 + AC06: without access, a clear limited state', (
      tester,
    ) async {
      await pumpApp(tester, app: TestApp()..usage.access = false);

      await scrollTo(tester, find.text('Continue without these permissions'));
      await tester.tap(find.text('Continue without these permissions'));
      await tester.pumpAndSettle();

      expect(find.text('Usage data unavailable'), findsOneWidget);
      expect(find.text('No usage data'), findsOneWidget);
      expect(find.text('0m'), findsNothing); // a dash, never zero
    });
  });

  group('overview', () {
    testWidgets('shows total screen time and every app, most used first', (
      tester,
    ) async {
      final t = await onboarded(minutes: {'app.video': 75, 'app.social': 20});
      t.usage.unlocks = 12;
      await pumpApp(tester, app: t);

      expect(find.text('1h 35m'), findsWidgets); // total (and today's bar)
      expect(find.text('1h 15m'), findsOneWidget); // Video
      expect(find.text('12'), findsOneWidget); // unlocks

      final video = tester.getTopLeft(find.text('Video')).dy;
      final social = tester.getTopLeft(find.text('Social')).dy;
      expect(video, lessThan(social));
    });

    testWidgets('tapping an app opens its page', (tester) async {
      final t = await onboarded(minutes: {'app.video': 75});
      t.usage.launches = {'app.video': 7};
      t.usage.hourly = List.filled(15, 5);
      await pumpApp(tester, app: t);

      await tester.tap(find.text('Video'));
      await tester.pumpAndSettle();

      expect(find.text('Times opened'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Set limit'), findsOneWidget);

      await scrollTo(tester, find.text('Today by hour'));
      expect(find.text('Today by hour'), findsOneWidget);
    });
  });

  group('limits', () {
    testWidgets('AC07: with no limits, an empty state with an action', (
      tester,
    ) async {
      await pumpApp(tester, app: await onboarded());
      await openTab(tester, Icons.timer_outlined);

      expect(find.text('No limits yet.'), findsOneWidget);
      expect(find.text('Add a limit'), findsOneWidget);
    });

    testWidgets('FR02 + AC05: pick an app, invalid limits are refused', (
      tester,
    ) async {
      final t = await onboarded(minutes: {'app.video': 10});
      await pumpApp(tester, app: t);
      await openTab(tester, Icons.timer_outlined);

      await tester.tap(find.text('Add a limit'));
      await tester.pumpAndSettle();

      // Chat is messaging: not offered by default (FR02).
      expect(find.text('Social'), findsOneWidget);
      expect(find.text('Chat'), findsNothing);

      await tester.tap(find.text('Video'));
      await tester.pumpAndSettle();

      final hours = find.byKey(const ValueKey('limit-Hours'));
      final minutes = find.byKey(const ValueKey('limit-Minutes'));
      final seconds = find.byKey(const ValueKey('limit-Seconds'));

      // Nothing entered: refused.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('The limit must be greater than 0'), findsOneWidget);
      expect(t.state.trackedApps, isEmpty);

      // Minutes above 59: refused.
      await tester.enterText(minutes, '75');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Minutes and seconds must be 0 to 59'), findsOneWidget);
      expect(t.state.trackedApps, isEmpty);

      // 0 h 45 m 30 s: saved.
      await tester.enterText(hours, '0');
      await tester.enterText(minutes, '45');
      await tester.enterText(seconds, '30');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(t.state.trackedApps.single.limitSeconds, 45 * 60 + 30);
      expect(find.text('10m / 45m 30s'), findsOneWidget);
    });

    testWidgets('the editor opens on the current limit', (tester) async {
      final t = TestApp()..usage.minutes = {'app.video': 10};
      final app = await t.trackVideo();
      await t.state.setLimit(app, 3600 + 5 * 60 + 9);
      await pumpApp(tester, app: t);

      await tester.tap(find.text('Video').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit limit'));
      await tester.pumpAndSettle();

      String box(String label) => tester
          .widget<TextField>(find.byKey(ValueKey('limit-$label')))
          .controller!
          .text;
      expect([box('Hours'), box('Minutes'), box('Seconds')], ['1', '5', '9']);
    });

    testWidgets('AC01 + AC03 + AC04: limit notice opens Sudoku, usage kept', (
      tester,
    ) async {
      final t = TestApp()..usage.minutes = {'app.video': 45};
      await t.trackVideo(limit: 45);
      await pumpApp(tester, app: t);

      // Opening the app found the limit reached.
      expect(find.text('You reached your goal'), findsOneWidget);
      expect(find.text('View usage'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Play Sudoku'));
      await tester.pumpAndSettle();
      expect(find.text('Sudoku break'), findsOneWidget);

      final exit = find.text('Exit');
      await tester.ensureVisible(exit);
      await tester.tap(exit);
      await tester.pumpAndSettle();

      expect(find.text('45m / 45m'), findsOneWidget);
      expect(find.text('Daily limit reached'), findsOneWidget);
    });
  });

  group('focus mode', () {
    testWidgets('choose apps, then start a session', (tester) async {
      final t = await onboarded();
      await pumpApp(tester, app: t);
      await openTab(tester, Icons.do_not_disturb_on_outlined);

      expect(find.text('Focus mode is off'), findsOneWidget);

      await scrollTo(tester, find.text('Choose apps'));
      await tester.tap(find.text('Choose apps'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Video'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(t.state.focus.packages, {'app.video'});

      await scrollToTop(tester);
      await tester.tap(find.text('30m'));
      await tester.pumpAndSettle();

      expect(find.text('Focus mode is on'), findsOneWidget);
      expect(t.blocker.focus.sessionUntilMs, greaterThan(0));

      final end = find.text('End session');
      await tester.ensureVisible(end);
      await tester.tap(end);
      await tester.pumpAndSettle();
      await scrollToTop(tester);
      expect(t.state.focusActive, isFalse);
      expect(find.text('Focus mode is off'), findsOneWidget);
    });
  });

  group('the gate shown when a blocked app is opened', () {
    Future<TestApp> openBlockedApp(
      WidgetTester tester, {
      GateReason reason = GateReason.limit,
    }) async {
      final t = TestApp()..usage.minutes = {'app.video': 50};
      await t.trackVideo(limit: 45);
      await t.state.refresh(); // the limit notice was already shown earlier
      t.blocker.pendingGate = 'app.video';
      t.blocker.pendingReason = reason;
      await pumpApp(tester, app: t);
      return t;
    }

    testWidgets('the app cannot be continued until the puzzle is solved', (
      tester,
    ) async {
      final t = await openBlockedApp(tester);

      expect(find.text('Daily limit reached'), findsOneWidget);
      expect(find.text('Video is past its 45m daily limit.'), findsOneWidget);

      final button = find.widgetWithText(FilledButton, 'Continue to Video');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(t.blocker.passed, isEmpty);
    });

    testWidgets('"Check my answers" marks a wrong digit without a conflict', (
      tester,
    ) async {
      await openBlockedApp(tester);
      final game = tester.widget<SudokuBoard>(find.byType(SudokuBoard)).game;
      final answer = solve(game);

      // Find an empty cell and a digit that is wrong there but breaks no
      // rule yet: the kind of mistake that used to make puzzles unwinnable.
      (int, int, int)? trap;
      for (var r = 0; r < 4 && trap == null; r++) {
        for (var c = 0; c < 4 && trap == null; c++) {
          if (game.isClue(r, c)) continue;
          for (var v = 1; v <= 4; v++) {
            if (v == answer[r][c]) continue;
            game.cells[r][c] = v;
            final quiet = !game.hasConflict(r, c);
            game.cells[r][c] = 0;
            if (quiet) {
              trap = (r, c, v);
              break;
            }
          }
        }
      }
      if (trap == null) return; // this puzzle has no such trap

      final (r, c, v) = trap;
      await tester.ensureVisible(find.byKey(ValueKey('cell-$r-$c')));
      await tester.tap(find.byKey(ValueKey('cell-$r-$c')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('digit-$v')));
      await tester.pump();
      expect(find.text('$v✗'), findsNothing); // not marked until checked

      await tester.ensureVisible(find.byKey(const ValueKey('check')));
      await tester.tap(find.byKey(const ValueKey('check')));
      await tester.pump();

      expect(find.text('$v✗'), findsOneWidget);
      expect(
        find.text('1 digit is wrong. It is marked with ✗.'),
        findsOneWidget,
      );
    });

    testWidgets('a focus-mode block explains itself', (tester) async {
      await openBlockedApp(tester, reason: GateReason.focus);

      expect(find.text('Focus mode is on'), findsOneWidget);
      expect(
        find.text('Video is blocked while focus mode is on.'),
        findsOneWidget,
      );
    });

    testWidgets('solving the puzzle lets the app through', (tester) async {
      final t = await openBlockedApp(tester);

      // Work out the answer, then enter it through the buttons.
      final game = tester.widget<SudokuBoard>(find.byType(SudokuBoard)).game;
      final answer = solve(game);
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 4; c++) {
          if (game.isClue(r, c)) continue;
          final cell = find.byKey(ValueKey('cell-$r-$c'));
          await tester.ensureVisible(cell);
          await tester.tap(cell);
          await tester.pump();
          final digit = find.byKey(ValueKey('digit-${answer[r][c]}'));
          await tester.ensureVisible(digit);
          await tester.tap(digit);
          await tester.pump();
        }
      }

      final button = find.widgetWithText(FilledButton, 'Continue to Video');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(t.blocker.passed, ['app.video']);
      // The gate is closed; suDOq is back on the overview underneath.
      expect(find.text('Continue to Video'), findsNothing);
      expect(find.text('50m / 45m'), findsOneWidget);
    });

    testWidgets('"Leave" goes to the home screen without unblocking', (
      tester,
    ) async {
      final t = await openBlockedApp(tester);

      final leave = find.text('Leave Video');
      await tester.ensureVisible(leave);
      await tester.tap(leave);
      await tester.pumpAndSettle();

      expect(t.blocker.wentHome, 1);
      expect(t.blocker.passed, isEmpty);
    });

    testWidgets('the back button cannot skip the puzzle', (tester) async {
      final t = await openBlockedApp(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(t.blocker.wentHome, 1);
      expect(t.blocker.passed, isEmpty);
    });
  });
}
