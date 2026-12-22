import '../../habits/domain/habit_enums.dart';
import 'local_date.dart';
import 'streak_models.dart';

/// Pure-Dart streak and statistics engine.
///
/// Zero Flutter or Drift imports; every method takes `today` explicitly so all
/// calculations are deterministic and easy to unit test.
abstract final class StreakEngine {
  static const int maxFreezesPerMonth = 2;

  /// Returns true if [habit] is scheduled on [dateKey].
  ///
  /// For [ScheduleType.timesPerWeek], every day is treated as eligible for
  /// logging (streak evaluation happens at week granularity).
  static bool isScheduled(HabitScheduleInput habit, String dateKey) {
    if (dateKey.compareTo(habit.createdDate) < 0) return false;
    switch (habit.scheduleType) {
      case ScheduleType.daily:
      case ScheduleType.timesPerWeek:
        return true;
      case ScheduleType.weekdays:
        return habit.scheduleDays.contains(LocalDate.weekday(dateKey));
    }
  }

  /// Counts raw `frozen` log entries recorded in [monthKey] (`"YYYY-MM"`).
  static int freezesUsedInMonth(Iterable<HabitLogEntry> logs, String monthKey) {
    var count = 0;
    for (final log in logs) {
      if (log.status == HabitLogStatus.frozen &&
          LocalDate.monthKey(log.date) == monthKey) {
        count++;
      }
    }
    return count;
  }

  /// Applies the monthly freeze cap (max 2 per calendar month) in
  /// chronological order. Extra freezes beyond the cap become `missed`.
  static Map<String, DayOutcome> resolveEffectiveOutcomes(
    HabitScheduleInput habit,
    Iterable<HabitLogEntry> logs, {
    required String today,
  }) {
    final sorted = logs.toList()
      ..sort((HabitLogEntry a, HabitLogEntry b) => a.date.compareTo(b.date));

    final freezeCountByMonth = <String, int>{};
    final result = <String, DayOutcome>{};

    for (final log in sorted) {
      if (log.date.compareTo(today) > 0) continue;

      switch (log.status) {
        case HabitLogStatus.done:
          result[log.date] = DayOutcome.done;
        case HabitLogStatus.skipped:
          result[log.date] = DayOutcome.skipped;
        case HabitLogStatus.frozen:
          final month = LocalDate.monthKey(log.date);
          final used = freezeCountByMonth[month] ?? 0;
          if (used < maxFreezesPerMonth) {
            freezeCountByMonth[month] = used + 1;
            result[log.date] = DayOutcome.frozen;
          } else {
            // Over monthly cap: treated honestly as missed.
            result[log.date] = DayOutcome.missed;
          }
      }
    }

    return result;
  }

