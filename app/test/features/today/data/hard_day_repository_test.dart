import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/today/data/hard_day_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHardDayRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftHardDayRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('enforces max 4 hard days per month and resets across months', () async {
    expect(await repo.enable('2026-12-01'), isTrue);
    expect(await repo.enable('2026-12-05'), isTrue);
    expect(await repo.enable('2026-12-10'), isTrue);
    expect(await repo.enable('2026-12-15'), isTrue);
    expect(await repo.countForMonth('2026-12'), 4);

    // 5th in same month blocked
    expect(await repo.enable('2026-12-20'), isFalse);
    expect(await repo.isHardDay('2026-12-20'), isFalse);

    // Next month allowed
    expect(await repo.enable('2027-01-01'), isTrue);
    expect(await repo.countForMonth('2027-01'), 1);

    // Disable frees up a slot
    await repo.disable('2026-12-15');
    expect(await repo.countForMonth('2026-12'), 3);
    expect(await repo.enable('2026-12-20'), isTrue);
  });
}
