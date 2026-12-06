// SCREENS: UI only. Reads from state, passes taps to state.

import 'package:flutter/material.dart';

import '../logic/time_format.dart';
import '../navigation.dart';
import '../state/app_state.dart';
import '../widgets/app_icon.dart';
import '../widgets/bar_chart.dart';
import '../widgets/goal_dialog.dart';
import '../widgets/stat_tile.dart';

/// Everything about one app: today's time, how often it was opened, its
/// daily limit, the last seven days and today hour by hour.
class AppDetailScreen extends StatefulWidget {
  const AppDetailScreen({super.key, required this.packageName});

  final String packageName;

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  late final Future<List<int>?> _hourly = appState.hourlyToday(
    packageName: widget.packageName,
  );

  String get _package => widget.packageName;

  @override
  void initState() {
    super.initState();
    if (appState.pastDays == null) appState.loadPastDays();
  }

  Future<void> _editLimit() async {
    final name = appState.appName(_package);
    final seconds = await showGoalDialog(
      context,
      appName: name,
      currentLimit: appState.trackedApp(_package)?.limitSeconds,
      suggestion: appState.suggestedGoal(_package),
      averageMinutes: appState.recentAverage(_package),
      observedDays: appState.observedDays(_package),
    );
    if (seconds != null) await appState.setLimitFor(_package, name, seconds);
  }

  Future<void> _simulate() async {
    final app = appState.trackedApp(_package);
    if (app != null) showEvents(await appState.simulateUsage(app, 5));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final theme = Theme.of(context);
        final name = appState.appName(_package);
        final used = appState.secondsToday(_package);
        final launches = appState.launchesToday(_package);
        final limit = appState.trackedApp(_package)?.limitSeconds;
        final simulated = appState.simulatedMinutes(_package);
        final reached = limit != null && used != null && used >= limit;

        return Scaffold(
          appBar: AppBar(title: Text(name)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                children: [
                  AppIcon(
                    icon: appState.iconFor(_package),
                    name: name,
                    size: 56,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(name, style: theme.textTheme.headlineSmall),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      value: used == null ? '—' : formatDuration(used),
                      label: 'Today',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      value: launches?.toString() ?? '—',
                      label: 'Times opened',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      value: appState.observedDays(_package) == 0
                          ? '—'
                          : formatMinutes(appState.recentAverage(_package)),
                      label: 'Daily average',
                    ),
                  ),
                ],
              ),
              if (simulated > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Today includes $simulated simulated min (demo mode).',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
              const SizedBox(height: 12),

              // ---- Daily limit ---------------------------------------------
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Daily limit', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      if (limit == null)
                        const Text(
                          'No limit. Set one to get a warning at 80% and a '
                          'Sudoku each time you open the app past the limit.',
                        )
                      else ...[
                        Text(
                          '${used == null ? '—' : formatDuration(used)} of '
                          '${formatDuration(limit)} used today',
                        ),
                        const SizedBox(height: 8),
                        ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: used == null
                                ? 0
                                : (used / limit).clamp(0.0, 1.0),
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(3),
                            color: reached ? theme.colorScheme.error : null,
                          ),
                        ),
                        if (reached)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Daily limit reached',
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: _editLimit,
                            child: Text(
                              limit == null ? 'Set limit' : 'Edit limit',
                            ),
                          ),
                          if (limit != null)
                            TextButton(
                              onPressed: () => appState.removeLimit(_package),
                              child: const Text('Remove limit'),
                            ),
                          if (appState.demoMode && limit != null)
                            TextButton(
                              onPressed: _simulate,
                              child: const Text('+5 min (simulated)'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Focus mode ----------------------------------------------
              Card(
                child: SwitchListTile(
                  title: const Text('Include in focus mode'),
                  subtitle: const Text(
                    'Needs a Sudoku to open while focus mode is on',
                  ),
                  value: appState.focus.packages.contains(_package),
                  onChanged: (value) => appState.setFocusApp(_package, value),
                ),
              ),
              const SizedBox(height: 12),

              // ---- Last 7 days ---------------------------------------------
              Text('Last 7 days', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              _weekChart(),
              const SizedBox(height: 20),

              // ---- Today by hour -------------------------------------------
              Text('Today by hour', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              FutureBuilder<List<int>?>(
                future: _hourly,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 110,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final hours = snapshot.data;
                  if (hours == null) {
                    return const Text('No hourly data for today.');
                  }
                  return BarChart(
                    height: 110,
                    describe: (hour) =>
                        '${formatClock(hour * 60)}: ${hours[hour]} minutes',
                    bars: [
                      for (var hour = 0; hour < hours.length; hour++)
                        Bar(
                          label: hour % 6 == 0 ? formatClock(hour * 60) : '',
                          value: hours[hour],
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _weekChart() {
    final week = appState.week;
    if (week == null) {
      return const SizedBox(
        height: 140,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final values = [
      for (final day in week)
        day.minutes == null ? null : (day.minutes![_package] ?? 0),
    ];
    return BarChart(
      describe: (index) =>
          '${weekdayLabel(week[index].day)}: '
          '${values[index] == null ? 'no data' : formatMinutes(values[index]!)}',
      bars: [
        for (var i = 0; i < week.length; i++)
          Bar(
            label: i == week.length - 1 ? 'Today' : weekdayLabel(week[i].day),
            value: values[i],
            caption: values[i] == null ? null : formatMinutes(values[i]!),
          ),
      ],
    );
  }
}
