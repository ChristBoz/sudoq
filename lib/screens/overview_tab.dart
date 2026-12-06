// SCREENS: UI only. Reads from state, passes taps to state.
// Must not contain rules (logic/) or call services directly.

import 'package:flutter/material.dart';

import '../logic/time_format.dart';
import '../models/day_usage.dart';
import '../models/usage_result.dart';
import '../navigation.dart';
import '../state/app_state.dart';
import '../widgets/bar_chart.dart';
import '../widgets/notice_card.dart';
import '../widgets/stat_tile.dart';
import '../widgets/usage_row.dart';
import 'app_detail_screen.dart';

/// Overview: total screen time, the last seven days, and every app used
/// on the selected day (FR03, US01, US05). Pull down to refresh.
class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  /// How many days before today is being viewed (0 = today).
  int _daysBack = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final theme = Theme.of(context);
        final week = appState.week;
        final today = _daysBack == 0;

        // The day being viewed: today's live numbers, or a past day.
        final Map<String, int>? minutes;
        final String dayTitle;
        if (today || week == null) {
          minutes = appState.todayMinutes;
          dayTitle = 'Today';
        } else {
          final day = week[week.length - 1 - _daysBack];
          minutes = day.minutes;
          dayTitle = _daysBack == 1
              ? 'Yesterday'
              : '${weekdayLabel(day.day)} ${day.day.day}';
        }

        final apps = minutes == null ? null : appState.rank(minutes);
        final total = minutes == null ? null : appState.totalOf(minutes);
        final topMinutes = (apps == null || apps.isEmpty)
            ? 1
            : apps.first.minutes;

        return RefreshIndicator(
          onRefresh: refreshAndShowEvents,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              ..._notices(),

              // ---- Total -------------------------------------------------
              Text(dayTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                total == null ? '—' : formatMinutes(total),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                total == null ? 'No usage data' : 'Screen time',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),

              // ---- Week --------------------------------------------------
              if (week == null)
                const SizedBox(
                  height: 140,
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                _weekChart(week),
              const SizedBox(height: 12),

              // ---- Numbers for today ---------------------------------------
              if (today)
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        value: appState.unlocksToday?.toString() ?? '—',
                        label: 'Unlocks',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(
                        value: apps?.length.toString() ?? '—',
                        label: 'Apps used',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(
                        value: _weekAverage(week),
                        label: 'Daily average',
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // ---- Apps --------------------------------------------------
              Text('Apps', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              if (apps == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('There is no usage data for this day.'),
                )
              else if (apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No app was used for a minute or more.'),
                )
              else
                for (final app in apps)
                  UsageRow(
                    name: appState.appName(app.packageName),
                    icon: appState.iconFor(app.packageName),
                    seconds: today
                        ? (appState.secondsToday(app.packageName) ??
                              app.minutes * 60)
                        : app.minutes * 60,
                    share: app.minutes / topMinutes,
                    limitSeconds: today
                        ? appState.trackedApp(app.packageName)?.limitSeconds
                        : null,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            AppDetailScreen(packageName: app.packageName),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _weekChart(List<DayUsage> week) {
    final totals = [
      for (final day in week)
        day.minutes == null ? null : appState.totalOf(day.minutes!),
    ];
    final selected = week.length - 1 - _daysBack;
    return BarChart(
      selected: selected,
      onTap: (index) => setState(() => _daysBack = week.length - 1 - index),
      describe: (index) =>
          '${weekdayLabel(week[index].day)}: '
          '${totals[index] == null ? 'no data' : formatMinutes(totals[index]!)}',
      bars: [
        for (var i = 0; i < week.length; i++)
          Bar(
            label: i == week.length - 1 ? 'Today' : weekdayLabel(week[i].day),
            value: totals[i],
            caption: totals[i] == null ? null : formatMinutes(totals[i]!),
          ),
      ],
    );
  }

  /// Average screen time over the days that have data.
  String _weekAverage(List<DayUsage>? week) {
    if (week == null) return '—';
    final totals = [
      for (final day in week)
        if (day.minutes != null) appState.totalOf(day.minutes!),
    ];
    if (totals.isEmpty) return '—';
    final sum = totals.fold<int>(0, (a, b) => a + b);
    return formatMinutes((sum / totals.length).round());
  }

  /// Banners explaining anything unusual about the numbers below.
  List<Widget> _notices() {
    final usage = appState.usage;
    return [
      if (usage is UsageUnavailable)
        switch (usage.reason) {
          UsageProblem.noPermission => NoticeCard(
            title: 'Usage data unavailable',
            body:
                'Usage access is off, so suDOq cannot read how long apps '
                'were open. A dash is shown instead of a time.',
            actionLabel: 'Grant usage access',
            onAction: appState.openUsageSettings,
          ),
          UsageProblem.noData => const NoticeCard(
            title: 'Usage data unavailable',
            body:
                'Android returned no usage data for today yet. Pull down '
                'to try again.',
          ),
          UsageProblem.error => const NoticeCard(
            title: 'Usage data unavailable',
            body: 'Usage could not be read on this device.',
          ),
        },
      if (appState.monitoringPaused)
        const NoticeCard(
          title: 'Monitoring paused',
          body:
              'No warnings, limit notices or Sudoku while paused. '
              'Resume in Settings.',
        ),
      if (appState.demoMode)
        const NoticeCard(
          title: 'Demo mode',
          body:
              'Simulated minutes can be added from an app\'s page to test '
              'limits. They are labelled and are not real usage.',
        ),
    ];
  }
}
