import 'package:consistently/features/checkin/domain/checkin_models.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:consistently/features/stats/domain/weekly_autopsy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WeeklyAutopsyEngine', () {
    test('empty week returns 0% and no suggestion', () {
      final report = WeeklyAutopsyEngine.analyze(
        habits: const <AutopsyHabitInput>[],
        checkins: const <EveningCheckinEntry>[],
        today: '2026-12-27',
      );

      expect(report.weeklyPercent, 0);
      expect(report.scheduledUnits, 0);
      expect(report.winsCount, 0);
      expect(report.highestFrictionHabit, isNull);
      expect(report.suggestion, isNull);
    });

    test('100% week returns no friction and no suggestion', () {
      const schedule = HabitScheduleInput(
        id: 'h1',
        scheduleType: ScheduleType.daily,
        scheduleDays: <int>[],
        createdDate: '2026-12-01',
      );
      final logs = List<HabitLogEntry>.generate(
        7,
        (int i) => HabitLogEntry(
          date: '2026-12-${(21 + i).toString().padLeft(2, '0')}',
          status: HabitLogStatus.done,
        ),
      );

      final report = WeeklyAutopsyEngine.analyze(
        habits: <AutopsyHabitInput>[
          AutopsyHabitInput(
            name: 'Code',
            type: HabitType.yesNo,
            timeOfDay: TimeOfDayBucket.morning,
            schedule: schedule,
            logs: logs,
          ),
        ],
        checkins: const <EveningCheckinEntry>[],
        today: '2026-12-27',
      );

      expect(report.weeklyPercent, 100);
      expect(report.winsCount, 7);
      expect(report.highestFrictionHabit, isNull);
      expect(report.suggestion, isNull);
    });

    test('evening habit failing >= 3 times suggests moving to Morning', () {
      const schedule = HabitScheduleInput(
        id: 'h2',
        scheduleType: ScheduleType.daily,
        scheduleDays: <int>[],
        createdDate: '2026-12-01',
      );

      final report = WeeklyAutopsyEngine.analyze(
        habits: const <AutopsyHabitInput>[
          AutopsyHabitInput(
            name: 'Read',
            type: HabitType.yesNo,
            timeOfDay: TimeOfDayBucket.evening,
            schedule: schedule,
            logs: <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-21', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-22', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-23', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-24', status: HabitLogStatus.skipped),
            ],
          ),
        ],
        checkins: const <EveningCheckinEntry>[],
        today: '2026-12-27',
      );

      expect(report.highestFrictionHabit?.habitName, 'Read');
      expect(report.highestFrictionHabit?.frictionCount, 4);
      expect(report.mostMissedBucket, TimeOfDayBucket.evening);
      expect(report.suggestion?.type, AutopsyFixType.moveToMorning);
    });

    test('timed habit failing >= 3 times suggests lowering target by 25%', () {
      const schedule = HabitScheduleInput(
        id: 'h3',
        scheduleType: ScheduleType.daily,
        scheduleDays: <int>[],
        createdDate: '2026-12-01',
        targetValue: 60,
      );

      final report = WeeklyAutopsyEngine.analyze(
        habits: const <AutopsyHabitInput>[
          AutopsyHabitInput(
            name: 'Deep work',
            type: HabitType.timed,
            timeOfDay: TimeOfDayBucket.morning,
            schedule: schedule,
            logs: <HabitLogEntry>[
              HabitLogEntry(date: '2026-12-21', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-22', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-23', status: HabitLogStatus.done),
              HabitLogEntry(date: '2026-12-24', status: HabitLogStatus.done),
            ],
          ),
        ],
        checkins: const <EveningCheckinEntry>[],
        today: '2026-12-27',
      );

      expect(report.suggestion?.type, AutopsyFixType.lowerTarget25);
      expect(report.suggestion?.proposedTarget, 45);
    });

    test(
      '2 misses on daily yes_no habit suggests switching to weekly target',
      () {
        const schedule = HabitScheduleInput(
          id: 'h4',
          scheduleType: ScheduleType.daily,
          scheduleDays: <int>[],
          createdDate: '2026-12-01',
        );

        final report = WeeklyAutopsyEngine.analyze(
          habits: const <AutopsyHabitInput>[
            AutopsyHabitInput(
              name: 'Gym',
              type: HabitType.yesNo,
              timeOfDay: TimeOfDayBucket.anytime,
              schedule: schedule,
              logs: <HabitLogEntry>[
                HabitLogEntry(date: '2026-12-21', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-22', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-23', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-24', status: HabitLogStatus.done),
                HabitLogEntry(date: '2026-12-25', status: HabitLogStatus.done),
              ],
            ),
          ],
          checkins: const <EveningCheckinEntry>[],
          today: '2026-12-27',
        );

        expect(report.suggestion?.type, AutopsyFixType.switchToWeekly);
        expect(report.suggestion?.proposedTimesPerWeek, 5);
      },
    );

    test(
      'picks top blocker inside the 7-day window and ignores older entries',
      () {
        final report = WeeklyAutopsyEngine.analyze(
          habits: const <AutopsyHabitInput>[],
          checkins: const <EveningCheckinEntry>[
            // Older than 7-day window -> ignored.
            EveningCheckinEntry(
              date: '2026-12-10',
              blocker: CheckinBlocker.tooMuchWork,
            ),
            EveningCheckinEntry(
              date: '2026-12-11',
              blocker: CheckinBlocker.tooMuchWork,
            ),
            EveningCheckinEntry(
              date: '2026-12-12',
              blocker: CheckinBlocker.tooMuchWork,
            ),
            // Inside 2026-12-21..2026-12-27:
            EveningCheckinEntry(
              date: '2026-12-22',
              blocker: CheckinBlocker.tired,
            ),
            EveningCheckinEntry(
              date: '2026-12-24',
              blocker: CheckinBlocker.tired,
            ),
            EveningCheckinEntry(
              date: '2026-12-26',
              blocker: CheckinBlocker.phoneOrSocialMedia,
            ),
          ],
          today: '2026-12-27',
        );

        expect(report.topBlocker?.blocker, CheckinBlocker.tired);
        expect(report.topBlocker?.count, 2);
        expect(report.topBlocker?.totalWithBlocker, 3);
      },
    );

    test('isWeekEndDay respects configured weekStartDay', () {
      // 2026-12-27 is Sunday, 2026-12-26 is Saturday.
      expect(
        WeeklyAutopsyEngine.isWeekEndDay(
          today: '2026-12-27',
          weekStartDay: DateTime.monday,
        ),
        isTrue,
      );
      expect(
        WeeklyAutopsyEngine.isWeekEndDay(
          today: '2026-12-26',
          weekStartDay: DateTime.monday,
        ),
        isFalse,
      );
      expect(
        WeeklyAutopsyEngine.isWeekEndDay(
          today: '2026-12-26',
          weekStartDay: DateTime.sunday,
        ),
        isTrue,
      );
    });
  });
}
