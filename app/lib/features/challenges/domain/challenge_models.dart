import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_models.dart';

/// Allowed sprint lengths for local & group challenges.
enum ChallengeDuration {
  week(7),
  twoWeeks(14),
  month(30);

  const ChallengeDuration(this.days);

  final int days;
}

/// Pure-Dart local challenge sprint tied to a single habit.
class Challenge {
  const Challenge({
    required this.id,
    required this.name,
    required this.habitId,
    required this.startDate,
    required this.duration,
  });

  final String id;
  final String name;
  final String habitId;

  /// Local calendar start day (`"YYYY-MM-DD"`).
  final String startDate;
  final ChallengeDuration duration;

  String get endDate => LocalDate.addDays(startDate, duration.days - 1);
}

/// Computed sprint progress safe for privacy-preserving share cards.
class ChallengeProgress {
  const ChallengeProgress({
    required this.challengeName,
    required this.completedDays,
    required this.totalDays,
    required this.currentStreak,
    required this.isComplete,
    required this.heatmapCells,
  });

  final String challengeName;
  final int completedDays;
  final int totalDays;
  final int currentStreak;
  final bool isComplete;

  /// One cell per sprint day (`duration.days` items).
  final List<HeatmapDay> heatmapCells;
}

/// Pure-Dart calculator for 7/14/30-day challenge progress.
abstract final class ChallengeCalculator {
  static ChallengeProgress compute({
    required Challenge challenge,
    required Iterable<HabitLogEntry> habitLogs,
    required String today,
  }) {
    final logByDate = <String, HabitLogEntry>{
      for (final log in habitLogs) log.date: log,
    };

    final dates = LocalDate.rangeInclusive(
      challenge.startDate,
      challenge.endDate,
    );
    var completed = 0;
    final cells = <HeatmapDay>[];

    for (final date in dates) {
      final log = logByDate[date];
      if (log?.status == HabitLogStatus.done) {
        completed++;
        cells.add(HeatmapDay(date: date, level: 4, outcome: DayOutcome.done));
      } else if (log?.status == HabitLogStatus.skipped) {
        cells.add(
          HeatmapDay(date: date, level: 0, outcome: DayOutcome.skipped),
        );
      } else if (log?.status == HabitLogStatus.frozen) {
        cells.add(HeatmapDay(date: date, level: 0, outcome: DayOutcome.frozen));
      } else if (date.compareTo(today) < 0) {
        cells.add(HeatmapDay(date: date, level: 0, outcome: DayOutcome.missed));
      } else {
        cells.add(
          HeatmapDay(date: date, level: 0, outcome: DayOutcome.pending),
        );
      }
    }

    // Current sprint streak (ending at the latest sprint day <= today).
    final effectiveEnd = LocalDate.min(today, challenge.endDate);
    var streak = 0;
    if (effectiveEnd.compareTo(challenge.startDate) >= 0) {
      var cursor = effectiveEnd;
      while (cursor.compareTo(challenge.startDate) >= 0) {
        final log = logByDate[cursor];
        if (log?.status == HabitLogStatus.done) {
          streak++;
        } else if (log?.status == HabitLogStatus.skipped ||
            log?.status == HabitLogStatus.frozen) {
          // Holds streak.
        } else if (cursor == today && log == null) {
          // Today still pending.
        } else {
          break;
        }
        cursor = LocalDate.addDays(cursor, -1);
      }
    }

    return ChallengeProgress(
      challengeName: challenge.name,
      completedDays: completed,
      totalDays: challenge.duration.days,
      currentStreak: streak,
      isComplete: today.compareTo(challenge.endDate) > 0,
      heatmapCells: cells,
    );
  }
}
