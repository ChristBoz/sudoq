// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/goal_dialog.dart';
import '../widgets/battery_notice.dart';
import '../widgets/notice_card.dart';
import '../widgets/usage_row.dart';
import 'app_detail_screen.dart';
import 'app_picker_screen.dart';

/// Limits: the apps with a daily limit, and how much of it is used
/// (FR04, US02). Past its limit, an app needs a Sudoku to open.
class LimitsTab extends StatelessWidget {
  const LimitsTab({super.key});

  /// Pick an app, then choose its limit.
  Future<void> _addLimit(BuildContext context) async {
    final app = await pickApp(
      context,
      title: 'Choose an app to limit',
      exclude: {for (final t in appState.trackedApps) t.packageName},
    );
    if (app == null || !context.mounted) return;

    if (appState.pastDays == null) await appState.loadPastDays();
    if (!context.mounted) return;

    final seconds = await showGoalDialog(
      context,
      appName: app.name,
      suggestion: appState.suggestedGoal(app.packageName),
      averageMinutes: appState.recentAverage(app.packageName),
      observedDays: appState.observedDays(app.packageName),
    );
    if (seconds != null) {
      await appState.setLimitFor(app.packageName, app.name, seconds);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final apps = appState.trackedApps;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const BatteryNotice(),
            if (appState.blockingEnabled && !appState.overlayGranted)
              NoticeCard(
                title: 'Sudoku cannot appear over apps',
                body:
                    '"Display over other apps" is off, so suDOq cannot show '
                    'the Sudoku when you open an app past its limit.',
                actionLabel: 'Allow display over other apps',
                onAction: appState.openOverlaySettings,
              ),
            if (!appState.blockingEnabled)
              const NoticeCard(
                title: 'Sudoku requirement is off',
                body:
                    'Limits only send warnings. Turn on "Require Sudoku" in '
                    'Settings to block apps past their limit.',
              ),
            const Text(
              'Give an app a daily limit. You get a warning at 80%, and '
              'past the limit you solve a Sudoku every time you open it.',
            ),
            const SizedBox(height: 12),
            if (apps.isEmpty)
              // AC07: nothing selected yet.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const Text('No limits yet.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _addLimit(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add a limit'),
                    ),
                  ],
                ),
              )
            else ...[
              for (final app in apps)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: UsageRow(
                      name: app.name,
                      icon: appState.iconFor(app.packageName),
                      seconds: appState.secondsToday(app.packageName),
                      share: _share(
                        appState.secondsToday(app.packageName),
                        app.limitSeconds,
                      ),
                      limitSeconds: app.limitSeconds,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AppDetailScreen(packageName: app.packageName),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: () => _addLimit(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add a limit'),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  double _share(int? used, int? limit) =>
      (used == null || limit == null || limit <= 0) ? 0 : used / limit;
}
