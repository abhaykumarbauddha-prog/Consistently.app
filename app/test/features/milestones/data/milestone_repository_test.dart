import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/milestones/data/milestone_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftHabitMilestoneRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    repo = DriftHabitMilestoneRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'celebrates once per threshold ever and marks backfill silently',
    () async {
      final habit = await habitRepo.create(
        const NewHabitInput(
          name: 'Code',
          icon: 'code',
          color: '#34D399',
          type: HabitType.yesNo,
          scheduleType: ScheduleType.daily,
        ),
      );

      // Set reward before reaching milestone.
      final withReward = await repo.setRewardText(
        habitId: habit.id,
        threshold: 7,
        rewardText: 'Order pizza',
      );
      expect(withReward.rewardText, 'Order pizza');
      expect(withReward.reachedOn, isNull);

      // First reach on today -> celebrates and preserves rewardText.
      final first = await repo.evaluateAndRecord(
        habitId: habit.id,
        previousStreak: 6,
        newStreak: 7,
        editedDate: '2026-12-22',
        today: '2026-12-22',
      );
      expect(first.shouldCelebrate, isTrue);
      expect(first.newlyReached.single.threshold, 7);
      expect(first.newlyReached.single.rewardText, 'Order pizza');
      expect(first.newlyReached.single.reachedOn, '2026-12-22');

      // Streak reset and reach 7 again -> never celebrated again.
      final repeat = await repo.evaluateAndRecord(
        habitId: habit.id,
        previousStreak: 6,
        newStreak: 7,
        editedDate: '2027-01-10',
        today: '2027-01-10',
      );
      expect(repeat.shouldCelebrate, isFalse);
      expect(repeat.newlyReached, isEmpty);

      // Backfill older date reaching 21 -> recorded silently (no celebration).
      final backfill = await repo.evaluateAndRecord(
        habitId: habit.id,
        previousStreak: 7,
        newStreak: 21,
        editedDate: '2026-12-10',
        today: '2026-12-22',
      );
      expect(backfill.shouldCelebrate, isFalse);
      expect(backfill.newlyReached.single.threshold, 21);
      expect(backfill.newlyReached.single.reachedOn, '2026-12-10');
    },
  );
}
