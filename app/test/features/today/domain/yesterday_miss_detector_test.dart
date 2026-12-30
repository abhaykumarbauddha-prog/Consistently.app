import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:consistently/features/today/domain/hard_day_policy.dart';
import 'package:consistently/features/today/domain/yesterday_miss_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('YesterdayMissDetector', () {
    test(
      'detects missed daily habit yesterday and hides when resolved today',
      () {
        const habit = HabitScheduleInput(
          id: 'h1',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-01',
        );

        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: habit,
            logs: const <HabitLogEntry>[],
            today: '2026-12-20',
          ),
          isTrue,
        );

        // Resolved today -> hidden automatically.
        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: habit,
            logs: const <HabitLogEntry>[],
            today: '2026-12-20',
            todayLog: const HabitLogEntry(
              date: '2026-12-20',
              status: HabitLogStatus.done,
            ),
          ),
          isFalse,
        );
      },
    );

    test(
      'respects weekday schedules (unscheduled yesterday is not missed)',
      () {
        // 2026-12-20 is Sunday; yesterday (2026-12-19) is Saturday (weekday 6).
        const monWedFri = HabitScheduleInput(
          id: 'h2',
          scheduleType: ScheduleType.weekdays,
          scheduleDays: <int>[1, 3, 5],
          createdDate: '2026-12-01',
        );

        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: monWedFri,
            logs: const <HabitLogEntry>[],
            today: '2026-12-20',
          ),
          isFalse,
        );
      },
    );

    test('respects paused dates (Exam Mode)', () {
      const habit = HabitScheduleInput(
        id: 'h3',
        scheduleType: ScheduleType.daily,
        scheduleDays: <int>[],
        createdDate: '2026-12-01',
      );

      expect(
        YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
          habit: habit,
          logs: const <HabitLogEntry>[],
          today: '2026-12-20',
          pausedDates: const <String>{'2026-12-19'},
        ),
        isFalse,
      );
    });

    test(
      'respects skip and freeze cap (3rd freeze in month counts as missed)',
      () {
        const habit = HabitScheduleInput(
          id: 'h4',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-01',
        );

        // Skipped yesterday -> not missed.
        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-19', status: HabitLogStatus.skipped),
            ],
            today: '2026-12-20',
          ),
          isFalse,
        );

        // 2nd freeze in month -> protects yesterday.
        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-05', status: HabitLogStatus.frozen),
              HabitLogEntry(date: '2026-12-19', status: HabitLogStatus.frozen),
            ],
            today: '2026-12-20',
          ),
          isFalse,
        );

        // 3rd freeze in month -> over cap, treated honestly as missed.
        expect(
          YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-05', status: HabitLogStatus.frozen),
              HabitLogEntry(date: '2026-12-10', status: HabitLogStatus.frozen),
              HabitLogEntry(date: '2026-12-19', status: HabitLogStatus.frozen),
            ],
            today: '2026-12-20',
          ),
          isTrue,
        );
      },
    );

    test('handles times_per_week schedules via StreakEngine bounceBack', () {
      // Today is Monday 2026-12-21; previous week was Mon 2026-12-14..Sun 2026-12-20.
      const weeklyHabit = HabitScheduleInput(
        id: 'h5',
        scheduleType: ScheduleType.timesPerWeek,
        scheduleDays: <int>[],
        timesPerWeek: 3,
        createdDate: '2026-12-01',
      );

      expect(
        YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
          habit: weeklyHabit,
          logs: const <HabitLogEntry>[
            HabitLogEntry(date: '2026-12-14', status: HabitLogStatus.done),
          ],
          today: '2026-12-21',
        ),
        isTrue,
      );

      expect(
        YesterdayMissDetector.isMissedYesterdayAndUnresolvedToday(
          habit: weeklyHabit,
          logs: const <HabitLogEntry>[
            HabitLogEntry(date: '2026-12-14', status: HabitLogStatus.done),
            HabitLogEntry(date: '2026-12-16', status: HabitLogStatus.done),
            HabitLogEntry(date: '2026-12-18', status: HabitLogStatus.done),
          ],
          today: '2026-12-21',
        ),
        isFalse,
      );
    });

    test('Hard Day cap blocks enabling a 5th hard day in the same month', () {
      expect(
        HardDayPolicy.canEnableHardDay(
          usedThisMonth: HardDayPolicy.maxHardDaysPerMonth,
          alreadyActiveToday: false,
        ),
        isFalse,
      );
      expect(
        HardDayPolicy.canEnableHardDay(
          usedThisMonth: HardDayPolicy.maxHardDaysPerMonth,
          alreadyActiveToday: true,
        ),
        isTrue,
      );
    });

    test(
      'missedTwoConsecutiveScheduledDays detects 2 misses and respects pauses',
      () {
        const habit = HabitScheduleInput(
          id: 'h6',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-01',
        );

        // Both Dec 18 and Dec 19 missed -> true.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
            ],
            today: '2026-12-20',
          ),
          isTrue,
        );

        // Dec 18 completed -> only 1 miss -> false.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-18', status: HabitLogStatus.done),
            ],
            today: '2026-12-20',
          ),
          isFalse,
        );

        // Dec 18 paused, Dec 17 done, Dec 19 missed -> only 1 unpaused miss -> false.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
            ],
            pausedDates: const <String>{'2026-12-18'},
            today: '2026-12-20',
          ),
          isFalse,
        );
      },
    );

    test(
      'missedTwoConsecutiveScheduledDays detects 2 misses and respects pauses',
      () {
        const habit = HabitScheduleInput(
          id: 'h6',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-01',
        );

        // Both Dec 18 and Dec 19 missed -> true.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
            ],
            today: '2026-12-20',
          ),
          isTrue,
        );

        // Dec 18 completed -> only 1 miss -> false.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-18', status: HabitLogStatus.done),
            ],
            today: '2026-12-20',
          ),
          isFalse,
        );

        // Dec 18 paused, Dec 17 done, Dec 19 missed -> only 1 unpaused miss -> false.
        expect(
          YesterdayMissDetector.missedTwoConsecutiveScheduledDays(
            habit: habit,
            logs: const <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
            ],
            pausedDates: const <String>{'2026-12-18'},
            today: '2026-12-20',
          ),
          isFalse,
        );
      },
    );
  });
}
