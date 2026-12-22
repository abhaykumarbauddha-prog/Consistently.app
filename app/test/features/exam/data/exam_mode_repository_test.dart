import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/exam/data/exam_mode_repository.dart';
import 'package:consistently/features/exam/domain/exam_mode_models.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftExamModeRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    repo = DriftExamModeRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('enforces single active mode and pauses non-kept habits', () async {
    final study = await habitRepo.create(
      const NewHabitInput(
        name: 'Revise syllabus',
        icon: 'study',
        color: '#38BDF8',
        category: 'study',
        type: HabitType.timed,
        targetValue: 60,
        scheduleType: ScheduleType.daily,
      ),
    );
    final gym = await habitRepo.create(
      const NewHabitInput(
        name: 'Gym',
        icon: 'gym',
        color: '#FB923C',
        category: 'fitness',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
    );

    final mode = await repo.activate(
      name: 'Finals',
      startDate: '2026-12-20',
      examDate: '2026-12-30',
      keepActiveHabitIds: <String>{study.id},
    );
    expect(mode.status, ExamModeStatus.active);

    await expectLater(
      repo.activate(
        name: 'Duplicate',
        startDate: '2026-12-20',
        examDate: '2026-12-25',
        keepActiveHabitIds: const <String>{},
      ),
      throwsStateError,
    );

    final pauses = await repo.getAllPauses();
    expect(pauses.single.habitId, gym.id);
    final expanded = DriftExamModeRepository.expandPausedDates(pauses);
    expect(expanded[gym.id]?.contains('2026-12-20'), isTrue);
    expect(expanded[gym.id]?.contains('2026-12-30'), isTrue);
    expect(expanded[study.id], isNull);

    // End early on a later day -> clamps end_date to yesterday (2026-12-24).
    await repo.endEarly(examModeId: mode.id, today: '2026-12-25');
    expect(await repo.getActiveExamMode(), isNull);
    final clamped = await repo.getAllPauses();
    expect(clamped.single.endDate, '2026-12-24');
  });

  test('endEarly on start day soft-deletes pauses', () async {
    await habitRepo.create(
      const NewHabitInput(
        name: 'Gym',
        icon: 'gym',
        color: '#FB923C',
        category: 'fitness',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
    );
    final mode = await repo.activate(
      name: 'Quiz',
      startDate: '2026-12-22',
      examDate: '2026-12-24',
      keepActiveHabitIds: const <String>{},
    );
    expect(await repo.getAllPauses(), hasLength(1));
    await repo.endEarly(examModeId: mode.id, today: '2026-12-22');
    expect(await repo.getAllPauses(), isEmpty);
  });
}
