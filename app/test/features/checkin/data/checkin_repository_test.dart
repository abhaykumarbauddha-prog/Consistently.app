import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/checkin/data/checkin_repository.dart';
import 'package:consistently/features/checkin/domain/checkin_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftCheckinRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftCheckinRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'enforces max 3 non-deleted priorities per date, reorder, soft delete',
    () async {
      final p1 = await repo.addPriority(date: '2026-12-22', title: 'Task 1');
      final p2 = await repo.addPriority(date: '2026-12-22', title: 'Task 2');
      final p3 = await repo.addPriority(date: '2026-12-22', title: 'Task 3');

      await expectLater(
        repo.addPriority(date: '2026-12-22', title: 'Task 4'),
        throwsStateError,
      );

      // Reorder -> p3, p1, p2
      await repo.reorderPriorities('2026-12-22', <String>[p3.id, p1.id, p2.id]);
      final reordered = await repo.getPrioritiesInRange(
        startDate: '2026-12-22',
        endDate: '2026-12-22',
      );
      expect(reordered.map((DailyPriority p) => p.id).toList(), <String>[
        p3.id,
        p1.id,
        p2.id,
      ]);

      // Soft delete frees up a slot
      await repo.softDeletePriority(p2.id);
      final p4 = await repo.addPriority(date: '2026-12-22', title: 'Task 4');
      expect(p4.title, 'Task 4');

      // Separate day does not carry over automatically
      final nextDay = await repo.getPrioritiesInRange(
        startDate: '2026-12-23',
        endDate: '2026-12-23',
      );
      expect(nextDay, isEmpty);
    },
  );

  test('upserts evening check-in uniquely per active date', () async {
    final first = await repo.upsertCheckin(
      date: '2026-12-22',
      blocker: CheckinBlocker.tired,
      note: 'Long lab day',
    );
    final updated = await repo.upsertCheckin(
      date: '2026-12-22',
      blocker: CheckinBlocker.tooMuchWork,
      note: 'Updated note',
    );
    expect(updated.id, first.id);
    expect(updated.blocker, CheckinBlocker.tooMuchWork);
    expect(updated.note, 'Updated note');
  });
}