  /// Computes deterministic streak, bounce-back, completion rates, 90-day
  /// heatmap, and best/worst weekday for a single habit.
  static HabitStats compute(
    HabitScheduleInput habit,
    Iterable<HabitLogEntry> logs, {
    required String today,
    int weekStartDay = DateTime.monday,
    Set<String> pausedDates = const <String>{},
  }) {
    final logByDate = <String, HabitLogEntry>{
      for (final log in logs)
        if (log.date.compareTo(today) <= 0) log.date: log,
    };
    final effective = resolveEffectiveOutcomes(habit, logs, today: today);

    final totalCompletions = logByDate.values
        .where((HabitLogEntry l) => l.status == HabitLogStatus.done)
        .length;

    final int currentStreak;
    final int bestStreak;
    final bool bounceBack;

    if (habit.scheduleType == ScheduleType.timesPerWeek) {
      final weekly = _computeWeeklyStreaks(
        habit,
        logByDate,
        today: today,
        weekStartDay: weekStartDay,
        pausedDates: pausedDates,
      );
      currentStreak = weekly.currentStreak;
      bestStreak = weekly.bestStreak;
      bounceBack = weekly.bounceBack;
    } else {
      final daily = _computeDailyStreaks(
        habit,
        effective,
        today: today,
        pausedDates: pausedDates,
      );
      currentStreak = daily.currentStreak;
      bestStreak = daily.bestStreak;
      bounceBack = daily.bounceBack;
    }

    final rate7 = _completionRate(
      habit,
      effective,
      today: today,
      windowDays: 7,
      pausedDates: pausedDates,
    );
    final rate30 = _completionRate(
      habit,
      effective,
      today: today,
      windowDays: 30,
      pausedDates: pausedDates,
    );
    final rate90 = _completionRate(
      habit,
      effective,
      today: today,
      windowDays: 90,
      pausedDates: pausedDates,
    );

    final heatmap90 = _buildHabitHeatmap90(
      habit,
      logByDate,
      effective,
      today: today,
      pausedDates: pausedDates,
    );

    final weekdays = _computeBestAndWorstWeekday(
      habit,
      effective,
      today: today,
      pausedDates: pausedDates,
    );

    return HabitStats(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalCompletions: totalCompletions,
      bounceBack: bounceBack,
      completionRate7: rate7,
      completionRate30: rate30,
      completionRate90: rate90,
      heatmap90: heatmap90,
      bestWeekday: weekdays.best,
      worstWeekday: weekdays.worst,
    );
  }

  /// Combines multiple habits into a single 90-day overall heatmap (levels 0..4).
  static List<HeatmapDay> computeOverallHeatmap(
    Iterable<HabitScheduleInput> habits,
    Map<String, List<HabitLogEntry>> logsByHabit, {
    required String today,
    Map<String, Set<String>> pausedDatesByHabit = const <String, Set<String>>{},
  }) {
    final habitList = habits.toList(growable: false);
    final effectiveByHabit = <String, Map<String, DayOutcome>>{
      for (final habit in habitList)
        habit.id: resolveEffectiveOutcomes(
          habit,
          logsByHabit[habit.id] ?? const <HabitLogEntry>[],
          today: today,
        ),
    };

    final start = LocalDate.addDays(today, -89);
    final dates = LocalDate.rangeInclusive(start, today);

    return dates
        .map((String date) {
          var scheduled = 0;
          var done = 0;
          var anyMissed = false;
          var anyFrozenOrSkipped = false;
          var anyPaused = false;

          for (final habit in habitList) {
            if (!isScheduled(habit, date)) continue;
            final outcome = effectiveByHabit[habit.id]![date];
            final isPaused =
                (pausedDatesByHabit[habit.id]?.contains(date) ?? false) &&
                outcome != DayOutcome.done;
            if (isPaused) {
              anyPaused = true;
              continue;
            }
            scheduled++;
            if (outcome == DayOutcome.done) {
              done++;
            } else if (outcome == DayOutcome.skipped ||
                outcome == DayOutcome.frozen) {
              anyFrozenOrSkipped = true;
            } else if (outcome == DayOutcome.missed ||
                date.compareTo(today) < 0) {
              anyMissed = true;
            }
          }

          if (scheduled == 0) {
            return HeatmapDay(
              date: date,
              level: 0,
              outcome: anyPaused ? DayOutcome.paused : DayOutcome.unscheduled,
            );
          }

          if (done == 0) {
            if (anyFrozenOrSkipped) {
              return HeatmapDay(
                date: date,
                level: 0,
                outcome: DayOutcome.skipped,
              );
            }
            if (anyMissed && date.compareTo(today) < 0) {
              return HeatmapDay(
                date: date,
                level: 0,
                outcome: DayOutcome.missed,
              );
            }
            return HeatmapDay(
              date: date,
              level: 0,
              outcome: DayOutcome.pending,
            );
          }

          final ratio = done / scheduled;
          final level = _ratioToLevel(ratio);
          return HeatmapDay(date: date, level: level, outcome: DayOutcome.done);
        })
        .toList(growable: false);
  }

