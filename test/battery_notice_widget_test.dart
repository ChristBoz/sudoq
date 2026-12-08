import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/main.dart';
import 'package:sudoq/state/app_state.dart';

import 'fakes.dart';

void main() {
  // Found on a real phone: the app learns the battery status only after it
  // starts, and the banner kept showing the starting value.
  testWidgets('the battery banner appears once the status is known', (
    tester,
  ) async {
    final t = TestApp()..blocker.batteryUnrestricted = false;
    await t.trackVideo(limit: 45);
    appState = t.state;
    await t.state.loadSaved();
    await tester.pumpWidget(const SudoqApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Battery saver may stop blocking'), findsOneWidget);

    // The user sets battery use to Unrestricted and comes back.
    t.blocker.batteryUnrestricted = true;
    await t.state.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Battery saver may stop blocking'), findsNothing);
  });
}
