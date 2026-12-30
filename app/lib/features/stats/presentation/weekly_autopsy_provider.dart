import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../checkin/domain/checkin_models.dart';
import '../../exam/data/exam_mode_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../../settings/data/settings_repository.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/local_date.dart';
import '../domain/streak_models.dart';
import '../domain/weekly_autopsy.dart';

/// Computes the 100% local 7-day [WeeklyAutopsyReport].
/// Never reads `moodLogs` and never performs network calls.
final FutureProvider<WeeklyAutopsyReport> weeklyAutopsyProvider =
    FutureProvider<WeeklyAutopsyReport>((Ref ref) async {
      final today = ref.watch(todayDateProvider);
      final weekStart = LocalDate.addDays(today, -6);

      final habits = await ref.watch(todayHabitsStreamProvider.future);
      final logs = await ref
          .watch(logRepositoryProvider)
          .getLogsInRange(startDate: weekStart, endDate: today);
      final pauses = await ref.watch(examModeRepositoryProvider).getAllPauses();
      final pausedByHabit = DriftExamModeRepository.expandPausedDates(pauses);

      final checkinsRaw = await ref
          .watch(checkinRepositoryProvider)
          .getCheckinsInRange(startDate: weekStart, endDate: today);
      final checkins = checkinsRaw
          .map(
            (EveningCheckin c) =>
                EveningCheckinEntry(date: c.date, blocker: c.blocker),
          )
          .toList(growable: false);

      final logsByHabit = <String, List<HabitLogEntry>>{};
      for (final log in logs) {
        logsByHabit
            .putIfAbsent(log.habitId, () => <HabitLogEntry>[])
            .add(
              HabitLogEntry(
                date: log.date,
                status: log.status,
                value: log.value,
              ),
            );
      }

      final inputs = habits
          .map(
            (Habit h) => AutopsyHabitInput(
              name: h.name,
              type: h.type,
              timeOfDay: h.timeOfDay,
              schedule: HabitScheduleInput(
                id: h.id,
                scheduleType: h.scheduleType,
                scheduleDays: h.scheduleDays,
                timesPerWeek: h.timesPerWeek,
                createdDate: LocalDate.format(h.createdAt.toLocal()),
                targetValue: h.targetValue,
              ),
              logs: logsByHabit[h.id] ?? const <HabitLogEntry>[],
              pausedDates: pausedByHabit[h.id] ?? const <String>{},
            ),
          )
          .toList(growable: false);

      return WeeklyAutopsyEngine.analyze(
        habits: inputs,
        checkins: checkins,
        today: today,
      );
    });

/// Whether to show the compact, dismissible "Weekly Reset Ready" card on Today.
final FutureProvider<bool> showWeeklyResetCardProvider = FutureProvider<bool>((
  Ref ref,
) async {
  final today = ref.watch(todayDateProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final weekStartRaw = await settingsRepo.getValue(SettingKeys.weekStartDay);
  final weekStartDay = int.tryParse(weekStartRaw ?? '') ?? DateTime.monday;
  if (!WeeklyAutopsyEngine.isWeekEndDay(
    today: today,
    weekStartDay: weekStartDay,
  )) {
    return false;
  }

  final dismissed = await settingsRepo.getValue(
    SettingKeys.weeklyResetDismissedWeek,
  );
  if (dismissed == today) return false;

  final report = await ref.watch(weeklyAutopsyProvider.future);
  return report.scheduledUnits > 0;
});

/// Applies the 1-tap fix from [WeeklyAutopsyReport] via [HabitRepository].
Future<void> applyAutopsyFix(
  WidgetRef ref,
  AutopsySuggestion suggestion,
) async {
  final repo = ref.read(habitRepositoryProvider);
  final habit = await repo.getById(suggestion.habitId);
  if (habit == null) return;

  switch (suggestion.type) {
    case AutopsyFixType.moveToMorning:
      await repo.update(habit.copyWith(timeOfDay: TimeOfDayBucket.morning));
    case AutopsyFixType.lowerTarget25:
      if (suggestion.proposedTarget != null) {
        await repo.update(
          habit.copyWith(targetValue: Value<int?>(suggestion.proposedTarget)),
        );
      }
    case AutopsyFixType.switchToWeekly:
      if (suggestion.proposedTimesPerWeek != null) {
        await repo.update(
          habit.copyWith(
            scheduleType: ScheduleType.timesPerWeek,
            scheduleDays: const <int>[],
            timesPerWeek: Value<int?>(suggestion.proposedTimesPerWeek),
          ),
        );
      }
  }

  ref.invalidate(weeklyAutopsyProvider);
}