  static _StreakResult _computeDailyStreaks(
    HabitScheduleInput habit,
    Map<String, DayOutcome> effective, {
    required String today,
    Set<String> pausedDates = const <String>{},
  }) {
    if (habit.createdDate.compareTo(today) > 0) {
      return const _StreakResult(
        currentStreak: 0,
        bestStreak: 0,
        bounceBack: false,
      );
    }

    // Current streak: walk backward from today.
    var current = 0;
    var cursor = today;
    while (cursor.compareTo(habit.createdDate) >= 0) {
      if (!isScheduled(habit, cursor)) {
        cursor = LocalDate.addDays(cursor, -1);
        continue;
      }

      final outcome = effective[cursor];
      if (pausedDates.contains(cursor) && outcome != DayOutcome.done) {
        cursor = LocalDate.addDays(cursor, -1);
        continue;
      }
      if (outcome == DayOutcome.done) {
        current++;
      } else if (outcome == DayOutcome.skipped ||
          outcome == DayOutcome.frozen) {
        // Neither breaks nor adds to streak.
      } else if (cursor == today && outcome == null) {
        // Today is pending, not broken yet.
      } else {
        // Scheduled past day with no valid log, or over-cap freeze -> missed.
        break;
      }

      cursor = LocalDate.addDays(cursor, -1);
    }

    // Best streak: walk forward from createdDate to today.
    var best = 0;
    var running = 0;
    for (final date in LocalDate.rangeInclusive(habit.createdDate, today)) {
      if (!isScheduled(habit, date)) continue;
      final outcome = effective[date];
      if (pausedDates.contains(date) && outcome != DayOutcome.done) continue;
      if (outcome == DayOutcome.done) {
        running++;
        if (running > best) best = running;
      } else if (outcome == DayOutcome.skipped ||
          outcome == DayOutcome.frozen) {
        // Holds current running streak.
      } else if (date == today && outcome == null) {
        // Pending today.
      } else {
        running = 0;
      }
    }

    // bounceBack: true when the most recent scheduled day before today was missed.
    var bounceBack = false;
    var backCursor = LocalDate.addDays(today, -1);
    while (backCursor.compareTo(habit.createdDate) >= 0) {
      if (!isScheduled(habit, backCursor)) {
        backCursor = LocalDate.addDays(backCursor, -1);
        continue;
      }
      final outcome = effective[backCursor];
      if (pausedDates.contains(backCursor) && outcome != DayOutcome.done) {
        backCursor = LocalDate.addDays(backCursor, -1);
        continue;
      }
      bounceBack = outcome == null || outcome == DayOutcome.missed;
      break;
    }

    return _StreakResult(
      currentStreak: current,
      bestStreak: best,
      bounceBack: bounceBack,
    );
  }

