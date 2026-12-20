import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/local_date.dart';
import 'package:consistently/features/stats/domain/streak_engine.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HabitScheduleInput dailyHabit({
    String id = 'h1',
    String createdDate = '2026-12-01',
    int? targetValue,
  }) => HabitScheduleInput(
    id: id,
    scheduleType: ScheduleType.daily,
    createdDate: createdDate,
    targetValue: targetValue,
  );

  HabitLogEntry done(String date, {int? value}) =>
      HabitLogEntry(date: date, status: HabitLogStatus.done, value: value);

  HabitLogEntry skipped(String date) =>
      HabitLogEntry(date: date, status: HabitLogStatus.skipped);

  HabitLogEntry frozen(String date) =>
      HabitLogEntry(date: date, status: HabitLogStatus.frozen);

  group('Boundaries & calendar dates', () {
    test('handles month and year boundaries seamlessly', () {
      final habit = dailyHabit(createdDate: '2026-12-30');
      final stats = StreakEngine.compute(habit, <HabitLogEntry>[
        done('2026-12-30'),
        done('2026-12-31'),
        done('2027-01-01'),
        done('2027-01-02'),
      ], today: '2027-01-02');

      expect(stats.currentStreak, 4);
      expect(stats.bestStreak, 4);
      expect(stats.totalCompletions, 4);
      expect(stats.bounceBack, isFalse);
    });

    test('handles leap day (2024-02-29) as a real scheduled day', () {
      final habit = dailyHabit(createdDate: '2024-02-28');
      final stats = StreakEngine.compute(habit, <HabitLogEntry>[
        done('2024-02-28'),
        done('2024-02-29'),
        done('2024-03-01'),
      ], today: '2024-03-01');

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);

      // Missing leap day breaks the streak and triggers bounceBack on Mar 1.
      final missedLeap = StreakEngine.compute(habit, <HabitLogEntry>[
        done('2024-02-28'),
      ], today: '2024-03-01');
      expect(missedLeap.currentStreak, 0);
      expect(missedLeap.bestStreak, 1);
      expect(missedLeap.bounceBack, isTrue);
    });

    test('LocalDate rejects invalid dates', () {
      expect(() => LocalDate.parse('2026-02-30'), throwsFormatException);
      expect(() => LocalDate.parse('2026/12/20'), throwsFormatException);
    });
  });

  group('Today pending vs done & new habits', () {
    test('habit created today with no logs has 0 streak and no bounceBack', () {
      final habit = dailyHabit(createdDate: '2026-12-20');
      final stats = StreakEngine.compute(
        habit,
        const <HabitLogEntry>[],
        today: '2026-12-20',
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 0);
      expect(stats.totalCompletions, 0);
      expect(stats.bounceBack, isFalse);
      expect(stats.heatmap90, hasLength(90));
      expect(stats.heatmap90.last.outcome, DayOutcome.pending);
    });

    test(
      'today pending keeps streak from yesterday; today done increments',
      () {
        final habit = dailyHabit(createdDate: '2026-12-18');
        final logs = <HabitLogEntry>[done('2026-12-18'), done('2026-12-19')];

        final pending = StreakEngine.compute(habit, logs, today: '2026-12-20');
        expect(pending.currentStreak, 2);
        expect(pending.bounceBack, isFalse);
        expect(pending.completionRate7, 1.0);

        final completed = StreakEngine.compute(habit, <HabitLogEntry>[
          ...logs,
          done('2026-12-20'),
        ], today: '2026-12-20');
        expect(completed.currentStreak, 3);
        expect(completed.bestStreak, 3);
      },
    );
  });

  group('Weekdays-only habits', () {
    test('unscheduled weekends never break streak or trigger bounceBack', () {
      // 2026-12-18 is Friday, 19 Sat, 20 Sun, 21 Monday.
      const habit = HabitScheduleInput(
        id: 'gym',
        scheduleType: ScheduleType.weekdays,
        scheduleDays: <int>[1, 2, 3, 4, 5],
        createdDate: '2026-12-17',
      );

      final stats = StreakEngine.compute(
        habit,
        <HabitLogEntry>[
          done('2026-12-17'), // Thu
          done('2026-12-18'), // Fri
        ],
        today: '2026-12-21', // Mon (pending)
      );

      expect(stats.currentStreak, 2);
      expect(stats.bounceBack, isFalse);

      final weekendCell = stats.heatmap90.firstWhere(
        (HeatmapDay d) => d.date == '2026-12-19',
      );
      expect(weekendCell.outcome, DayOutcome.unscheduled);
    });
  });

  group('Skip & freeze monthly cap (max 2/month)', () {
    test('skip and up to 2 freezes preserve streak without adding to it', () {
      final habit = dailyHabit(createdDate: '2026-12-01');
      final logs = <HabitLogEntry>[
        done('2026-12-01'),
        skipped('2026-12-02'),
        frozen('2026-12-03'),
        done('2026-12-04'),
        frozen('2026-12-05'),
        done('2026-12-06'),
      ];

      final stats = StreakEngine.compute(habit, logs, today: '2026-12-06');
      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.totalCompletions, 3);
      expect(stats.bounceBack, isFalse);
      expect(StreakEngine.freezesUsedInMonth(logs, '2026-12'), 2);
    });

    test('3rd freeze in the same calendar month is treated as missed', () {
      final habit = dailyHabit(createdDate: '2026-12-01');
      final logs = <HabitLogEntry>[
        done('2026-12-01'),
        frozen('2026-12-02'),
        frozen('2026-12-03'),
        frozen('2026-12-04'), // 3rd freeze in Dec -> missed!
        done('2026-12-05'),
      ];

      final stats = StreakEngine.compute(habit, logs, today: '2026-12-05');
      expect(stats.currentStreak, 1);
      expect(stats.bestStreak, 1);
      final day4 = stats.heatmap90.firstWhere(
        (HeatmapDay d) => d.date == '2026-12-04',
      );
      expect(day4.outcome, DayOutcome.missed);
    });

    test('freeze counter resets across month boundary', () {
      final habit = dailyHabit(createdDate: '2026-11-28');
      final logs = <HabitLogEntry>[
        done('2026-11-28'),
        frozen('2026-11-29'),
        frozen('2026-11-30'),
        frozen('2026-12-01'), // 1st freeze in Dec -> valid!
        done('2026-12-02'),
      ];

      final stats = StreakEngine.compute(habit, logs, today: '2026-12-02');
      expect(stats.currentStreak, 2);
      expect(stats.bounceBack, isFalse);
    });
  });

  group('bounceBack flag', () {
    test('true when yesterday was missed; false when skipped/frozen', () {
      final habit = dailyHabit(createdDate: '2026-12-10');

      final missedYesterday = StreakEngine.compute(habit, <HabitLogEntry>[
        done('2026-12-10'),
      ], today: '2026-12-12');
      expect(missedYesterday.bounceBack, isTrue);

      final skippedYesterday = StreakEngine.compute(habit, <HabitLogEntry>[
        done('2026-12-10'),
        skipped('2026-12-11'),
      ], today: '2026-12-12');
      expect(skippedYesterday.bounceBack, isFalse);
    });
  });

  group('times_per_week & week-start configuration', () {
    test('tracks consecutive successful weeks and keeps current week open', () {
      // 2026-12-07 is Monday; 2026-12-14 is Monday; 2026-12-21 is Monday.
      const habit = HabitScheduleInput(
        id: 'weekly',
        scheduleType: ScheduleType.timesPerWeek,
        timesPerWeek: 2,
        createdDate: '2026-12-07',
      );

      final stats = StreakEngine.compute(
        habit,
        <HabitLogEntry>[
          done('2026-12-07'),
          done('2026-12-09'), // Week 1: 2/2 ✓
          done('2026-12-14'),
          done('2026-12-18'), // Week 2: 2/2 ✓
          done('2026-12-21'), // Week 3 (in progress): 1/2
        ],
        today: '2026-12-22',
        weekStartDay: DateTime.monday,
      );

      expect(stats.currentStreak, 2);
      expect(stats.bestStreak, 2);
      expect(stats.bounceBack, isFalse);
    });

    test(
      'weekStartDay = Sunday changes which week a Sunday log belongs to',
      () {
        // 2026-12-13 is Sunday.
        // With Monday start: 12-13 belongs to week 12-07..12-13.
        // With Sunday start: 12-13 belongs to week 12-13..12-19.
        const habit = HabitScheduleInput(
          id: 'weekly-sun',
          scheduleType: ScheduleType.timesPerWeek,
          timesPerWeek: 2,
          createdDate: '2026-12-13',
        );

        final logs = <HabitLogEntry>[
          done('2026-12-13'), // Sunday
          done('2026-12-14'), // Monday
        ];

        final mondayStart = StreakEngine.compute(
          habit,
          logs,
          today: '2026-12-16',
          weekStartDay: DateTime.monday,
        );
        final sundayStart = StreakEngine.compute(
          habit,
          logs,
          today: '2026-12-16',
          weekStartDay: DateTime.sunday,
        );

        expect(mondayStart.currentStreak, 0);
        expect(mondayStart.bounceBack, isTrue);
        expect(sundayStart.currentStreak, 1);
        expect(sundayStart.bounceBack, isFalse);
      },
    );
  });

  group('Stats, rates, weekdays & overall heatmap', () {
    test('computes best/worst weekday and 90-day overall heatmap levels', () {
      final h1 = dailyHabit(
        id: 'h1',
        createdDate: '2026-12-14',
        targetValue: 10,
      );
      final h2 = dailyHabit(id: 'h2', createdDate: '2026-12-14');

      // 2026-12-14 (Mon): h1 done 10/10, h2 done -> overall 4
      // 2026-12-15 (Tue): h1 done 5/10, h2 missed -> overall 2
      final s1 = StreakEngine.compute(h1, <HabitLogEntry>[
        done('2026-12-14', value: 10),
        done('2026-12-15', value: 5),
      ], today: '2026-12-15');

      expect(s1.bestWeekday, DateTime.monday);
      expect(s1.worstWeekday, DateTime.monday); // both days done 100%

      final overall = StreakEngine.computeOverallHeatmap(
        <HabitScheduleInput>[h1, h2],
        <String, List<HabitLogEntry>>{
          'h1': <HabitLogEntry>[
            done('2026-12-14', value: 10),
            done('2026-12-15', value: 5),
          ],
          'h2': <HabitLogEntry>[done('2026-12-14')],
        },
        today: '2026-12-15',
      );

      expect(overall, hasLength(90));
      expect(
        overall.firstWhere((HeatmapDay d) => d.date == '2026-12-14').level,
        4,
      );
      expect(
        overall.firstWhere((HeatmapDay d) => d.date == '2026-12-15').level,
        2,
      );
    });
  });
}
