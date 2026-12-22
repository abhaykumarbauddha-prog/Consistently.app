import '../../stats/domain/local_date.dart';

/// Pure-Dart snapshot of a single day's mood & energy log (1..5 scale).
class MoodLogEntry {
  const MoodLogEntry({
    required this.date,
    required this.mood,
    required this.energy,
  });

  final String date;
  final int mood;
  final int energy;
}

/// Factual comparison bucket for mood on `>=80%` vs `<80%` completion days.
class MoodCompletionComparison {
  const MoodCompletionComparison({
    required this.highCompletionDays,
    required this.highCompletionAvgMood,
    required this.lowCompletionDays,
    required this.lowCompletionAvgMood,
  });

  final int highCompletionDays;
  final double? highCompletionAvgMood;
  final int lowCompletionDays;
  final double? lowCompletionAvgMood;
}

/// Pure-Dart insights for mood & energy (requires at least 14 entries).
class MoodInsights {
  const MoodInsights({
    required this.totalEntries,
    required this.hasEnoughData,
    required this.avgEnergyByWeekday,
    required this.completionComparison,
  });

  final int totalEntries;
  final bool hasEnoughData;

  /// ISO weekday (`1 = Mon .. 7 = Sun`) -> average energy (`1.0..5.0`).
  final Map<int, double> avgEnergyByWeekday;
  final MoodCompletionComparison? completionComparison;
}

abstract final class MoodInsightsCalculator {
  static const int minEntriesForInsight = 14;
  static const double highCompletionThreshold = 0.8;

  static void validateScale(int value, String fieldName) {
    if (value < 1 || value > 5) {
      throw ArgumentError.value(value, fieldName, 'Must be between 1 and 5.');
    }
  }

  /// Computes factual mood & energy summaries.
  ///
  /// [completionRateByDate] maps `"YYYY-MM-DD"` to daily habit completion
  /// ratio in `0.0..1.0`. No causal wording is produced.
  static MoodInsights compute({
    required List<MoodLogEntry> entries,
    required Map<String, double> completionRateByDate,
  }) {
    if (entries.length < minEntriesForInsight) {
      return MoodInsights(
        totalEntries: entries.length,
        hasEnoughData: false,
        avgEnergyByWeekday: const <int, double>{},
        completionComparison: null,
      );
    }

    final energySums = <int, int>{};
    final energyCounts = <int, int>{};

    var highCount = 0;
    var highMoodSum = 0;
    var lowCount = 0;
    var lowMoodSum = 0;

    for (final entry in entries) {
      final wd = LocalDate.weekday(entry.date);
      energySums[wd] = (energySums[wd] ?? 0) + entry.energy;
      energyCounts[wd] = (energyCounts[wd] ?? 0) + 1;

      final rate = completionRateByDate[entry.date];
      if (rate != null) {
        if (rate >= highCompletionThreshold) {
          highCount++;
          highMoodSum += entry.mood;
        } else {
          lowCount++;
          lowMoodSum += entry.mood;
        }
      }
    }

    final avgByWeekday = <int, double>{
      for (final wd in energySums.keys.toList()..sort())
        wd: energySums[wd]! / energyCounts[wd]!,
    };

    return MoodInsights(
      totalEntries: entries.length,
      hasEnoughData: true,
      avgEnergyByWeekday: avgByWeekday,
      completionComparison: MoodCompletionComparison(
        highCompletionDays: highCount,
        highCompletionAvgMood: highCount == 0 ? null : highMoodSum / highCount,
        lowCompletionDays: lowCount,
        lowCompletionAvgMood: lowCount == 0 ? null : lowMoodSum / lowCount,
      ),
    );
  }
}
