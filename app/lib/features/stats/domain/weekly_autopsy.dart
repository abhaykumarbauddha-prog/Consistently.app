import 'dart:math' as math;

import '../../checkin/domain/checkin_models.dart';
import '../../habits/domain/habit_enums.dart';
import 'local_date.dart';
import 'streak_engine.dart';
import 'streak_models.dart';

/// Actionable 1-tap system fix proposed by [WeeklyAutopsyEngine].
enum AutopsyFixType { moveToMorning, lowerTarget25, switchToWeekly }

/// Pure-Dart input bundle for a single habit analyzed over the past 7 days.
class AutopsyHabitInput {
  const AutopsyHabitInput({
    required this.name,
    required this.type,
    required this.timeOfDay,
    required this.schedule,
    required this.logs,
    this.pausedDates = const <String>{},
  });

  final String name;
  final HabitType type;
  final TimeOfDayBucket timeOfDay;
  final HabitScheduleInput schedule;
  final List<HabitLogEntry> logs;
  final Set<String> pausedDates;
}

/// Summary of the highest-friction habit over the 7-day window.
class AutopsyHabitSummary {
  const AutopsyHabitSummary({
    required this.habitId,
    required this.habitName,
    required this.type,
    required this.timeOfDay,
    required this.targetValue,
    required this.missedCount,
    required this.skippedCount,
    required this.completedCount,
  });

  final String habitId;
  final String habitName;
  final HabitType type;
  final TimeOfDayBucket timeOfDay;
  final int? targetValue;
  final int missedCount;
  final int skippedCount;
  final int completedCount;

  int get frictionCount => missedCount + skippedCount;
}

/// One concrete, reversible adjustment generated strictly locally.
class AutopsySuggestion {
  const AutopsySuggestion({
    required this.type,
    required this.habitId,
    required this.habitName,
    required this.reason,
    this.proposedTarget,
    this.proposedTimesPerWeek,
  });

  final AutopsyFixType type;
  final String habitId;
  final String habitName;
  final String reason;
  final int? proposedTarget;
  final int? proposedTimesPerWeek;
}

/// Result of the 100% local 7-day Weekly Pattern Autopsy.
///
/// Strictly excludes `mood_logs` and requires zero network or AI calls.
class WeeklyAutopsyReport {
  const WeeklyAutopsyReport({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.weeklyPercent,
    required this.completedUnits,
    required this.scheduledUnits,
    required this.winsCount,
    required this.highestFrictionHabit,
    required this.worstWeekday,
    required this.mostMissedBucket,
    required this.topBlocker,
    required this.suggestion,
  });

  final String weekStartDate;
  final String weekEndDate;
  final int weeklyPercent;
  final int completedUnits;
  final int scheduledUnits;
  final int winsCount;
  final AutopsyHabitSummary? highestFrictionHabit;
  final int? worstWeekday;
  final TimeOfDayBucket? mostMissedBucket;
  final TopBlockerInsight? topBlocker;
  final AutopsySuggestion? suggestion;
}

/// Pure-Dart rule engine for the Weekly Pattern Autopsy.
abstract final class WeeklyAutopsyEngine {
  static const int windowDays = 7;

  /// Returns `true` when [today] is the final day of the user's configured
  /// week (e.g. Sunday when `weekStartDay == DateTime.monday`, Saturday when
  /// `weekStartDay == DateTime.sunday`).
  static bool isWeekEndDay({
    required String today,
    int weekStartDay = DateTime.monday,
  }) {
    final normalizedStart = weekStartDay == DateTime.sunday
        ? DateTime.sunday
        : DateTime.monday;
    final weekEndWeekday = ((normalizedStart + 5) % 7) + 1;
    return LocalDate.weekday(today) == weekEndWeekday;
  }

