import '../../habits/domain/habit_enums.dart';

/// Pure-Dart snapshot of a habit's scheduling metadata needed by [StreakEngine].
class HabitScheduleInput {
  const HabitScheduleInput({
    required this.id,
    required this.scheduleType,
    this.scheduleDays = const <int>[],
    this.timesPerWeek,
    required this.createdDate,
    this.targetValue,
  });

  final String id;
  final ScheduleType scheduleType;

  /// Weekday numbers (1 = Monday .. 7 = Sunday) for [ScheduleType.weekdays].
  final List<int> scheduleDays;

  /// Weekly target count for [ScheduleType.timesPerWeek].
  final int? timesPerWeek;

  /// Local calendar day `"YYYY-MM-DD"` when the habit was created.
  final String createdDate;

  /// Optional numeric/minute target used to compute heatmap intensity levels.
  final int? targetValue;
}

/// Pure-Dart snapshot of a single daily log entry.
class HabitLogEntry {
  const HabitLogEntry({required this.date, required this.status, this.value});

  final String date;
  final HabitLogStatus status;
  final int? value;
}

/// Honest outcome of a single calendar day for a habit.
enum DayOutcome {
  done,
  skipped,
  frozen,
  paused,
  missed,
  pending,
  unscheduled,
  beforeCreation,
}

/// Single day cell for a 90-day heatmap.
class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.level,
    required this.outcome,
  });

  final String date;

  /// Intensity level `0..4`.
  final int level;
  final DayOutcome outcome;
}

/// Aggregated deterministic statistics returned by [StreakEngine.compute].
class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletions,
    required this.bounceBack,
    required this.completionRate7,
    required this.completionRate30,
    required this.completionRate90,
    required this.heatmap90,
    required this.bestWeekday,
    required this.worstWeekday,
  });

  /// Consecutive scheduled days (or successful weeks for `times_per_week`).
  final int currentStreak;

  /// Highest streak achieved in history.
  final int bestStreak;

  /// Total number of `done` logs.
  final int totalCompletions;

  /// True when the most recent scheduled day before today (or previous full
  /// week for `times_per_week`) was missed.
  final bool bounceBack;

  /// Ratio in `0.0..1.0` over the last 7, 30, and 90 calendar days.
  final double completionRate7;
  final double completionRate30;
  final double completionRate90;

  /// Chronological list of the last 90 days ending on `today`.
  final List<HeatmapDay> heatmap90;

  /// Weekday (`1..7`) with highest / lowest completion rate, or null if no
  /// scheduled past/completed days exist in the history.
  final int? bestWeekday;
  final int? worstWeekday;
}
