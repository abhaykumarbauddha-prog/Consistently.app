import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../exam/data/exam_mode_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/local_date.dart';
import '../domain/streak_engine.dart';
import '../domain/streak_models.dart';

/// Currently selected habit ID on the Stats screen (`null` = Overall).
class SelectedHabitIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? habitId) {
    state = habitId;
  }
}

final selectedHabitIdProvider =
    NotifierProvider<SelectedHabitIdNotifier, String?>(
      SelectedHabitIdNotifier.new,
    );

/// Displayed calendar month (always normalized to day 1).
class CalendarMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final today = LocalDate.parse(ref.watch(todayDateProvider));
    return DateTime.utc(today.year, today.month);
  }

  void previousMonth() {
    state = DateTime.utc(state.year, state.month - 1);
  }

  void nextMonth() {
    state = DateTime.utc(state.year, state.month + 1);
  }
}

final calendarMonthProvider = NotifierProvider<CalendarMonthNotifier, DateTime>(
  CalendarMonthNotifier.new,
);

/// View state computed strictly via Phase 2 [StreakEngine].
class StatsViewState {
  const StatsViewState({
    required this.today,
    required this.habits,
    required this.selectedHabitId,
    required this.heatmap90,
    required this.completionRate7,
    required this.completionRate30,
    required this.completionRate90,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletions,
    required this.weeklyDone,
    required this.monthlyDone,
    required this.bestWeekday,
    required this.worstWeekday,
    this.tinyDates = const <String>{},
    this.hardDayCompletions = 0,
  });

  final String today;
  final List<Habit> habits;
  final String? selectedHabitId;
  final List<HeatmapDay> heatmap90;
  final double completionRate7;
  final double completionRate30;
  final double completionRate90;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final int weeklyDone;
  final int monthlyDone;
  final int? bestWeekday;
  final int? worstWeekday;
  final Set<String> tinyDates;
  final int hardDayCompletions;
}

/// Day-level row displayed inside the Calendar day detail sheet.
class CalendarDayHabitRow {
  const CalendarDayHabitRow({
    required this.habit,
    required this.log,
    required this.freezesUsedInMonth,
    required this.canFreeze,
  });

  final Habit habit;
  final HabitLog? log;
  final int freezesUsedInMonth;
  final bool canFreeze;
}

final statsHistoryVersionProvider =
    NotifierProvider<StatsHistoryVersionNotifier, int>(
      StatsHistoryVersionNotifier.new,
    );

class StatsHistoryVersionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() {
    state++;
  }
}

