import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/domain/streak_models.dart';

/// Pure-Dart detector for habits that were missed yesterday and are still
/// unresolved today, powering the "Never Miss Twice" rescue banner.
///
/// Zero Flutter or Drift imports. Reuses [StreakEngine] rules directly so
/// weekday schedules, X-per-week schedules, paused dates (Exam Mode), and the
/// monthly skip/freeze cap stay 100% consistent.
abstract final class YesterdayMissDetector {
  /// Returns `true` when [habit] was missed on yesterday (`today - 1 day`)
  /// and has not yet been resolved today (`done`, `skipped`, or `frozen`).
  static bool isMissedYesterdayAndUnresolvedToday({
    required HabitScheduleInput habit,
    required Iterable<HabitLogEntry> logs,
    required String today,
    Set<String> pausedDates = const <String>{},
    HabitLogEntry? todayLog,
    int weekStartDay = DateTime.monday,
  }) {
    // Already resolved today → hide from rescue banner.
    if (todayLog != null) return false;

    final yesterday = LocalDate.addDays(today, -1);
    if (habit.scheduleType == ScheduleType.timesPerWeek) {
      // For weekly-target habits, rely on the engine's week-granularity check.
      final stats = StreakEngine.compute(
        habit,
        logs,
        today: today,
        weekStartDay: weekStartDay,
        pausedDates: pausedDates,
      );
      return stats.bounceBack;
    }

    // Daily and weekday habits:
    if (!StreakEngine.isScheduled(habit, yesterday)) return false;
    if (pausedDates.contains(yesterday)) return false;

    final effective = StreakEngine.resolveEffectiveOutcomes(
      habit,
      logs,
      today: today,
    );
    final outcome = effective[yesterday];
    return outcome == null || outcome == DayOutcome.missed;
  }

  /// Returns `true` when [habit] missed its 2 most recent scheduled,
  /// unpaused days before [today] and is still unresolved today.
  static bool missedTwoConsecutiveScheduledDays({
    required HabitScheduleInput habit,
    required Iterable<HabitLogEntry> logs,
    required String today,
    Set<String> pausedDates = const <String>{},
    HabitLogEntry? todayLog,
  }) {
    if (todayLog != null) return false;
    if (habit.scheduleType == ScheduleType.timesPerWeek) return false;

    final effective = StreakEngine.resolveEffectiveOutcomes(
      habit,
      logs,
      today: today,
    );

    var checked = 0;
    for (var offset = -1; offset >= -30 && checked < 2; offset--) {
      final date = LocalDate.addDays(today, offset);
      if (date.compareTo(habit.createdDate) < 0) return false;
      if (pausedDates.contains(date)) continue;
      if (!StreakEngine.isScheduled(habit, date)) continue;

      final outcome = effective[date];
      if (outcome != null && outcome != DayOutcome.missed) {
        return false;
      }
      checked++;
    }
    return checked == 2;
  }
}