  static WeeklyAutopsyReport analyze({
    required List<AutopsyHabitInput> habits,
    required List<EveningCheckinEntry> checkins,
    required String today,
  }) {
    final weekStart = LocalDate.addDays(today, -(windowDays - 1));
    if (habits.isEmpty) {
      return WeeklyAutopsyReport(
        weekStartDate: weekStart,
        weekEndDate: today,
        weeklyPercent: 0,
        completedUnits: 0,
        scheduledUnits: 0,
        winsCount: 0,
        highestFrictionHabit: null,
        worstWeekday: null,
        mostMissedBucket: null,
        topBlocker: _computeTopBlocker(checkins, weekStart, today),
        suggestion: null,
      );
    }

    var totalScheduled = 0;
    var totalCompleted = 0;
    final missesByWeekday = <int, int>{};
    final missesByBucket = <TimeOfDayBucket, int>{};
    AutopsyHabitSummary? worstHabit;

    for (final h in habits) {
      final outcomes = StreakEngine.resolveEffectiveOutcomes(
        h.schedule,
        h.logs,
        today: today,
      );

      var missed = 0;
      var skipped = 0;
      var completed = 0;

      for (var offset = -(windowDays - 1); offset <= 0; offset++) {
        final date = LocalDate.addDays(today, offset);
        if (date.compareTo(h.schedule.createdDate) < 0) continue;
        if (h.pausedDates.contains(date)) continue;

        final outcome = outcomes[date];
        if (h.schedule.scheduleType == ScheduleType.timesPerWeek) {
          if (outcome == DayOutcome.done) {
            totalScheduled++;
            totalCompleted++;
            completed++;
          } else if (outcome == DayOutcome.skipped) {
            skipped++;
            missesByBucket[h.timeOfDay] =
                (missesByBucket[h.timeOfDay] ?? 0) + 1;
          }
          continue;
        }

        if (!StreakEngine.isScheduled(h.schedule, date)) continue;

        if (outcome == DayOutcome.done) {
          totalScheduled++;
          totalCompleted++;
          completed++;
        } else if (outcome == DayOutcome.skipped) {
          skipped++;
          totalScheduled++;
          final wd = LocalDate.weekday(date);
          missesByWeekday[wd] = (missesByWeekday[wd] ?? 0) + 1;
          missesByBucket[h.timeOfDay] = (missesByBucket[h.timeOfDay] ?? 0) + 1;
        } else if (outcome == DayOutcome.frozen) {
          // Valid capped freeze does not count as friction.
          continue;
        } else {
          missed++;
          totalScheduled++;
          final wd = LocalDate.weekday(date);
          missesByWeekday[wd] = (missesByWeekday[wd] ?? 0) + 1;
          missesByBucket[h.timeOfDay] = (missesByBucket[h.timeOfDay] ?? 0) + 1;
        }
      }

      final summary = AutopsyHabitSummary(
        habitId: h.schedule.id,
        habitName: h.name,
        type: h.type,
        timeOfDay: h.timeOfDay,
        targetValue: h.schedule.targetValue,
        missedCount: missed,
        skippedCount: skipped,
        completedCount: completed,
      );

      if (summary.frictionCount > 0 &&
          (worstHabit == null ||
              summary.frictionCount > worstHabit.frictionCount)) {
        worstHabit = summary;
      }
    }

    final worstWeekday = _maxKey(missesByWeekday);
    final mostMissedBucket = _maxKey(missesByBucket);
    final topBlocker = _computeTopBlocker(checkins, weekStart, today);
    final weeklyPercent = totalScheduled == 0
        ? 0
        : ((totalCompleted / totalScheduled) * 100).round().clamp(0, 100);

    final suggestion = _buildSuggestion(worstHabit, worstWeekday);

    return WeeklyAutopsyReport(
      weekStartDate: weekStart,
      weekEndDate: today,
      weeklyPercent: weeklyPercent,
      completedUnits: totalCompleted,
      scheduledUnits: totalScheduled,
      winsCount: totalCompleted,
      highestFrictionHabit: worstHabit,
      worstWeekday: worstWeekday,
      mostMissedBucket: mostMissedBucket,
      topBlocker: topBlocker,
      suggestion: suggestion,
    );
  }

  static AutopsySuggestion? _buildSuggestion(
    AutopsyHabitSummary? worst,
    int? worstWeekday,
  ) {
    if (worst == null || worst.frictionCount == 0) return null;

    if (worst.timeOfDay == TimeOfDayBucket.evening &&
        worst.frictionCount >= 3) {
      return AutopsySuggestion(
        type: AutopsyFixType.moveToMorning,
        habitId: worst.habitId,
        habitName: worst.habitName,
        reason:
            'Missed or skipped ${worst.frictionCount} times in the Evening bucket.',
      );
    }

    if ((worst.type == HabitType.count || worst.type == HabitType.timed) &&
        worst.targetValue != null &&
        worst.targetValue! > 1 &&
        worst.frictionCount >= 3) {
      final reduced = math.max(1, (worst.targetValue! * 0.75).round());
      return AutopsySuggestion(
        type: AutopsyFixType.lowerTarget25,
        habitId: worst.habitId,
        habitName: worst.habitName,
        reason:
            'Failed ${worst.frictionCount} times this week — a 25% smaller target reduces friction.',
        proposedTarget: reduced,
      );
    }

    if (worst.frictionCount >= 2 && worstWeekday != null) {
      final recommended = math.max(1, math.min(5, worst.completedCount + 1));
      return AutopsySuggestion(
        type: AutopsyFixType.switchToWeekly,
        habitId: worst.habitId,
        habitName: worst.habitName,
        reason:
            'Repeated friction (${worst.frictionCount} misses/skips) — a flexible weekly target keeps momentum.',
        proposedTimesPerWeek: recommended,
      );
    }

    return null;
  }

  static TopBlockerInsight? _computeTopBlocker(
    List<EveningCheckinEntry> checkins,
    String startDate,
    String endDate,
  ) {
    final counts = <CheckinBlocker, int>{};
    var total = 0;
    for (final c in checkins) {
      if (c.date.compareTo(startDate) < 0 || c.date.compareTo(endDate) > 0) {
        continue;
      }
      final b = c.blocker;
      if (b == null) continue;
      total++;
      counts[b] = (counts[b] ?? 0) + 1;
    }
    final top = _maxKey(counts);
    if (top == null) return null;
    return TopBlockerInsight(
      blocker: top,
      count: counts[top]!,
      totalWithBlocker: total,
    );
  }

  static K? _maxKey<K>(Map<K, int> counts) {
    if (counts.isEmpty) return null;
    K? bestKey;
    var bestVal = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestVal) {
        bestKey = entry.key;
        bestVal = entry.value;
      }
    }
    return bestKey;
  }
}
