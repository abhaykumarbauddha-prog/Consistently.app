import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_engine.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('paused days preserve streak, exclude from rate, and show paused', () {
    const habit = HabitScheduleInput(
      id: 'h1',
      scheduleType: ScheduleType.daily,
      createdDate: '2026-12-16',
    );
    final logs = <HabitLogEntry>[
      const HabitLogEntry(date: '2026-12-16', status: HabitLogStatus.done),
      const HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
      // 12-18 & 12-19 paused with no logs
      // 12-20 done
      const HabitLogEntry(date: '2026-12-20', status: HabitLogStatus.done),
    ];
    final paused = <String>{'2026-12-18', '2026-12-19'};

    final stats = StreakEngine.compute(
      habit,
      logs,
      today: '2026-12-20',
      pausedDates: paused,
    );
    expect(stats.currentStreak, 3);
    expect(stats.bestStreak, 3);
    expect(stats.bounceBack, isFalse);
    // 3 non-paused scheduled days, all done -> 100%
    expect(stats.completionRate7, 1.0);

    final day18 = stats.heatmap90.firstWhere(
      (HeatmapDay d) => d.date == '2026-12-18',
    );
    expect(day18.outcome, DayOutcome.paused);

    // Overall heatmap shows paused when all habits paused on that day.
    final overall = StreakEngine.computeOverallHeatmap(
      const <HabitScheduleInput>[habit],
      <String, List<HabitLogEntry>>{'h1': logs},
      today: '2026-12-20',
      pausedDatesByHabit: <String, Set<String>>{'h1': paused},
    );
    final overall18 = overall.firstWhere(
      (HeatmapDay d) => d.date == '2026-12-18',
    );
    expect(overall18.outcome, DayOutcome.paused);
  });

  test('done log on a paused day counts as normal done', () {
    const habit = HabitScheduleInput(
      id: 'h1',
      scheduleType: ScheduleType.daily,
      createdDate: '2026-12-19',
    );
    final stats = StreakEngine.compute(
      habit,
      const <HabitLogEntry>[
        HabitLogEntry(date: '2026-12-19', status: HabitLogStatus.done),
        HabitLogEntry(date: '2026-12-20', status: HabitLogStatus.done),
      ],
      today: '2026-12-20',
      pausedDates: const <String>{'2026-12-20'},
    );
    expect(stats.currentStreak, 2);
    expect(stats.totalCompletions, 2);
    final day20 = stats.heatmap90.firstWhere(
      (HeatmapDay d) => d.date == '2026-12-20',
    );
    expect(day20.outcome, DayOutcome.done);
  });

  test('empty pausedDates produces identical output to default call', () {
    const habit = HabitScheduleInput(
      id: 'h1',
      scheduleType: ScheduleType.daily,
      createdDate: '2026-12-15',
    );
    const logs = <HabitLogEntry>[
      HabitLogEntry(date: '2026-12-15', status: HabitLogStatus.done),
      HabitLogEntry(date: '2026-12-16', status: HabitLogStatus.done),
      HabitLogEntry(date: '2026-12-18', status: HabitLogStatus.done),
    ];
    final a = StreakEngine.compute(habit, logs, today: '2026-12-20');
    final b = StreakEngine.compute(
      habit,
      logs,
      today: '2026-12-20',
      pausedDates: const <String>{},
    );
    expect(a.currentStreak, b.currentStreak);
    expect(a.bestStreak, b.bestStreak);
    expect(a.bounceBack, b.bounceBack);
    expect(a.completionRate7, b.completionRate7);
    expect(a.completionRate30, b.completionRate30);
    expect(a.completionRate90, b.completionRate90);
  });

  test('times_per_week preserves streak across a fully paused week', () {
    const habit = HabitScheduleInput(
      id: 'h1',
      scheduleType: ScheduleType.timesPerWeek,
      timesPerWeek: 2,
      createdDate: '2026-12-07', // Monday
    );
    // Week 1 (Dec 7-13): 2 done -> success
    // Week 2 (Dec 14-20): fully paused
    // Week 3 (Dec 21-27): current week pending
    final paused = <String>{
      '2026-12-14',
      '2026-12-15',
      '2026-12-16',
      '2026-12-17',
      '2026-12-18',
      '2026-12-19',
      '2026-12-20',
    };
    final stats = StreakEngine.compute(
      habit,
      const <HabitLogEntry>[
        HabitLogEntry(date: '2026-12-08', status: HabitLogStatus.done),
        HabitLogEntry(date: '2026-12-10', status: HabitLogStatus.done),
      ],
      today: '2026-12-22',
      pausedDates: paused,
    );
    expect(stats.currentStreak, 1);
    expect(stats.bounceBack, isFalse);
  });
}
