import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/converters.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/data/log_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftLogRepository logRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    logRepo = DriftLogRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('HabitRepository', () {
    test('creates, reads, updates, archives, and soft-deletes a habit', () async {
      final t0 = DateTime.utc(2026, 12, 20, 8);
      final created = await habitRepo.create(
        const NewHabitInput(
          name: 'Code practice',
          icon: 'code',
          color: '#34D399',
          category: 'coding',
          type: HabitType.timed,
          targetValue: 60,
          scheduleType: ScheduleType.weekdays,
          scheduleDays: <int>[1, 2, 3, 4, 5],
          reminderTime: '20:00',
          whyNote: 'Build full-stack skills',
        ),
        now: t0,
      );

      expect(created.id, isNotEmpty);
      expect(created.name, 'Code practice');
      expect(created.type, HabitType.timed);
      expect(created.scheduleType, ScheduleType.weekdays);
      expect(created.scheduleDays, <int>[1, 2, 3, 4, 5]);
      expect(created.archived, isFalse);
      expect(created.deletedAt, isNull);

      // Update
      final t1 = DateTime.utc(2026, 12, 20, 9);
      await habitRepo.update(
        created.copyWith(
          name: 'DSA + Coding',
          targetValue: const Value<int?>(90),
        ),
        now: t1,
      );
      final updated = await habitRepo.getById(created.id);
      expect(updated?.name, 'DSA + Coding');
      expect(updated?.targetValue, 90);
      expect(updated?.updatedAt.toUtc(), t1);

      // Archive hides from default watchAll, keeps accessible via includeArchived
      await habitRepo.archive(created.id, archived: true);
      expect(await habitRepo.watchAll().first, isEmpty);
      final withArchived = await habitRepo
          .watchAll(includeArchived: true)
          .first;
      expect(withArchived.single.id, created.id);
      expect(withArchived.single.archived, isTrue);

      // Soft delete hides from both watchAll and getById
      await habitRepo.softDelete(created.id);
      expect(await habitRepo.getById(created.id), isNull);
      expect(await habitRepo.watchAll(includeArchived: true).first, isEmpty);
    });

    test('reorders habits atomically in requested order', () async {
      final a = await habitRepo.create(
        const NewHabitInput(
          name: 'A',
          icon: 'a',
          color: '#34D399',
          type: HabitType.yesNo,
          scheduleType: ScheduleType.daily,
          sortOrder: 0,
        ),
      );
      final b = await habitRepo.create(
        const NewHabitInput(
          name: 'B',
          icon: 'b',
          color: '#38BDF8',
          type: HabitType.yesNo,
          scheduleType: ScheduleType.daily,
          sortOrder: 1,
        ),
      );
      final c = await habitRepo.create(
        const NewHabitInput(
          name: 'C',
          icon: 'c',
          color: '#818CF8',
          type: HabitType.yesNo,
          scheduleType: ScheduleType.daily,
          sortOrder: 2,
        ),
      );

      await habitRepo.reorder(<String>[c.id, a.id, b.id]);
      final ordered = await habitRepo.watchAll().first;
      expect(ordered.map((Habit h) => h.id).toList(), <String>[
        c.id,
        a.id,
        b.id,
      ]);
      expect(ordered.map((Habit h) => h.sortOrder).toList(), <int>[0, 1, 2]);
    });
  });

  group('LogRepository', () {
    late Habit habit;
    late Habit secondHabit;

    setUp(() async {
      habit = await habitRepo.create(
        const NewHabitInput(
          name: 'Gym',
          icon: 'fitness_center',
          color: '#FB923C',
          type: HabitType.yesNo,
          scheduleType: ScheduleType.daily,
        ),
      );
      secondHabit = await habitRepo.create(
        const NewHabitInput(
          name: 'Read',
          icon: 'menu_book',
          color: '#38BDF8',
          type: HabitType.timed,
          targetValue: 20,
          scheduleType: ScheduleType.daily,
        ),
      );
    });

    test(
      'setLog inserts, updates/toggles, removes, and revives cleanly',
      () async {
        final first = await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-20',
          status: HabitLogStatus.done,
        );
        expect(first.status, HabitLogStatus.done);
        expect(
          await logRepo.watchLogsForDate('2026-12-20').first,
          hasLength(1),
        );

        // Toggle/update same day keeps the same row id
        final toggled = await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-20',
          status: HabitLogStatus.skipped,
          note: 'Rest day',
        );
        expect(toggled.id, first.id);
        expect(toggled.status, HabitLogStatus.skipped);
        expect(toggled.note, 'Rest day');

        // Remove soft-deletes the row
        await logRepo.removeLog(habitId: habit.id, date: '2026-12-20');
        expect(await logRepo.watchLogsForDate('2026-12-20').first, isEmpty);

        // Re-logging revives the soft-deleted row without violating unique key
        final revived = await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-20',
          status: HabitLogStatus.frozen,
        );
        expect(revived.id, first.id);
        expect(revived.status, HabitLogStatus.frozen);
        expect(revived.deletedAt, isNull);
      },
    );

    test(
      'enforces unique (habit_id, date) constraint at SQLite level',
      () async {
        final now = DateTime.utc(2026, 12, 20);
        await db
            .into(db.habitLogs)
            .insert(
              HabitLogsCompanion.insert(
                id: 'log-1',
                habitId: habit.id,
                date: '2026-12-20',
                status: HabitLogStatus.done,
                createdAt: now,
                updatedAt: now,
              ),
            );

        expect(
          () => db
              .into(db.habitLogs)
              .insert(
                HabitLogsCompanion.insert(
                  id: 'log-2',
                  habitId: habit.id,
                  date: '2026-12-20',
                  status: HabitLogStatus.skipped,
                  createdAt: now,
                  updatedAt: now,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'getLogsInRange filters inclusively by date and optional habitId',
      () async {
        await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-01',
          status: HabitLogStatus.done,
        );
        await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-10',
          status: HabitLogStatus.done,
        );
        await logRepo.setLog(
          habitId: habit.id,
          date: '2026-12-20',
          status: HabitLogStatus.done,
        );
        await logRepo.setLog(
          habitId: secondHabit.id,
          date: '2026-12-10',
          status: HabitLogStatus.done,
          value: 25,
        );

        final allInRange = await logRepo.getLogsInRange(
          startDate: '2026-12-05',
          endDate: '2026-12-20',
        );
        expect(allInRange, hasLength(3));

        final habitOnly = await logRepo.getLogsInRange(
          startDate: '2026-12-01',
          endDate: '2026-12-15',
          habitId: habit.id,
        );
        expect(habitOnly.map((HabitLog l) => l.date).toList(), <String>[
          '2026-12-01',
          '2026-12-10',
        ]);
      },
    );
  });

  group('Converters', () {
    const converter = WeekdayListConverter();

    test('round-trips valid weekdays and rejects out-of-range values', () {
      final encoded = converter.toSql(<int>[1, 3, 5]);
      expect(encoded, '[1,3,5]');
      expect(converter.fromSql(encoded), <int>[1, 3, 5]);
      expect(() => converter.toSql(<int>[0]), throwsArgumentError);
      expect(() => converter.fromSql('[8]'), throwsFormatException);
    });
  });
}
