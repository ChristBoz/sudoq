// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'sudoku_screen.dart';

/// Settings: permissions, blocking, notifications, appearance and
/// deleting history (FR09).
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete usage history?'),
        content: const Text(
          'suDOq will delete the usage summaries it keeps and will no '
          'longer show any usage from before now. Your limits and focus '
          'mode are kept. Android\'s own records are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await appState.clearUsageHistory();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Usage history deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => ListView(
        children: [
          const _Header('Permissions'),
          _PermissionTile(
            title: 'Usage access',
            granted: appState.usageAccessGranted,
            missing: 'Not granted. Usage cannot be read.',
            onTap: appState.openUsageSettings,
          ),
          _PermissionTile(
            title: 'Display over other apps',
            granted: appState.overlayGranted,
            missing:
                'Not granted. The Sudoku cannot appear over a blocked '
                'app.',
            onTap: appState.openOverlaySettings,
          ),
          _PermissionTile(
            title: 'Battery: Unrestricted',
            granted: appState.batteryUnrestricted,
            missing:
                'Battery saver may stop the blocker, so the Sudoku stops '
                'appearing. Open Battery and choose Unrestricted.',
            onTap: appState.openBatterySettings,
          ),

          const _Header('Blocking'),
          SwitchListTile(
            title: const Text('Require Sudoku'),
            subtitle: const Text(
              'Apps past their limit, or covered by focus mode, need a '
              'Sudoku solved every time they are opened',
            ),
            value: appState.blockingEnabled,
            onChanged: appState.setBlockingEnabled,
          ),
          SwitchListTile(
            title: const Text('Pause monitoring'),
            subtitle: const Text('No warnings, notices or Sudoku while on'),
            value: appState.monitoringPaused,
            onChanged: appState.setMonitoringPaused,
          ),
          SwitchListTile(
            title: const Text('Notifications'),
            subtitle: const Text('80% warning and limit-reached notice'),
            value: appState.notificationsEnabled,
            onChanged: appState.setNotificationsEnabled,
          ),

          const _Header('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'system', label: Text('System')),
                ButtonSegment(value: 'light', label: Text('Light')),
                ButtonSegment(value: 'dark', label: Text('Dark')),
              ],
              selected: {appState.themeMode},
              onSelectionChanged: (choice) =>
                  appState.setThemeMode(choice.first),
            ),
          ),

          const _Header('Data'),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete usage history'),
            subtitle: const Text('Removes the usage suDOq keeps'),
            onTap: () => _confirmDelete(context),
          ),

          const _Header('More'),
          SwitchListTile(
            title: const Text('Demo mode'),
            subtitle: const Text(
              'Adds a button for simulated minutes on limited apps, to '
              'test limits. Turns off when the app restarts.',
            ),
            value: appState.demoMode,
            onChanged: appState.setDemoMode,
          ),
          ListTile(
            leading: const Icon(Icons.grid_4x4),
            title: const Text('Play Sudoku'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SudokuScreen())),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.title,
    required this.granted,
    required this.missing,
    required this.onTap,
  });

  final String title;
  final bool granted;
  final String missing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        granted ? Icons.check_circle_outline : Icons.error_outline,
        color: granted ? null : Theme.of(context).colorScheme.error,
      ),
      title: Text(title),
      subtitle: Text(
        granted
            ? 'Granted. Tap to change it in Android settings.'
            : '$missing Tap to open Android settings.',
      ),
      onTap: onTap,
    );
  }
}
