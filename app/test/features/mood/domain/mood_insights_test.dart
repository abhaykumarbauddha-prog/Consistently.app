import 'package:consistently/features/mood/domain/mood_models.dart';
import 'package:consistently/features/stats/domain/local_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('requires at least 14 entries before producing insights', () {
    final thirteen = List<MoodLogEntry>.generate(
      13,
      (int i) => MoodLogEntry(
        date: LocalDate.addDays('2026-12-01', i),
        mood: 4,
        energy: 3,
      ),
    );
    final res = MoodInsightsCalculator.compute(
      entries: thirteen,
      completionRateByDate: const <String, double>{},
    );
    expect(res.hasEnoughData, isFalse);
    expect(res.totalEntries, 13);
    expect(res.avgEnergyByWeekday, isEmpty);
    expect(res.completionComparison, isNull);
  });

  test('computes avg energy by weekday and >=80% vs <80% mood buckets', () {
    final entries = List<MoodLogEntry>.generate(14, (int i) {
      final date = LocalDate.addDays('2026-12-07', i); // Starts Monday
      final isHigh = i < 7;
      return MoodLogEntry(
        date: date,
        mood: isHigh ? 4 : 2,
        energy: isHigh ? 5 : 3,
      );
    });
    final rates = <String, double>{
      for (var i = 0; i < 14; i++)
        LocalDate.addDays('2026-12-07', i): i < 7 ? 0.8 : 0.79,
    };

    final res = MoodInsightsCalculator.compute(
      entries: entries,
      completionRateByDate: rates,
    );
    expect(res.hasEnoughData, isTrue);
    expect(res.avgEnergyByWeekday.length, 7);
    // Each weekday appears twice: energy 5 and 3 -> avg 4.0
    expect(res.avgEnergyByWeekday[DateTime.monday], closeTo(4.0, 0.0001));
    expect(res.completionComparison?.highCompletionDays, 7);
    expect(
      res.completionComparison?.highCompletionAvgMood,
      closeTo(4.0, 0.0001),
    );
    expect(res.completionComparison?.lowCompletionDays, 7);
    expect(
      res.completionComparison?.lowCompletionAvgMood,
      closeTo(2.0, 0.0001),
    );
  });

  test('validates mood and energy scale bounds 1..5', () {
    expect(
      () => MoodInsightsCalculator.validateScale(0, 'mood'),
      throwsArgumentError,
    );
    expect(
      () => MoodInsightsCalculator.validateScale(6, 'energy'),
      throwsArgumentError,
    );
    MoodInsightsCalculator.validateScale(1, 'mood');
    MoodInsightsCalculator.validateScale(5, 'energy');
  });
}
