import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/reminders/domain/reminder_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReminderPlanner', () {
    test('generates deterministic positive IDs for (habitId, date)', () {
      final a1 = ReminderPlanner.notificationIdFor('habit-1', '2026-12-20');
      final a2 = ReminderPlanner.notificationIdFor('habit-1', '2026-12-20');
      final b = ReminderPlanner.notificationIdFor('habit-1', '2026-12-21');
      final c = ReminderPlanner.notificationIdFor('habit-2', '2026-12-20');

      expect(a1, a2);
      expect(a1, greaterThan(0));
      expect(a1, isNot(b));
      expect(a1, isNot(c));
    });

    test('schedules 7 days ahead and suppresses completed or past slots', () {
      const habit = ReminderHabitInput(
        id: 'h1',
        name: 'Code practice',
        scheduleType: ScheduleType.daily,
        createdDate: '2026-12-01',
        reminderTime: '20:00',
      );

      final plan = ReminderPlanner.plan(
        habits: const <ReminderHabitInput>[habit],
        existingLogs: const <ReminderLogRef>[
          ReminderLogRef(habitId: 'h1', date: '2026-12-20'), // done today
          ReminderLogRef(habitId: 'h1', date: '2026-12-22'), // skipped/frozen
        ],
        today: '2026-12-20',
        nowHour: 10,
        nowMinute: 0,
      );

      expect(plan.toSchedule.map((PlannedNotification p) => p.date), <String>[
        '2026-12-21',
        '2026-12-23',
        '2026-12-24',
        '2026-12-25',
        '2026-12-26',
      ]);
      expect(
        plan.toCancelIds,
        containsAll(<int>[
          ReminderPlanner.notificationIdFor('h1', '2026-12-20'),
          ReminderPlanner.notificationIdFor('h1', '2026-12-22'),
        ]),
      );
    });

    test('skips today when reminderTime has already passed', () {
      const habit = ReminderHabitInput(
        id: 'h1',
        name: 'Morning gym',
        scheduleType: ScheduleType.daily,
        createdDate: '2026-12-01',
        reminderTime: '06:30',
      );

      final plan = ReminderPlanner.plan(
        habits: const <ReminderHabitInput>[habit],
        existingLogs: const <ReminderLogRef>[],
        today: '2026-12-20',
        nowHour: 9,
        nowMinute: 0,
      );

      expect(
        plan.toSchedule.any((PlannedNotification p) => p.date == '2026-12-20'),
        isFalse,
      );
      expect(plan.toSchedule, hasLength(6));
      expect(
        plan.toCancelIds,
        contains(ReminderPlanner.notificationIdFor('h1', '2026-12-20')),
      );
    });

    test('respects weekdays schedule and excludes archived habits', () {
      // 2026-12-21 is Monday, 22 Tue, 23 Wed, 24 Thu, 25 Fri, 26 Sat, 27 Sun.
      const monWedFri = ReminderHabitInput(
        id: 'gym',
        name: 'Gym',
        scheduleType: ScheduleType.weekdays,
        scheduleDays: <int>[1, 3, 5],
        createdDate: '2026-12-01',
        reminderTime: '18:00',
      );
      const archived = ReminderHabitInput(
        id: 'old',
        name: 'Old habit',
        scheduleType: ScheduleType.daily,
        createdDate: '2026-12-01',
        reminderTime: '12:00',
        archived: true,
      );

      final plan = ReminderPlanner.plan(
        habits: const <ReminderHabitInput>[monWedFri, archived],
        existingLogs: const <ReminderLogRef>[],
        today: '2026-12-21',
        nowHour: 8,
        nowMinute: 0,
      );

      expect(plan.toSchedule.map((PlannedNotification p) => p.date), <String>[
        '2026-12-21',
        '2026-12-23',
        '2026-12-25',
      ]);
      expect(
        plan.toCancelIds,
        contains(ReminderPlanner.notificationIdFor('old', '2026-12-21')),
      );
    });

    test('safely ignores malformed reminderTime strings', () {
      expect(ReminderPlanner.parseTime('25:00'), isNull);
      expect(ReminderPlanner.parseTime('8:5'), isNull);
      expect(ReminderPlanner.parseTime('invalid'), isNull);
      expect(ReminderPlanner.parseTime('08:05'), (hour: 8, minute: 5));
    });
  });
}
