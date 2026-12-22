import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../habits/domain/habit_enums.dart';
import '../../mood/presentation/mood_providers.dart';
import '../../mood/presentation/mood_sheet.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/local_date.dart';
import '../domain/streak_engine.dart';
import 'stats_controller.dart';

const List<String> _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdayHeaders = <String>[
  'M',
  'T',
  'W',
  'T',
  'F',
  'S',
  'S',
];

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(calendarMonthProvider);
    final dotsAsync = ref.watch(calendarMonthDotsProvider);
    final today = ref.watch(todayDateProvider);

    final firstDay = DateTime.utc(month.year, month.month, 1);
    final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday = 1 -> 0 blanks

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Previous month',
                            icon: const Icon(Icons.chevron_left_rounded),
                            onPressed: () => ref
                                .read(calendarMonthProvider.notifier)
                                .previousMonth(),
                          ),
                          Expanded(
                            child: Text(
                              '${_monthNames[month.month - 1]} ${month.year}',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            icon: const Icon(Icons.chevron_right_rounded),
                            onPressed: () => ref
                                .read(calendarMonthProvider.notifier)
                                .nextMonth(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: _weekdayHeaders
                            .map(
                              (String label) => Expanded(
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      dotsAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                        error: (Object err, StackTrace _) =>
                            Text('Failed to load calendar: $err'),
                        data: (Map<String, int> dots) {
                          final totalCells = leadingBlanks + daysInMonth;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: totalCells,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 4,
                                ),
                            itemBuilder: (BuildContext context, int index) {
                              if (index < leadingBlanks) {
                                return const SizedBox.shrink();
                              }
                              final dayNumber = index - leadingBlanks + 1;
                              final dateKey = LocalDate.format(
                                DateTime.utc(
                                  month.year,
                                  month.month,
                                  dayNumber,
                                ),
                              );
                              final doneCount = dots[dateKey] ?? 0;
                              final isToday = dateKey == today;
                              final colors = Theme.of(context).colorScheme;

                              return InkWell(
                                key: ValueKey<String>('calendar-day-$dateKey'),
                                borderRadius: BorderRadius.circular(
                                  AppColors.radiusControl,
                                ),
                                onTap: () => _openDaySheet(context, dateKey),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppColors.radiusControl,
                                    ),
                                    border: isToday
                                        ? Border.all(
                                            color: colors.primary,
                                            width: 1.5,
                                          )
                                        : Border.all(
                                            color: colors.outlineVariant,
                                          ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        '$dayNumber',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: List<Widget>.generate(
                                          doneCount.clamp(0, 3),
                                          (_) => Container(
                                            width: 4,
                                            height: 4,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap any day to view or edit habit statuses.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDaySheet(BuildContext context, String dateKey) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CalendarDayDetailSheet(dateKey: dateKey),
    );
  }
}

class _CalendarDayDetailSheet extends ConsumerWidget {
  const _CalendarDayDetailSheet({required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(calendarDayRowsProvider(dateKey));
    final moodAsync = ref.watch(moodForDateStreamProvider(dateKey));
    final actions = ref.read(calendarActionsProvider);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    dateKey,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          moodAsync.maybeWhen(
            data: (mood) => ListTile(
              dense: true,
              leading: const Icon(Icons.sentiment_satisfied_outlined, size: 20),
              title: Text(
                mood == null
                    ? 'Log mood & energy'
                    : 'Mood ${mood.mood}/5 · Energy ${mood.energy}/5',
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => showMoodEnergySheet(
                context,
                date: dateKey,
                initialMood: mood?.mood ?? 3,
                initialEnergy: mood?.energy ?? 3,
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const Divider(height: 1),
          Flexible(
            child: rowsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (Object err, StackTrace _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text('$err'),
              ),
              data: (List<CalendarDayHabitRow> rows) {
                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No active habits yet.'),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    final row = rows[index];
                    final status = row.log?.status;
                    final color = habitColorFromHex(row.habit.color);

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  habitIconFromKey(row.habit.icon),
                                  color: color,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    row.habit.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                ),
                                Text(
                                  '${row.freezesUsedInMonth}/${StreakEngine.maxFreezesPerMonth} freezes',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                ChoiceChip(
                                  label: Text(
                                    row.log?.tiny == true
                                        ? 'Done (hard day)'
                                        : 'Done',
                                  ),
                                  selected: status == HabitLogStatus.done,
                                  onSelected: (_) => actions.setDayStatus(
                                    habitId: row.habit.id,
                                    date: dateKey,
                                    status: HabitLogStatus.done,
                                  ),
                                ),
                                ChoiceChip(
                                  label: const Text('Skip'),
                                  selected: status == HabitLogStatus.skipped,
                                  onSelected: (_) => actions.setDayStatus(
                                    habitId: row.habit.id,
                                    date: dateKey,
                                    status: HabitLogStatus.skipped,
                                  ),
                                ),
                                ChoiceChip(
                                  label: const Text('Freeze'),
                                  selected: status == HabitLogStatus.frozen,
                                  onSelected: row.canFreeze
                                      ? (_) => actions.setDayStatus(
                                          habitId: row.habit.id,
                                          date: dateKey,
                                          status: HabitLogStatus.frozen,
                                        )
                                      : null,
                                ),
                                if (status != null)
                                  TextButton(
                                    onPressed: () => actions.clearDayLog(
                                      habitId: row.habit.id,
                                      date: dateKey,
                                    ),
                                    child: const Text('Clear'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
