// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import '../logic/sudoku_game.dart';
import '../logic/time_format.dart';
import '../models/gate_info.dart';
import '../state/app_state.dart';
import '../widgets/app_icon.dart';
import '../widgets/sudoku_board.dart';

/// The gate: shown when a blocked app is opened, either because its
/// daily limit is reached or because focus mode covers it.
///
/// The app can only be used again after this puzzle is solved, and only
/// until the user leaves it; opening it again brings a new puzzle. The
/// other way out is "Leave", which goes to the home screen.
class GateScreen extends StatefulWidget {
  const GateScreen({super.key, required this.gate});

  final GateInfo gate;

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen> {
  final _game = SudokuGame.random();

  Future<void> _continue() async {
    final navigator = Navigator.of(context);
    await appState.passGate(widget.gate.packageName);
    if (navigator.mounted) navigator.pop();
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    await appState.leaveGate();
    if (navigator.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final gate = widget.gate;
    final name = gate.appName;
    final limit = gate.limitSeconds;
    final solved = _game.isComplete;

    final (title, reason) = switch (gate.reason) {
      GateReason.focus => (
        'Focus mode is on',
        '$name is blocked while focus mode is on.',
      ),
      GateReason.limit => (
        'Daily limit reached',
        limit == null
            ? '$name is past its daily limit.'
            : '$name is past its ${formatDuration(limit)} daily limit.',
      ),
    };

    return PopScope(
      // The back button must not skip the puzzle: it leaves the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIcon(
                      icon: appState.iconFor(gate.packageName),
                      name: name,
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(title, style: text.headlineSmall)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(reason, style: text.bodyLarge),
                const SizedBox(height: 4),
                Text('Solve this Sudoku to keep using $name.'),
                const SizedBox(height: 20),
                Center(
                  child: SudokuBoard(
                    game: _game,
                    onChanged: () => setState(() {}),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: solved ? _continue : null,
                  child: Text('Continue to $name'),
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: _leave, child: Text('Leave $name')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