  static _StreakResult _computeWeeklyStreaks(
    HabitScheduleInput habit,
    Map<String, HabitLogEntry> logByDate, {
    required String today,
    required int weekStartDay,
    Set<String> pausedDates = const <String>{},
  }) {
    final target = habit.timesPerWeek ?? 1;
    if (target <= 0 || habit.createdDate.compareTo(today) > 0) {
      return const _StreakResult(
        currentStreak: 0,
        bestStreak: 0,
        bounceBack: false,
      );
    }

    bool isWeekFullyPaused(String weekStart) {
      if (pausedDates.isEmpty) return false;
      for (var i = 0; i < 7; i++) {
        if (!pausedDates.contains(LocalDate.addDays(weekStart, i))) {
          return false;
        }
      }
      return true;
    }

    final firstWeek = LocalDate.startOfWeek(
      habit.createdDate,
      weekStartDay: weekStartDay,
    );
    final currentWeek = LocalDate.startOfWeek(
      today,
      weekStartDay: weekStartDay,
    );

    final completionsByWeek = <String, int>{};
    for (final entry in logByDate.values) {
      if (entry.status != HabitLogStatus.done) continue;
      final week = LocalDate.startOfWeek(
        entry.date,
        weekStartDay: weekStartDay,
      );
      completionsByWeek[week] = (completionsByWeek[week] ?? 0) + 1;
    }

    // Best streak (chronological).
    var best = 0;
    var running = 0;
    var weekCursor = firstWeek;
    while (weekCursor.compareTo(currentWeek) <= 0) {
      final count = completionsByWeek[weekCursor] ?? 0;
      if (count >= target) {
        running++;
        if (running > best) best = running;
      } else if (isWeekFullyPaused(weekCursor)) {
        // Fully paused week neither breaks nor adds to streak.
      } else if (weekCursor != currentWeek) {
        running = 0;
      }
      weekCursor = LocalDate.addDays(weekCursor, 7);
    }

    // Current streak (backward from currentWeek).
    var current = 0;
    weekCursor = currentWeek;
    while (weekCursor.compareTo(firstWeek) >= 0) {
      final count = completionsByWeek[weekCursor] ?? 0;
      if (count >= target) {
        current++;
      } else if (isWeekFullyPaused(weekCursor)) {
        // Fully paused week preserves streak.
      } else if (weekCursor != currentWeek) {
        break;
      }
      // Current week still in progress does not break the streak.
      weekCursor = LocalDate.addDays(weekCursor, -7);
    }

    // bounceBack: previous completed non-paused week existed and missed target.
    var prevWeek = LocalDate.addDays(currentWeek, -7);
    while (prevWeek.compareTo(firstWeek) >= 0 &&
        isWeekFullyPaused(prevWeek) &&
        (completionsByWeek[prevWeek] ?? 0) < target) {
      prevWeek = LocalDate.addDays(prevWeek, -7);
    }
    final bounceBack =
        prevWeek.compareTo(firstWeek) >= 0 &&
        (completionsByWeek[prevWeek] ?? 0) < target;

    return _StreakResult(
      currentStreak: current,
      bestStreak: best,
      bounceBack: bounceBack,
    );
  }

  static double _completionRate(
    HabitScheduleInput habit,
    Map<String, DayOutcome> effective, {
    required String today,
    required int windowDays,
    Set<String> pausedDates = const <String>{},
  }) {
    final windowStart = LocalDate.addDays(today, -(windowDays - 1));
    final start = LocalDate.max(windowStart, habit.createdDate);
    if (start.compareTo(today) > 0) return 0;

    if (habit.scheduleType == ScheduleType.timesPerWeek) {
      final target = habit.timesPerWeek ?? 1;
      if (target <= 0) return 0;
      var nonPausedDays = 0;
      var done = 0;
      for (final date in LocalDate.rangeInclusive(start, today)) {
        final outcome = effective[date];
        if (outcome == DayOutcome.done) {
          done++;
          nonPausedDays++;
        } else if (!pausedDates.contains(date)) {
          nonPausedDays++;
        }
      }
      final expected = (nonPausedDays / 7.0) * target;
      if (expected <= 0) return 0;
      final ratio = done / expected;
      return ratio > 1.0 ? 1.0 : ratio;
    }

    var scheduled = 0;
    var done = 0;
    for (final date in LocalDate.rangeInclusive(start, today)) {
      if (!isScheduled(habit, date)) continue;
      final outcome = effective[date];
      if (pausedDates.contains(date) && outcome != DayOutcome.done) {
        continue;
      }
      if (outcome == DayOutcome.skipped || outcome == DayOutcome.frozen) {
        continue;
      }
      if (date == today && outcome == null) {
        // Pending today does not penalize completion rate until the day ends.
        continue;
      }
      scheduled++;
      if (outcome == DayOutcome.done) done++;
    }

    if (scheduled == 0) return 0;
    return done / scheduled;
  }

