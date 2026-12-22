import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/focus/data/focus_repository.dart';
import 'package:consistently/features/focus/domain/focus_enums.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/data/log_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftLogRepository logRepo;
  late DriftFocusRepository focusRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    logRepo = DriftLogRepository(db);
    focusRepo = DriftFocusRepository(db, logRepository: logRepo);
  });

  tearDown(() async {
    await db.close();
  });

  test('enforces single running session and timed-habit-only link', () async {
    final yesNoHabit = await habitRepo.create(
      const NewHabitInput(
        name: 'Read',
        icon: 'read',
        color: '#38BDF8',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
    );

    await expectLater(
      focusRepo.startSession(
        habitId: yesNoHabit.id,
        plannedSeconds: 1500,
        localDate: '2026-12-22',
      ),
      throwsArgumentError,
    );

    final first = await focusRepo.startSession(
      plannedSeconds: 1500,
      localDate: '2026-12-22',
      nowUtc: DateTime.utc(2026, 12, 22, 10, 0),
    );
    expect(first.status, FocusSessionStatus.running);

    await expectLater(
      focusRepo.startSession(plannedSeconds: 1500, localDate: '2026-12-22'),
      throwsStateError,
    );
  });

  test('sessions under 60 seconds save but credit nothing', () async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Coding',
        icon: 'code',
        color: '#34D399',
        type: HabitType.timed,
        targetValue: 60,
        scheduleType: ScheduleType.daily,
      ),
    );

    final session = await focusRepo.startSession(
      habitId: habit.id,
      plannedSeconds: 1500,
      localDate: '2026-12-22',
      nowUtc: DateTime.utc(2026, 12, 22, 10, 0),
    );
    await focusRepo.finalizeSession(
      sessionId: session.id,
      status: FocusSessionStatus.stoppedEarly,
      actualSeconds: 45,
      nowUtc: DateTime.utc(2026, 12, 22, 10, 0, 45),
    );

    final logs = await logRepo.getLogsInRange(
      startDate: '2026-12-22',
      endDate: '2026-12-22',
    );
    expect(logs, isEmpty);
  });

  test(
    'credits minutes onto existing log, marks done when reaching target, and respects start localDate',
    () async {
      final habit = await habitRepo.create(
        const NewHabitInput(
          name: 'Coding',
          icon: 'code',
          color: '#34D399',
          type: HabitType.timed,
          targetValue: 50,
          scheduleType: ScheduleType.daily,
        ),
      );
      await logRepo.setLog(
        habitId: habit.id,
        date: '2026-12-22',
        status: HabitLogStatus.skipped,
        value: 20,
      );

      final session = await focusRepo.startSession(
        habitId: habit.id,
        plannedSeconds: 1800,
        localDate: '2026-12-22',
        nowUtc: DateTime.utc(2026, 12, 22, 23, 45),
      );
      final withDistraction = await focusRepo.incrementDistraction(session.id);
      expect(withDistraction.distractionCount, 1);

      await focusRepo.finalizeSession(
        sessionId: session.id,
        status: FocusSessionStatus.completed,
        actualSeconds: 1800,
        nowUtc: DateTime.utc(2026, 12, 23, 0, 15),
      );

      // Credited to start day 2026-12-22, NOT 2026-12-23
      final dec22 = await logRepo.getLogsInRange(
        startDate: '2026-12-22',
        endDate: '2026-12-22',
      );
      final dec23 = await logRepo.getLogsInRange(
        startDate: '2026-12-23',
        endDate: '2026-12-23',
      );
      expect(dec22.single.value, 50);
      expect(dec22.single.status, HabitLogStatus.done);
      expect(dec23, isEmpty);
    },
  );

  test('free focus session credits nothing', () async {
    final session = await focusRepo.startSession(
      plannedSeconds: 1500,
      localDate: '2026-12-22',
      nowUtc: DateTime.utc(2026, 12, 22, 9, 0),
    );
    final finished = await focusRepo.finalizeSession(
      sessionId: session.id,
      status: FocusSessionStatus.completed,
      actualSeconds: 1500,
      nowUtc: DateTime.utc(2026, 12, 22, 9, 25),
    );
    expect(finished.status, FocusSessionStatus.completed);
    final logs = await logRepo.getLogsInRange(
      startDate: '2026-12-22',
      endDate: '2026-12-22',
    );
    expect(logs, isEmpty);
  });

  test(
    'finalizeOverdueRunningSession auto-completes past-due session',
    () async {
      final started = await focusRepo.startSession(
        plannedSeconds: 1500,
        localDate: '2026-12-22',
        nowUtc: DateTime.utc(2026, 12, 22, 8, 0),
      );
      final finalized = await focusRepo.finalizeOverdueRunningSession(
        nowUtc: DateTime.utc(2026, 12, 22, 9, 0),
      );
      expect(finalized?.id, started.id);
      expect(finalized?.status, FocusSessionStatus.completed);
      expect(finalized?.actualSeconds, 1500);
      expect(await focusRepo.getRunningSession(), isNull);
    },
  );
}
