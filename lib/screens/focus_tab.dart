// SCREENS: UI only. Reads from state, passes taps to state.

import 'dart:async';

import 'package:flutter/material.dart';

import '../logic/time_format.dart';
import '../state/app_state.dart';
import '../widgets/app_icon.dart';
import '../widgets/battery_notice.dart';
import '../widgets/notice_card.dart';
import 'app_picker_screen.dart';

/// Focus mode: chosen apps need a Sudoku to open during a time window,
/// however little they were used. The window is a weekly schedule, or a
/// session started here by hand.
class FocusTab extends StatefulWidget {
  const FocusTab({super.key});

  @override
  State<FocusTab> createState() => _FocusTabState();
}

class _FocusTabState extends State<FocusTab> {
  // The status line depends on the clock, so it is redrawn regularly.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 20),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final focus = appState.focus;
    final current = start ? focus.startMinute : focus.endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start ? 'Focus starts at' : 'Focus ends at',
    );
    if (picked == null) return;
    final minute = picked.hour * 60 + picked.minute;
    await appState.setFocusWindow(
      startMinute: start ? minute : null,
      endMinute: start ? null : minute,
    );
  }

  Future<void> _chooseApps() async {
    final before = appState.focus.packages;
    final chosen = await pickApps(
      context,
      title: 'Apps to block in focus mode',
      selected: before,
    );
    if (chosen == null) return;
    for (final package in before.difference(chosen)) {
      await appState.setFocusApp(package, false);
    }
    for (final package in chosen.difference(before)) {
      await appState.setFocusApp(package, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final theme = Theme.of(context);
        final focus = appState.focus;
        final active = appState.focusActive;
        final sessionEnds = appState.focusSessionEnds;
        final packages = focus.packages.toList()
          ..sort((a, b) => appState.appName(a).compareTo(appState.appName(b)));
        final blockerReady =
            appState.blockingEnabled &&
            appState.overlayGranted &&
            !appState.monitoringPaused;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const BatteryNotice(),
            if (!blockerReady)
              NoticeCard(
                title: 'Focus mode cannot block yet',
                body: appState.monitoringPaused
                    ? 'Monitoring is paused. Resume it in Settings.'
                    : !appState.blockingEnabled
                    ? 'Turn on "Require Sudoku" in Settings.'
                    : '"Display over other apps" is off, so the Sudoku '
                          'cannot appear over a blocked app.',
                actionLabel:
                    appState.blockingEnabled &&
                        !appState.monitoringPaused &&
                        !appState.overlayGranted
                    ? 'Allow display over other apps'
                    : null,
                onAction: appState.openOverlaySettings,
              ),

            // ---- Status ------------------------------------------------
            Card(
              color: active ? theme.colorScheme.primaryContainer : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      active
                          ? Icons.do_not_disturb_on
                          : Icons.do_not_disturb_on_outlined,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active ? 'Focus mode is on' : 'Focus mode is off',
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            packages.isEmpty
                                ? 'Choose apps below to get started.'
                                : active
                                ? sessionEnds != null
                                      ? 'Session ends at '
                                            '${_clockOf(sessionEnds)}.'
                                      : 'Scheduled until '
                                            '${formatClock(focus.endMinute)}.'
                                : 'The apps below open normally right now.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Session -----------------------------------------------
            const SizedBox(height: 8),
            Text('Start a session now', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (sessionEnds != null)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: appState.stopFocusSession,
                  icon: const Icon(Icons.stop),
                  label: const Text('End session'),
                ),
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  for (final minutes in const [15, 30, 60, 120])
                    ActionChip(
                      label: Text(formatMinutes(minutes)),
                      onPressed: packages.isEmpty
                          ? null
                          : () => appState.startFocusSession(minutes),
                    ),
                ],
              ),

            // ---- Schedule ------------------------------------------------
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Weekly schedule'),
                    subtitle: Text(
                      '${formatClock(focus.startMinute)} to '
                      '${formatClock(focus.endMinute)}',
                    ),
                    value: focus.scheduleEnabled,
                    onChanged: appState.setFocusScheduleEnabled,
                  ),
                  ListTile(
                    title: const Text('Starts'),
                    trailing: Text(
                      formatClock(focus.startMinute),
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () => _pickTime(start: true),
                  ),
                  ListTile(
                    title: const Text('Ends'),
                    trailing: Text(
                      formatClock(focus.endMinute),
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () => _pickTime(start: false),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (var day = 1; day <= 7; day++)
                          FilterChip(
                            label: Text(weekdayShort[day - 1]),
                            selected: focus.days.contains(day),
                            onSelected: (value) =>
                                appState.setFocusDay(day, value),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ---- Apps --------------------------------------------------
            const SizedBox(height: 8),
            Text('Blocked apps', style: theme.textTheme.titleMedium),
            if (packages.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No apps chosen yet.'),
              ),
            for (final package in packages)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AppIcon(
                  icon: appState.iconFor(package),
                  name: appState.appName(package),
                ),
                title: Text(appState.appName(package)),
                trailing: IconButton(
                  tooltip: 'Remove ${appState.appName(package)}',
                  icon: const Icon(Icons.close),
                  onPressed: () => appState.setFocusApp(package, false),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: _chooseApps,
                icon: const Icon(Icons.apps),
                label: const Text('Choose apps'),
              ),
            ),
          ],
        );
      },
    );
  }

  String _clockOf(DateTime time) => formatClock(time.hour * 60 + time.minute);
}