final FutureProvider<StatsViewState>
statsViewStateProvider = FutureProvider<StatsViewState>((Ref ref) async {
  ref.watch(statsHistoryVersionProvider);
  final today = ref.watch(todayDateProvider);
  final selectedHabitId = ref.watch(selectedHabitIdProvider);
  final habits = await ref.watch(todayHabitsStreamProvider.future);
  // Watch today's logs stream so Today toggles immediately refresh Stats.
  await ref.watch(todayLogsStreamProvider.future);
  final logRepo = ref.watch(logRepositoryProvider);
  final allPauses = await ref.watch(examModeRepositoryProvider).getAllPauses();
  final pausedByHabit = DriftExamModeRepository.expandPausedDates(allPauses);

  if (habits.isEmpty) {
    final emptyHeatmap = StreakEngine.computeOverallHeatmap(
      const <HabitScheduleInput>[],
      const <String, List<HabitLogEntry>>{},
      today: today,
    );
    return StatsViewState(
      today: today,
      habits: const <Habit>[],
      selectedHabitId: null,
      heatmap90: emptyHeatmap,
      completionRate7: 0,
      completionRate30: 0,
      completionRate90: 0,
      currentStreak: 0,
      bestStreak: 0,
      totalCompletions: 0,
      weeklyDone: 0,
      monthlyDone: 0,
      bestWeekday: null,
      worstWeekday: null,
    );
  }

  var earliest = LocalDate.addDays(today, -89);
  for (final habit in habits) {
    final createdDate = LocalDate.format(habit.createdAt.toLocal());
    if (createdDate.compareTo(earliest) < 0) {
      earliest = createdDate;
    }
  }

  final historyLogs = await logRepo.getLogsInRange(
    startDate: earliest,
    endDate: today,
  );

  final logsByHabit = <String, List<HabitLogEntry>>{};
  final tinyDatesAll = <String>{};
  final tinyCountByHabit = <String, int>{};
  final tinyDatesByHabit = <String, Set<String>>{};
  for (final log in historyLogs) {
    logsByHabit
        .putIfAbsent(log.habitId, () => <HabitLogEntry>[])
        .add(
          HabitLogEntry(date: log.date, status: log.status, value: log.value),
        );
    if (log.status == HabitLogStatus.done && log.tiny) {
      tinyDatesAll.add(log.date);
      tinyDatesByHabit.putIfAbsent(log.habitId, () => <String>{}).add(log.date);
      tinyCountByHabit[log.habitId] = (tinyCountByHabit[log.habitId] ?? 0) + 1;
    }
  }

  final weekStart = LocalDate.addDays(today, -6);
  final monthStart = LocalDate.addDays(today, -29);

  final selectedHabit = selectedHabitId == null
      ? null
      : habits.where((Habit h) => h.id == selectedHabitId).firstOrNull;

  if (selectedHabit != null) {
    final input = _toScheduleInput(selectedHabit);
    final entries = logsByHabit[selectedHabit.id] ?? const <HabitLogEntry>[];
    final stats = StreakEngine.compute(
      input,
      entries,
      today: today,
      pausedDates: pausedByHabit[selectedHabit.id] ?? const <String>{},
    );
    final weeklyDone = entries
        .where(
          (HabitLogEntry l) =>
              l.status == HabitLogStatus.done &&
              l.date.compareTo(weekStart) >= 0 &&
              l.date.compareTo(today) <= 0,
        )
        .length;
    final monthlyDone = entries
        .where(
          (HabitLogEntry l) =>
              l.status == HabitLogStatus.done &&
              l.date.compareTo(monthStart) >= 0 &&
              l.date.compareTo(today) <= 0,
        )
        .length;

    return StatsViewState(
      today: today,
      habits: habits,
      selectedHabitId: selectedHabit.id,
      heatmap90: stats.heatmap90,
      completionRate7: stats.completionRate7,
      completionRate30: stats.completionRate30,
      completionRate90: stats.completionRate90,
      currentStreak: stats.currentStreak,
      bestStreak: stats.bestStreak,
      totalCompletions: stats.totalCompletions,
      weeklyDone: weeklyDone,
      monthlyDone: monthlyDone,
      bestWeekday: stats.bestWeekday,
      worstWeekday: stats.worstWeekday,
      tinyDates: tinyDatesByHabit[selectedHabit.id] ?? const <String>{},
      hardDayCompletions: tinyCountByHabit[selectedHabit.id] ?? 0,
    );
  }

  // Overall view aggregating StreakEngine outputs across active habits.
  final inputs = habits.map(_toScheduleInput).toList(growable: false);
  final overallHeatmap = StreakEngine.computeOverallHeatmap(
    inputs,
    logsByHabit,
    today: today,
    pausedDatesByHabit: pausedByHabit,
  );

  var sum7 = 0.0;
  var sum30 = 0.0;
  var sum90 = 0.0;
  var maxCurrent = 0;
  var maxBest = 0;
  var totalDone = 0;
  var weeklyDone = 0;
  var monthlyDone = 0;
  final bestWeekdayVotes = <int, int>{};
  final worstWeekdayVotes = <int, int>{};

  for (var i = 0; i < habits.length; i++) {
    final habit = habits[i];
    final entries = logsByHabit[habit.id] ?? const <HabitLogEntry>[];
    final stats = StreakEngine.compute(
      inputs[i],
      entries,
      today: today,
      pausedDates: pausedByHabit[habit.id] ?? const <String>{},
    );
    sum7 += stats.completionRate7;
    sum30 += stats.completionRate30;
    sum90 += stats.completionRate90;
    if (stats.currentStreak > maxCurrent) maxCurrent = stats.currentStreak;
    if (stats.bestStreak > maxBest) maxBest = stats.bestStreak;
    totalDone += stats.totalCompletions;
    if (stats.bestWeekday != null) {
      bestWeekdayVotes[stats.bestWeekday!] =
          (bestWeekdayVotes[stats.bestWeekday!] ?? 0) + 1;
    }
    if (stats.worstWeekday != null) {
      worstWeekdayVotes[stats.worstWeekday!] =
          (worstWeekdayVotes[stats.worstWeekday!] ?? 0) + 1;
    }
    weeklyDone += entries
        .where(
          (HabitLogEntry l) =>
              l.status == HabitLogStatus.done &&
              l.date.compareTo(weekStart) >= 0 &&
              l.date.compareTo(today) <= 0,
        )
        .length;
    monthlyDone += entries
        .where(
          (HabitLogEntry l) =>
              l.status == HabitLogStatus.done &&
              l.date.compareTo(monthStart) >= 0 &&
              l.date.compareTo(today) <= 0,
        )
        .length;
  }

  return StatsViewState(
    today: today,
    habits: habits,
    selectedHabitId: null,
    heatmap90: overallHeatmap,
    completionRate7: sum7 / habits.length,
    completionRate30: sum30 / habits.length,
    completionRate90: sum90 / habits.length,
    currentStreak: maxCurrent,
    bestStreak: maxBest,
    totalCompletions: totalDone,
    weeklyDone: weeklyDone,
    monthlyDone: monthlyDone,
    bestWeekday: _topVotedDay(bestWeekdayVotes),
    worstWeekday: _topVotedDay(worstWeekdayVotes),
    tinyDates: tinyDatesAll,
    hardDayCompletions: tinyCountByHabit.values.fold<int>(
      0,
      (int a, int b) => a + b,
    ),
  );
});

