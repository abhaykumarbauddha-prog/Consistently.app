import 'dart:convert';

import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/checkin/data/checkin_repository.dart';
import 'package:consistently/features/checkin/domain/checkin_models.dart';
import 'package:consistently/features/exam/data/exam_mode_repository.dart';
import 'package:consistently/features/focus/data/focus_repository.dart';
import 'package:consistently/features/focus/domain/focus_enums.dart';
import 'package:consistently/features/goals/data/goal_repository.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/data/log_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/milestones/data/milestone_repository.dart';
import 'package:consistently/features/mood/data/mood_repository.dart';
import 'package:consistently/features/settings/data/backup_service.dart';
import 'package:consistently/features/settings/data/settings_repository.dart';
import 'package:consistently/features/today/data/hard_day_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftLogRepository logRepo;
  late DriftSettingsRepository settingsRepo;
  late BackupService backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    logRepo = DriftLogRepository(db);
    settingsRepo = DriftSettingsRepository(db);
    backup = BackupService(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('round-trip export -> wipe -> import restores identical data', () async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Code practice',
        icon: 'code',
        color: '#34D399',
        category: 'coding',
        type: HabitType.timed,
        targetValue: 60,
        tinyTarget: 15,
        scheduleType: ScheduleType.weekdays,
        scheduleDays: <int>[1, 2, 3, 4, 5],
        whyNote: 'Build daily skill',
        cueText: 'After dinner, at my desk',
      ),
      now: DateTime.utc(2026, 12, 1),
    );
    await logRepo.setLog(
      habitId: habit.id,
      date: '2026-12-20',
      status: HabitLogStatus.done,
      value: 75,
      tiny: true,
      note: 'Finished Phase 7, "cleanly"',
      now: DateTime.utc(2026, 12, 20),
    );
    await settingsRepo.setValue(SettingKeys.weekStartDay, '7');
    final focusRepo = DriftFocusRepository(db, logRepository: logRepo);
    final session = await focusRepo.startSession(
      habitId: habit.id,
      plannedSeconds: 1500,
      localDate: '2026-12-19',
      nowUtc: DateTime.utc(2026, 12, 19, 10, 0),
    );
    await focusRepo.finalizeSession(
      sessionId: session.id,
      status: FocusSessionStatus.completed,
      actualSeconds: 1500,
      nowUtc: DateTime.utc(2026, 12, 19, 10, 25),
    );
    final goalRepo = DriftGoalRepository(db);
    final goal = await goalRepo.create(
      title: 'Finish Semester',
      notes: 'Steady daily effort',
      targetDate: '2027-01-31',
      habitIds: <String>[habit.id],
      now: DateTime.utc(2026, 12, 20),
    );
    final hardDayRepo = DriftHardDayRepository(db);
    await hardDayRepo.enable('2026-12-20', now: DateTime.utc(2026, 12, 20));
    final milestoneRepo = DriftHabitMilestoneRepository(db);
    await milestoneRepo.setRewardText(
      habitId: habit.id,
      threshold: 7,
      rewardText: 'Coffee treat',
      now: DateTime.utc(2026, 12, 20),
    );
    await milestoneRepo.evaluateAndRecord(
      habitId: habit.id,
      previousStreak: 6,
      newStreak: 7,
      editedDate: '2026-12-20',
      today: '2026-12-20',
      now: DateTime.utc(2026, 12, 20),
    );
    final checkinRepo = DriftCheckinRepository(db);
    await checkinRepo.addPriority(
      date: '2026-12-20',
      title: 'Finish lab report',
      now: DateTime.utc(2026, 12, 20),
    );
    await checkinRepo.upsertCheckin(
      date: '2026-12-20',
      blocker: CheckinBlocker.tired,
      note: 'Late lecture',
      now: DateTime.utc(2026, 12, 20),
    );
    final examRepo = DriftExamModeRepository(db);
    await examRepo.activate(
      name: 'Finals',
      startDate: '2026-12-21',
      examDate: '2026-12-28',
      keepActiveHabitIds: const <String>{},
      now: DateTime.utc(2026, 12, 20),
    );
    final moodRepo = DriftMoodRepository(db);
    await moodRepo.upsert(
      date: '2026-12-20',
      mood: 4,
      energy: 5,
      now: DateTime.utc(2026, 12, 20),
    );

    final json = await backup.exportJson(now: DateTime.utc(2026, 12, 20));
    final csv = await backup.exportCsv();
    expect(csv, contains('Code practice'));
    expect(csv, contains('"Finished Phase 7, ""cleanly"""'));

    await backup.deleteAllData();
    expect(await db.select(db.habits).get(), isEmpty);
    expect(await db.select(db.habitLogs).get(), isEmpty);
    expect(await db.select(db.settings).get(), isEmpty);
    expect(await db.select(db.focusSessions).get(), isEmpty);
    expect(await db.select(db.goals).get(), isEmpty);
    expect(await db.select(db.goalHabits).get(), isEmpty);
    expect(await db.select(db.hardDays).get(), isEmpty);
    expect(await db.select(db.habitMilestones).get(), isEmpty);
    expect(await db.select(db.dailyPriorities).get(), isEmpty);
    expect(await db.select(db.eveningCheckins).get(), isEmpty);
    expect(await db.select(db.examModes).get(), isEmpty);
    expect(await db.select(db.habitPauses).get(), isEmpty);
    expect(await db.select(db.moodLogs).get(), isEmpty);

    final summary = await backup.importJson(json, mode: ImportMode.replace);
    expect(summary.habitsImported, 1);
    expect(summary.logsImported, 2);
    expect(summary.settingsImported, 1);
    expect(summary.focusSessionsImported, 1);
    expect(summary.goalsImported, 1);
    expect(summary.goalHabitsImported, 1);
    expect(summary.hardDaysImported, 1);
    expect(summary.milestonesImported, 1);
    expect(summary.dailyPrioritiesImported, 1);
    expect(summary.eveningCheckinsImported, 1);
    expect(summary.examModesImported, 1);
    expect(summary.habitPausesImported, 1);
    expect(summary.moodLogsImported, 1);
    final restoredMood = await moodRepo.getForDate('2026-12-20');
    expect(restoredMood?.mood, 4);
    expect(restoredMood?.energy, 5);
    expect(await hardDayRepo.isHardDay('2026-12-20'), isTrue);
    final restoredMs = await milestoneRepo.getForHabit(habit.id);
    expect(restoredMs.single.rewardText, 'Coffee treat');
    expect(restoredMs.single.reachedOn, '2026-12-20');
    final restoredCheckin = await checkinRepo.getCheckinForDate('2026-12-20');
    expect(restoredCheckin?.blocker, CheckinBlocker.tired);
    expect(restoredCheckin?.note, 'Late lecture');

    final restoredGoal = await goalRepo.getById(goal.id);
    expect(restoredGoal?.title, 'Finish Semester');
    expect(await goalRepo.getLinkedHabitIds(goal.id), <String>[habit.id]);

    final restoredSessions = await db.select(db.focusSessions).get();
    expect(restoredSessions.single.id, session.id);
    expect(restoredSessions.single.plannedSeconds, 1500);
    expect(restoredSessions.single.status, FocusSessionStatus.completed);

    final restoredHabit = await habitRepo.getById(habit.id);
    expect(restoredHabit?.name, 'Code practice');
    expect(restoredHabit?.scheduleDays, <int>[1, 2, 3, 4, 5]);
    expect(restoredHabit?.whyNote, 'Build daily skill');
    expect(restoredHabit?.cueText, 'After dinner, at my desk');

    final restoredLogs = await logRepo.getLogsInRange(
      startDate: '2026-12-20',
      endDate: '2026-12-20',
    );
    expect(restoredLogs.single.value, 75);
    expect(restoredLogs.single.tiny, isTrue);
    expect(restoredHabit?.tinyTarget, 15);
    expect(restoredLogs.single.note, 'Finished Phase 7, "cleanly"');
    expect(await settingsRepo.getValue(SettingKeys.weekStartDay), '7');
  });

  test(
    'rejects invalid JSON, wrong schemaVersion, and missing arrays',
    () async {
      await expectLater(
        backup.importJson('not json', mode: ImportMode.merge),
        throwsA(isA<BackupValidationException>()),
      );
      await expectLater(
        backup.importJson(
          jsonEncode(<String, Object?>{
            'schemaVersion': 99,
            'habits': <Object?>[],
            'habitLogs': <Object?>[],
            'settings': <Object?>[],
          }),
          mode: ImportMode.merge,
        ),
        throwsA(isA<BackupValidationException>()),
      );
      await expectLater(
        backup.importJson(
          jsonEncode(<String, Object?>{'schemaVersion': 1}),
          mode: ImportMode.merge,
        ),
        throwsA(isA<BackupValidationException>()),
      );
    },
  );

  test('rolls back entire transaction when a later row is malformed', () async {
    final existing = await habitRepo.create(
      const NewHabitInput(
        name: 'Existing',
        icon: 'check',
        color: '#34D399',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime.utc(2026, 12, 1),
    );

    final badBackup = jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'habits': <Object?>[
        <String, Object?>{
          'id': 'valid-new-id',
          'name': 'Should Roll Back',
          'icon': 'code',
          'color': '#34D399',
          'type': 'yes_no',
          'scheduleType': 'daily',
          'scheduleDays': <int>[],
          'createdAt': '2026-12-20T00:00:00.000Z',
          'updatedAt': '2026-12-20T00:00:00.000Z',
        },
        <String, Object?>{
          'id': 'bad-id',
          // Missing required 'name' -> throws mid-transaction
          'icon': 'code',
          'color': '#34D399',
          'type': 'yes_no',
          'scheduleType': 'daily',
        },
      ],
      'habitLogs': <Object?>[],
      'settings': <Object?>[],
    });

    await expectLater(
      backup.importJson(badBackup, mode: ImportMode.replace),
      throwsA(isA<BackupValidationException>()),
    );

    // Existing row is untouched and 'valid-new-id' was rolled back.
    final habitsAfter = await db.select(db.habits).get();
    expect(habitsAfter.map((Habit h) => h.id).toList(), <String>[existing.id]);
  });

  test('imports legacy v1 backup without focusSessions array', () async {
    final v1Json = jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'habits': <Object?>[
        <String, Object?>{
          'id': 'legacy-h1',
          'name': 'Legacy habit',
          'icon': 'read',
          'color': '#38BDF8',
          'type': 'yes_no',
          'scheduleType': 'daily',
          'scheduleDays': <int>[],
          'createdAt': '2026-12-01T00:00:00.000Z',
          'updatedAt': '2026-12-01T00:00:00.000Z',
        },
      ],
      'habitLogs': <Object?>[],
      'settings': <Object?>[],
    });

    final summary = await backup.importJson(v1Json, mode: ImportMode.replace);
    expect(summary.habitsImported, 1);
    expect(summary.focusSessionsImported, 0);
    expect((await habitRepo.getById('legacy-h1'))?.name, 'Legacy habit');
  });
}
