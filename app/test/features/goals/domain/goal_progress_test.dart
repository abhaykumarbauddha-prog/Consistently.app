import 'package:consistently/features/goals/domain/goal_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daysLeft handles past, today, future, month, and year boundaries', () {
    expect(
      GoalProgressCalculator.compute(
        createdDate: '2026-12-01',
        targetDate: '2026-12-22',
        today: '2026-12-22',
        linkedHabits: const <LinkedHabitSummary>[],
      ).daysLeft,
      0,
    );

    final overdue = GoalProgressCalculator.compute(
      createdDate: '2026-12-01',
      targetDate: '2026-12-19',
      today: '2026-12-22',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(overdue.daysLeft, -3);
    expect(overdue.isOverdue, isTrue);
    expect(overdue.overdueDays, 3);

    // Month & year boundary: 2026-12-30 -> 2027-01-02 = 3 days
    final acrossYear = GoalProgressCalculator.compute(
      createdDate: '2026-12-20',
      targetDate: '2027-01-02',
      today: '2026-12-30',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(acrossYear.daysLeft, 3);
    expect(acrossYear.isOverdue, isFalse);

    // Leap year month boundary: 2024-02-28 -> 2024-03-01 = 2 days
    final leap = GoalProgressCalculator.compute(
      createdDate: '2024-02-01',
      targetDate: '2024-03-01',
      today: '2024-02-28',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(leap.daysLeft, 2);
  });

  test('elapsedFraction handles same-day creation and clamps to 0..1', () {
    final sameDay = GoalProgressCalculator.compute(
      createdDate: '2026-12-22',
      targetDate: '2026-12-22',
      today: '2026-12-22',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(sameDay.elapsedFraction, 1.0);

    final beforeStart = GoalProgressCalculator.compute(
      createdDate: '2026-12-22',
      targetDate: '2027-01-01',
      today: '2026-12-20',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(beforeStart.elapsedFraction, 0.0);

    final afterDeadline = GoalProgressCalculator.compute(
      createdDate: '2026-12-01',
      targetDate: '2026-12-11',
      today: '2026-12-22',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(afterDeadline.elapsedFraction, 1.0);

    final midpoint = GoalProgressCalculator.compute(
      createdDate: '2026-12-01',
      targetDate: '2026-12-11',
      today: '2026-12-06',
      linkedHabits: const <LinkedHabitSummary>[],
    );
    expect(midpoint.elapsedFraction, closeTo(0.5, 0.0001));
  });

  test(
    'linkedConsistency averages active habits only and excludes archived/deleted',
    () {
      final empty = GoalProgressCalculator.compute(
        createdDate: '2026-12-01',
        targetDate: '2026-12-31',
        today: '2026-12-22',
        linkedHabits: const <LinkedHabitSummary>[],
      );
      expect(empty.linkedConsistency, isNull);

      final mixed = GoalProgressCalculator.compute(
        createdDate: '2026-12-01',
        targetDate: '2026-12-31',
        today: '2026-12-22',
        linkedHabits: const <LinkedHabitSummary>[
          LinkedHabitSummary(
            id: 'h1',
            name: 'Code',
            archived: false,
            deleted: false,
            currentStreak: 5,
            completionRate30: 0.8,
          ),
          LinkedHabitSummary(
            id: 'h2',
            name: 'Read',
            archived: false,
            deleted: false,
            currentStreak: 2,
            completionRate30: 0.4,
          ),
          LinkedHabitSummary(
            id: 'h3',
            name: 'Archived habit',
            archived: true,
            deleted: false,
            currentStreak: 0,
            completionRate30: 1.0,
          ),
          LinkedHabitSummary(
            id: 'h4',
            name: 'Deleted habit',
            archived: false,
            deleted: true,
            currentStreak: 0,
            completionRate30: 0.0,
          ),
        ],
      );

      // (0.8 + 0.4) / 2 = 0.6; archived & deleted kept in allLinkedHabits
      expect(mixed.linkedConsistency, closeTo(0.6, 0.0001));
      expect(mixed.activeLinkedHabits.length, 2);
      expect(mixed.allLinkedHabits.length, 4);
    },
  );

  test(
    'GoalValidator rejects empty/too-long titles and past dates on create',
    () {
      expect(GoalValidator.validateTitle(''), isNotNull);
      expect(GoalValidator.validateTitle('a' * 61), isNotNull);
      expect(GoalValidator.validateTitle('Ship beta'), isNull);

      expect(
        GoalValidator.validateTargetDate(
          targetDate: '2026-12-21',
          today: '2026-12-22',
          isCreating: true,
        ),
        isNotNull,
      );
      expect(
        GoalValidator.validateTargetDate(
          targetDate: '2026-12-21',
          today: '2026-12-22',
          isCreating: false,
        ),
        isNull,
      );
      expect(
        GoalValidator.validateTargetDate(
          targetDate: '2026-12-22',
          today: '2026-12-22',
          isCreating: true,
        ),
        isNull,
      );
    },
  );
}