/// Loads per-day completion counts for the displayed calendar month.
final FutureProvider<Map<String, int>> calendarMonthDotsProvider =
    FutureProvider<Map<String, int>>((Ref ref) async {
      ref.watch(statsHistoryVersionProvider);
      await ref.watch(todayLogsStreamProvider.future);
      final month = ref.watch(calendarMonthProvider);
      final start = LocalDate.format(DateTime.utc(month.year, month.month, 1));
      final end = LocalDate.format(
        DateTime.utc(month.year, month.month + 1, 0),
      );

      final logs = await ref
          .watch(logRepositoryProvider)
          .getLogsInRange(startDate: start, endDate: end);

      final counts = <String, int>{};
      for (final log in logs) {
        if (log.status == HabitLogStatus.done) {
          counts[log.date] = (counts[log.date] ?? 0) + 1;
        }
      }
      return counts;
    });

/// Loads editable habit rows for a single calendar date.
final calendarDayRowsProvider = FutureProvider.autoDispose
    .family<List<CalendarDayHabitRow>, String>((Ref ref, String date) async {
      ref.watch(statsHistoryVersionProvider);
      final habits = await ref.watch(todayHabitsStreamProvider.future);
      final logRepo = ref.watch(logRepositoryProvider);
      final monthKey = LocalDate.monthKey(date);
      final monthStart = '$monthKey-01';
      final monthDt = LocalDate.parse(monthStart);
      final monthEnd = LocalDate.format(
        DateTime.utc(monthDt.year, monthDt.month + 1, 0),
      );

      final monthLogs = await logRepo.getLogsInRange(
        startDate: monthStart,
        endDate: monthEnd,
      );

      final logsByHabit = <String, List<HabitLogEntry>>{};
      final logForDateByHabit = <String, HabitLog>{};
      for (final log in monthLogs) {
        logsByHabit
            .putIfAbsent(log.habitId, () => <HabitLogEntry>[])
            .add(
              HabitLogEntry(
                date: log.date,
                status: log.status,
                value: log.value,
              ),
            );
        if (log.date == date) {
          logForDateByHabit[log.habitId] = log;
        }
      }

      return habits
          .map((Habit habit) {
            final entries = logsByHabit[habit.id] ?? const <HabitLogEntry>[];
            final used = StreakEngine.freezesUsedInMonth(entries, monthKey);
            final dayLog = logForDateByHabit[habit.id];
            final alreadyFrozen = dayLog?.status == HabitLogStatus.frozen;
            return CalendarDayHabitRow(
              habit: habit,
              log: dayLog,
              freezesUsedInMonth: used,
              canFreeze:
                  alreadyFrozen || used < StreakEngine.maxFreezesPerMonth,
            );
          })
          .toList(growable: false);
    });

class CalendarActions {
  const CalendarActions(this._ref);

  final Ref _ref;

  Future<void> setDayStatus({
    required String habitId,
    required String date,
    required HabitLogStatus status,
  }) async {
    await _ref
        .read(logRepositoryProvider)
        .setLog(
          habitId: habitId,
          date: date,
          status: status,
          value: status == HabitLogStatus.done ? 1 : null,
        );
    _ref.read(statsHistoryVersionProvider.notifier).bump();
  }

  Future<void> clearDayLog({
    required String habitId,
    required String date,
  }) async {
    await _ref
        .read(logRepositoryProvider)
        .removeLog(habitId: habitId, date: date);
    _ref.read(statsHistoryVersionProvider.notifier).bump();
  }
}

final Provider<CalendarActions> calendarActionsProvider =
    Provider<CalendarActions>((Ref ref) => CalendarActions(ref));

HabitScheduleInput _toScheduleInput(Habit habit) {
  return HabitScheduleInput(
    id: habit.id,
    scheduleType: habit.scheduleType,
    scheduleDays: habit.scheduleDays,
    timesPerWeek: habit.timesPerWeek,
    createdDate: LocalDate.format(habit.createdAt.toLocal()),
    targetValue: habit.targetValue,
  );
}

int? _topVotedDay(Map<int, int> votes) {
  if (votes.isEmpty) return null;
  final keys = votes.keys.toList()..sort();
  var best = keys.first;
  var bestCount = votes[best]!;
  for (final k in keys.skip(1)) {
    if (votes[k]! > bestCount) {
      best = k;
      bestCount = votes[k]!;
    }
  }
  return best;
}

String weekdayName(int? weekday) {
  switch (weekday) {
    case 1:
      return 'Mon';
    case 2:
      return 'Tue';
    case 3:
      return 'Wed';
    case 4:
      return 'Thu';
    case 5:
      return 'Fri';
    case 6:
      return 'Sat';
    case 7:
      return 'Sun';
    default:
      return '—';
  }
}
