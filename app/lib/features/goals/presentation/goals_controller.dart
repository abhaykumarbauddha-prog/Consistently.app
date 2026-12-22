import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/domain/streak_models.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/goal_progress.dart';

/// Pairs a persisted [Goal] with its factual [GoalProgress].
class GoalWithProgress {
  const GoalWithProgress({required this.goal, required this.progress});

  final Goal goal;
  final GoalProgress progress;

  bool get isCompleted => goal.completedAt != null;
  bool get isActive => !goal.archived && goal.completedAt == null;
}

final StreamProvider<List<Goal>> allGoalsStreamProvider =
    StreamProvider<List<Goal>>(
      (Ref ref) =>
          ref.watch(goalRepositoryProvider).watchAll(includeArchived: true),
    );

final StreamProvider<List<GoalHabit>> allGoalLinksStreamProvider =
    StreamProvider<List<GoalHabit>>(
      (Ref ref) => ref.watch(goalRepositoryProvider).watchAllLinks(),
    );

/// All non-deleted goals paired with factual progress computed from the
/// Phase 2 [StreakEngine].
final FutureProvider<List<GoalWithProgress>> goalsWithProgressProvider =
    FutureProvider<List<GoalWithProgress>>((Ref ref) async {
      final goals = await ref.watch(allGoalsStreamProvider.future);
      if (goals.isEmpty) return const <GoalWithProgress>[];

      final links = await ref.watch(allGoalLinksStreamProvider.future);
      final today = ref.watch(todayDateProvider);
      final db = ref.watch(appDatabaseProvider);
      final logRepo = ref.watch(logRepositoryProvider);

      // Include archived/deleted habits so historical link display works,
      // while GoalProgressCalculator excludes them from consistency.
      final allHabits = await db.select(db.habits).get();
      final habitById = <String, Habit>{for (final h in allHabits) h.id: h};

      var earliest = LocalDate.addDays(today, -89);
      for (final h in allHabits) {
        final created = LocalDate.format(h.createdAt.toLocal());
        if (created.compareTo(earliest) < 0) earliest = created;
      }
      final logs = await logRepo.getLogsInRange(
        startDate: earliest,
        endDate: today,
      );
      final logsByHabit = <String, List<HabitLogEntry>>{};
      for (final l in logs) {
        logsByHabit
            .putIfAbsent(l.habitId, () => <HabitLogEntry>[])
            .add(HabitLogEntry(date: l.date, status: l.status, value: l.value));
      }

      // Compute Phase 2 engine stats once per linked habit.
      final summaryByHabitId = <String, LinkedHabitSummary>{};
      final linksByGoal = <String, List<GoalHabit>>{};
      for (final link in links) {
        linksByGoal.putIfAbsent(link.goalId, () => <GoalHabit>[]).add(link);
        if (summaryByHabitId.containsKey(link.habitId)) continue;
        final habit = habitById[link.habitId];
        if (habit == null) continue;
        final isDeleted = habit.deletedAt != null;
        final isActive = !habit.archived && !isDeleted;
        int currentStreak = 0;
        double rate30 = 0.0;
        if (isActive) {
          final stats = StreakEngine.compute(
            HabitScheduleInput(
              id: habit.id,
              scheduleType: habit.scheduleType,
              scheduleDays: habit.scheduleDays,
              timesPerWeek: habit.timesPerWeek,
              createdDate: LocalDate.format(habit.createdAt.toLocal()),
              targetValue: habit.targetValue,
            ),
            logsByHabit[habit.id] ?? const <HabitLogEntry>[],
            today: today,
          );
          currentStreak = stats.currentStreak;
          rate30 = stats.completionRate30;
        }
        summaryByHabitId[habit.id] = LinkedHabitSummary(
          id: habit.id,
          name: habit.name,
          archived: habit.archived,
          deleted: isDeleted,
          currentStreak: currentStreak,
          completionRate30: rate30,
        );
      }

      final result = <GoalWithProgress>[];
      for (final goal in goals) {
        final goalLinks = linksByGoal[goal.id] ?? const <GoalHabit>[];
        final summaries = <LinkedHabitSummary>[
          for (final link in goalLinks)
            if (summaryByHabitId[link.habitId] != null)
              summaryByHabitId[link.habitId]!,
        ];
        final createdDate = LocalDate.format(goal.createdAt.toLocal());
        final progress = GoalProgressCalculator.compute(
          createdDate: createdDate,
          targetDate: goal.targetDate,
          today: today,
          linkedHabits: summaries,
        );
        result.add(GoalWithProgress(goal: goal, progress: progress));
      }
      return result;
    });

/// Active (non-archived, non-completed) goal with the nearest deadline.
/// Returns `null` if there is no active goal.
final FutureProvider<GoalWithProgress?> nearestActiveGoalProvider =
    FutureProvider<GoalWithProgress?>((Ref ref) async {
      final all = await ref.watch(goalsWithProgressProvider.future);
      final active = all.where((GoalWithProgress g) => g.isActive).toList();
      if (active.isEmpty) return null;
      active.sort(
        (GoalWithProgress a, GoalWithProgress b) =>
            a.goal.targetDate.compareTo(b.goal.targetDate),
      );
      return active.first;
    });