  static List<HeatmapDay> _buildHabitHeatmap90(
    HabitScheduleInput habit,
    Map<String, HabitLogEntry> logByDate,
    Map<String, DayOutcome> effective, {
    required String today,
    Set<String> pausedDates = const <String>{},
  }) {
    final start = LocalDate.addDays(today, -89);
    return LocalDate.rangeInclusive(start, today)
        .map((String date) {
          if (date.compareTo(habit.createdDate) < 0) {
            return HeatmapDay(
              date: date,
              level: 0,
              outcome: DayOutcome.beforeCreation,
            );
          }

          if (!isScheduled(habit, date)) {
            return HeatmapDay(
              date: date,
              level: 0,
              outcome: DayOutcome.unscheduled,
            );
          }

          final outcome = effective[date];
          if (outcome == DayOutcome.done) {
            final log = logByDate[date];
            final target = habit.targetValue;
            final level = (target != null && target > 0 && log?.value != null)
                ? _ratioToLevel(log!.value! / target)
                : 4;
            return HeatmapDay(
              date: date,
              level: level,
              outcome: DayOutcome.done,
            );
          }
          if (pausedDates.contains(date)) {
            return HeatmapDay(date: date, level: 0, outcome: DayOutcome.paused);
          }
          if (outcome == DayOutcome.skipped || outcome == DayOutcome.frozen) {
            return HeatmapDay(date: date, level: 0, outcome: outcome!);
          }
          if (outcome == DayOutcome.missed || date.compareTo(today) < 0) {
            return HeatmapDay(date: date, level: 0, outcome: DayOutcome.missed);
          }
          return HeatmapDay(date: date, level: 0, outcome: DayOutcome.pending);
        })
        .toList(growable: false);
  }

  static _WeekdayPair _computeBestAndWorstWeekday(
    HabitScheduleInput habit,
    Map<String, DayOutcome> effective, {
    required String today,
    Set<String> pausedDates = const <String>{},
  }) {
    if (habit.createdDate.compareTo(today) > 0) {
      return const _WeekdayPair(best: null, worst: null);
    }

    final scheduled = <int, int>{};
    final done = <int, int>{};

    for (final date in LocalDate.rangeInclusive(habit.createdDate, today)) {
      if (!isScheduled(habit, date)) continue;
      final outcome = effective[date];
      if (pausedDates.contains(date) && outcome != DayOutcome.done) {
        continue;
      }
      if (outcome == DayOutcome.skipped || outcome == DayOutcome.frozen) {
        continue;
      }
      if (date == today && outcome == null) continue;

      final wd = LocalDate.weekday(date);
      scheduled[wd] = (scheduled[wd] ?? 0) + 1;
      if (outcome == DayOutcome.done) {
        done[wd] = (done[wd] ?? 0) + 1;
      }
    }

    if (scheduled.isEmpty) {
      return const _WeekdayPair(best: null, worst: null);
    }

    int? bestDay;
    double bestRate = -1;
    int? worstDay;
    double worstRate = 2;

    final days = scheduled.keys.toList()..sort();
    for (final wd in days) {
      final rate = (done[wd] ?? 0) / scheduled[wd]!;
      if (rate > bestRate) {
        bestRate = rate;
        bestDay = wd;
      }
      if (rate < worstRate) {
        worstRate = rate;
        worstDay = wd;
      }
    }

    return _WeekdayPair(best: bestDay, worst: worstDay);
  }

  static int _ratioToLevel(double ratio) {
    if (ratio <= 0) return 0;
    if (ratio <= 0.25) return 1;
    if (ratio <= 0.5) return 2;
    if (ratio < 1.0) return 3;
    return 4;
  }
}

class _StreakResult {
  const _StreakResult({
    required this.currentStreak,
    required this.bestStreak,
    required this.bounceBack,
  });

  final int currentStreak;
  final int bestStreak;
  final bool bounceBack;
}

class _WeekdayPair {
  const _WeekdayPair({required this.best, required this.worst});

  final int? best;
  final int? worst;
}
