import '../../habits/domain/habit_enums.dart';
import 'local_date.dart';
import 'streak_engine.dart';
import 'streak_models.dart';

/// Status of a single day inside the compact 21-day lock-in grid.
enum LockInDayStatus {
  /// At least one scheduled habit was completed (and none missed).
  completed,

  /// Day had completed habit(s) including at least one Hard Day win.
  hardDayWin,

  /// Some scheduled habits completed, some missed.
  partial,

  /// Scheduled habit(s) existed, none completed (and not paused).
  missed,

  /// All scheduled habits on this day were paused (e.g. Exam Mode).
  paused,

  /// No habits scheduled yet (e.g. before habit creation date).
  empty,
}

/// Summary of a user's rolling 21-day consistency momentum.
class RollingMomentumResult {
  const RollingMomentumResult({
    required this.percent,
    required this.completedUnits,
    required this.scheduledUnits,
    required this.days,
    required this.lockInCompletedDays,
  });

  /// Rounded percentage `0..100` (completed + hard-day scheduled habits /
  /// scheduled habits over the last 21 days, excluding paused dates).
  final int percent;

  final int completedUnits;
  final int scheduledUnits;

  /// Chronological list of the last 21 days (oldest first, ending on `today`).
  final List<LockInDayStatus> days;

  /// Count of days in the 21-day window marked `completed`, `hardDayWin`, or
  /// `partial` — gives a visual run toward the Day-21 milestone.
  final int lockInCompletedDays;
}

/// Input bundle for a single habit passed into [RollingMomentumCalculator].
class MomentumHabitInput {
  const MomentumHabitInput({
    required this.schedule,
    required this.logs,
    this.pausedDates = const <String>{},
    this.tinyDoneDates = const <String>{},
  });

  final HabitScheduleInput schedule;
  final List<HabitLogEntry> logs;
  final Set<String> pausedDates;
  final Set<String> tinyDoneDates;
}

/// Pure-Dart calculator for Rolling 21-Day Momentum % and the compact 21-Day
/// Lock-In grid. Zero Flutter or Drift imports.
abstract final class RollingMomentumCalculator {
  static const int windowDays = 21;

  static RollingMomentumResult compute(
    List<MomentumHabitInput> habits, {
    required String today,
    int weekStartDay = DateTime.monday,
  }) {
    if (habits.isEmpty) {
      return RollingMomentumResult(
        percent: 0,
        completedUnits: 0,
        scheduledUnits: 0,
        days: List<LockInDayStatus>.filled(windowDays, LockInDayStatus.empty),
        lockInCompletedDays: 0,
      );
    }

    final outcomesByHabit = <String, Map<String, DayOutcome>>{
      for (final h in habits)
        h.schedule.id: StreakEngine.resolveEffectiveOutcomes(
          h.schedule,
          h.logs,
          today: today,
        ),
    };

    var totalScheduled = 0;
    var totalCompleted = 0;
    final dayStatuses = <LockInDayStatus>[];
    var lockInDays = 0;

    for (var offset = -(windowDays - 1); offset <= 0; offset++) {
      final date = LocalDate.addDays(today, offset);
      var dayScheduled = 0;
      var dayCompleted = 0;
      var dayHardWin = false;
      var dayPaused = 0;

      for (final h in habits) {
        if (date.compareTo(h.schedule.createdDate) < 0) continue;

        if (h.pausedDates.contains(date)) {
          dayPaused++;
          continue;
        }

        final outcome = outcomesByHabit[h.schedule.id]![date];
        if (h.schedule.scheduleType == ScheduleType.timesPerWeek) {
          // For X-per-week habits, count completed days positively without
          // penalizing unlogged rest days inside the same week.
          if (outcome == DayOutcome.done) {
            dayScheduled++;
            dayCompleted++;
            if (h.tinyDoneDates.contains(date)) {
              dayHardWin = true;
            }
          }
          continue;
        }

        if (!StreakEngine.isScheduled(h.schedule, date)) continue;

        // Skipped/frozen (within cap) do not penalize momentum.
        if (outcome == DayOutcome.skipped || outcome == DayOutcome.frozen) {
          continue;
        }

        dayScheduled++;
        if (outcome == DayOutcome.done) {
          dayCompleted++;
          if (h.tinyDoneDates.contains(date)) {
            dayHardWin = true;
          }
        }
      }

      totalScheduled += dayScheduled;
      totalCompleted += dayCompleted;

      if (dayScheduled == 0 && dayPaused > 0) {
        dayStatuses.add(LockInDayStatus.paused);
      } else if (dayScheduled == 0) {
        dayStatuses.add(LockInDayStatus.empty);
      } else if (dayCompleted == dayScheduled) {
        dayStatuses.add(
          dayHardWin ? LockInDayStatus.hardDayWin : LockInDayStatus.completed,
        );
        lockInDays++;
      } else if (dayCompleted > 0) {
        dayStatuses.add(LockInDayStatus.partial);
        lockInDays++;
      } else {
        dayStatuses.add(LockInDayStatus.missed);
      }
    }

    final percent = totalScheduled == 0
        ? 0
        : ((totalCompleted / totalScheduled) * 100).round().clamp(0, 100);

    return RollingMomentumResult(
      percent: percent,
      completedUnits: totalCompleted,
      scheduledUnits: totalScheduled,
      days: dayStatuses,
      lockInCompletedDays: lockInDays,
    );
  }
}
