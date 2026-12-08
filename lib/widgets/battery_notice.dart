// WIDGETS: small reusable UI pieces. Reads one value from state to decide
// whether to show itself.

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'notice_card.dart';

/// Warns when the phone's battery saver could stop the blocker, which
/// would make the Sudoku silently stop appearing. Shows nothing otherwise.
class BatteryNotice extends StatelessWidget {
  const BatteryNotice({super.key});

  @override
  Widget build(BuildContext context) {
    // Listens to the state itself: being a const widget, it is not rebuilt
    // when the screen around it redraws, so without this it kept showing
    // the battery status from when the app started.
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (!appState.batteryRisk) return const SizedBox.shrink();
        return NoticeCard(
          title: 'Battery saver may stop blocking',
          body:
              'Your phone may close suDOq in the background, and then the '
              'Sudoku stops appearing. In the settings page that opens, tap '
              'Battery and choose Unrestricted.',
          actionLabel: 'Open battery settings',
          onAction: appState.openBatterySettings,
        );
      },
    );
  }
}
