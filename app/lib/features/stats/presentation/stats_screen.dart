import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../focus/presentation/focus_stats_provider.dart';
import '../../mood/presentation/widgets/mood_insights_card.dart';
import '../domain/streak_models.dart';
import 'stats_controller.dart';
import 'weekly_reset_sheet.dart';
import 'widgets/heatmap_grid.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(statsViewStateProvider);
    final focusAsync = ref.watch(focusSummaryStatsProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) =>
            Center(child: Text('Could not load stats: $err')),
        data: (StatsViewState state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.auto_graph_rounded),
                      title: Text(l10n.weeklyResetReadyTitle),
                      subtitle: Text(l10n.weeklyResetReadySub),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showWeeklyResetSheet(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (state.habits.isNotEmpty) ...<Widget>[
                    _HabitSelector(state: state),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '90-day heatmap',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          HeatmapGrid(
                            days: state.heatmap90,
                            tinyDates: state.tinyDates,
                            onDayTap: (HeatmapDay day) {
                              final label =
                                  day.outcome == DayOutcome.done &&
                                      state.tinyDates.contains(day.date)
                                  ? l10n.hardDayDoneLabel
                                  : day.outcome.name;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${day.date}: $label${day.outcome == DayOutcome.done ? ' (level ${day.level}/4)' : ''}',
                                    ),
                                  ),
                                );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StatMetricGrid(
                    items: <_MetricItem>[
                      _MetricItem('7-day rate', _pct(state.completionRate7)),
                      _MetricItem('30-day rate', _pct(state.completionRate30)),
                      _MetricItem('90-day rate', _pct(state.completionRate90)),
                      _MetricItem('Current streak', '${state.currentStreak}d'),
                      _MetricItem('Best streak', '${state.bestStreak}d'),
                      _MetricItem('Total done', '${state.totalCompletions}'),
                      _MetricItem(
                        l10n.hardDayCompletionsStat,
                        '${state.hardDayCompletions}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatMetricGrid(
                    items: <_MetricItem>[
                      _MetricItem('Last 7 days', '${state.weeklyDone} done'),
                      _MetricItem('Last 30 days', '${state.monthlyDone} done'),
                      _MetricItem(
                        'Best weekday',
                        weekdayName(state.bestWeekday),
                      ),
                      _MetricItem(
                        'Worst weekday',
                        weekdayName(state.worstWeekday),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  focusAsync.maybeWhen(
                    data: (FocusSummaryStats f) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.focusStatsTitle,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            _StatMetricGrid(
                              items: <_MetricItem>[
                                _MetricItem(
                                  l10n.focusTodayMinutes,
                                  '${f.todayMinutes}m',
                                ),
                                _MetricItem(
                                  l10n.focusLast7Minutes,
                                  '${f.last7DaysMinutes}m',
                                ),
                                _MetricItem(
                                  l10n.focusSessionCount,
                                  '${f.sessionCount7Days}',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                  const MoodInsightsCard(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _pct(double ratio) => '${(ratio * 100).round()}%';
}

class _HabitSelector extends ConsumerWidget {
  const _HabitSelector({required this.state});

  final StatsViewState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Overall'),
              selected: state.selectedHabitId == null,
              onSelected: (_) =>
                  ref.read(selectedHabitIdProvider.notifier).select(null),
            ),
          ),
          ...state.habits.map(
            (Habit habit) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(habit.name),
                selected: state.selectedHabitId == habit.id,
                onSelected: (_) =>
                    ref.read(selectedHabitIdProvider.notifier).select(habit.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricItem {
  const _MetricItem(this.label, this.value);

  final String label;
  final String value;
}

class _StatMetricGrid extends StatelessWidget {
  const _StatMetricGrid({required this.items});

  final List<_MetricItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((_MetricItem item) {
            return SizedBox(
              width: width,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
