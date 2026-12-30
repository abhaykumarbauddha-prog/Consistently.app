import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/rolling_momentum.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RollingMomentumCalculator', () {
    test('new user on Day 1 sees 0% before logging and 100% once done', () {
      const habit = HabitScheduleInput(
        id: 'h1',
        scheduleType: ScheduleType.daily,
        scheduleDays: <int>[],
        createdDate: '2026-12-30',
      );

      final before = RollingMomentumCalculator.compute(
        const <MomentumHabitInput>[
          MomentumHabitInput(schedule: habit, logs: <HabitLogEntry>[]),
        ],
        today: '2026-12-30',
      );
      expect(before.percent, 0);
      expect(before.scheduledUnits, 1);
      expect(before.days, hasLength(21));
      expect(before.days.last, LockInDayStatus.missed);

      final after = RollingMomentumCalculator.compute(
        const <MomentumHabitInput>[
          MomentumHabitInput(
            schedule: habit,
            logs: <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-30', status: HabitLogStatus.done),
            ],
          ),
        ],
        today: '2026-12-30',
      );
      expect(after.percent, 100);
      expect(after.lockInCompletedDays, 1);
      expect(after.days.last, LockInDayStatus.completed);
    });

    test(
      'excludes paused exam days from denominator and marks grid paused',
      () {
        const habit = HabitScheduleInput(
          id: 'h2',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-28',
        );

        final result = RollingMomentumCalculator.compute(
          const <MomentumHabitInput>[
            MomentumHabitInput(
              schedule: habit,
              logs: <HabitLogEntry>[
                HabitLogEntry(date: '2026-12-28', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-30', status: HabitLogStatus.done),
              ],
              pausedDates: <String>{'2026-12-29'},
            ),
          ],
          today: '2026-12-30',
        );

        // 2 scheduled (Dec 28, Dec 30), Dec 29 paused -> 2/2 = 100%.
        expect(result.scheduledUnits, 2);
        expect(result.completedUnits, 2);
        expect(result.percent, 100);
        expect(result.days[result.days.length - 2], LockInDayStatus.paused);
      },
    );

    test(
      'counts X-per-week completions positively without penalizing rest days',
      () {
        const weekly = HabitScheduleInput(
          id: 'h3',
          scheduleType: ScheduleType.timesPerWeek,
          scheduleDays: <int>[],
          timesPerWeek: 3,
          createdDate: '2026-12-10',
        );

        final result = RollingMomentumCalculator.compute(
          const <MomentumHabitInput>[
            MomentumHabitInput(
              schedule: weekly,
              logs: <HabitLogEntry>[
                HabitLogEntry(date: '2026-12-24', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-26', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-28', status: HabitLogStatus.done),
              ],
            ),
          ],
          today: '2026-12-30',
        );

        expect(result.scheduledUnits, 3);
        expect(result.completedUnits, 3);
        expect(result.percent, 100);
        expect(result.lockInCompletedDays, 3);
      },
    );

    test(
      'marks Hard Day entries honestly as hardDayWin and counts them in %',
      () {
        const habit = HabitScheduleInput(
          id: 'h4',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-29',
        );

        final result = RollingMomentumCalculator.compute(
          const <MomentumHabitInput>[
            MomentumHabitInput(
              schedule: habit,
              logs: <HabitLogEntry>[
                HabitLogEntry(date: '2026-12-29', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-30', status: HabitLogStatus.done),
              ],
              tinyDoneDates: <String>{'2026-12-30'},
            ),
          ],
          today: '2026-12-30',
        );

        expect(result.percent, 100);
        expect(result.lockInCompletedDays, 2);
        expect(result.days.last, LockInDayStatus.hardDayWin);
      },
    );

    test('empty habits list returns 0% and 21 empty boxes', () {
      final result = RollingMomentumCalculator.compute(
        const <MomentumHabitInput>[],
        today: '2026-12-30',
      );

      expect(result.percent, 0);
      expect(result.days, hasLength(21));
      expect(
        result.days.every((LockInDayStatus d) => d == LockInDayStatus.empty),
        isTrue,
      );
    });
  });
}
