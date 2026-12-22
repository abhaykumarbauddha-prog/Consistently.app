import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/checkin_models.dart';

/// Data-access contract for Daily Top 3 priorities and evening check-ins.
abstract interface class CheckinRepository {
  Stream<List<DailyPriority>> watchPrioritiesForDate(String date);

  Future<List<DailyPriority>> getPrioritiesInRange({
    required String startDate,
    required String endDate,
  });

  Future<DailyPriority> addPriority({
    required String date,
    required String title,
    DateTime? now,
  });

  Future<void> togglePriorityDone(String id, bool done, {DateTime? now});

  Future<void> reorderPriorities(
    String date,
    List<String> orderedIds, {
    DateTime? now,
  });

  Future<void> softDeletePriority(String id, {DateTime? now});

  Stream<EveningCheckin?> watchCheckinForDate(String date);

  Future<EveningCheckin?> getCheckinForDate(String date);

  Future<List<EveningCheckin>> getCheckinsInRange({
    required String startDate,
    required String endDate,
  });

  Future<EveningCheckin> upsertCheckin({
    required String date,
    CheckinBlocker? blocker,
    String? note,
    DateTime? now,
  });
}

class DriftCheckinRepository implements CheckinRepository {
  DriftCheckinRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<DailyPriority>> watchPrioritiesForDate(String date) {
    final query = _db.select(_db.dailyPriorities)
      ..where(
        ($DailyPrioritiesTable t) => t.date.equals(date) & t.deletedAt.isNull(),
      )
      ..orderBy(<OrderClauseGenerator<$DailyPrioritiesTable>>[
        ($DailyPrioritiesTable t) => OrderingTerm.asc(t.sortOrder),
        ($DailyPrioritiesTable t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch();
  }

  @override
  Future<List<DailyPriority>> getPrioritiesInRange({
    required String startDate,
    required String endDate,
  }) {
    final query = _db.select(_db.dailyPriorities)
      ..where(
        ($DailyPrioritiesTable t) =>
            t.deletedAt.isNull() &
            t.date.isBiggerOrEqualValue(startDate) &
            t.date.isSmallerOrEqualValue(endDate),
      )
      ..orderBy(<OrderClauseGenerator<$DailyPrioritiesTable>>[
        ($DailyPrioritiesTable t) => OrderingTerm.asc(t.date),
        ($DailyPrioritiesTable t) => OrderingTerm.asc(t.sortOrder),
      ]);
    return query.get();
  }

  @override
  Future<DailyPriority> addPriority({
    required String date,
    required String title,
    DateTime? now,
  }) {
    final validation = CheckinValidator.validateTitle(title);
    if (validation != null) {
      throw ArgumentError(validation);
    }

    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.dailyPriorities)..where(
                ($DailyPrioritiesTable t) =>
                    t.date.equals(date) & t.deletedAt.isNull(),
              ))
              .get();
      if (existing.length >= CheckinInsightsCalculator.maxPrioritiesPerDay) {
        throw StateError('Maximum of 3 priorities per day.');
      }

      final ts = (now ?? DateTime.now()).toUtc();
      final id = _uuid.v4();
      await _db
          .into(_db.dailyPriorities)
          .insert(
            DailyPrioritiesCompanion.insert(
              id: id,
              date: date,
              title: title.trim(),
              sortOrder: Value<int>(existing.length),
              createdAt: ts,
              updatedAt: ts,
            ),
          );
      return (_db.select(
        _db.dailyPriorities,
      )..where(($DailyPrioritiesTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<void> togglePriorityDone(String id, bool done, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.dailyPriorities,
    )..where(($DailyPrioritiesTable t) => t.id.equals(id))).write(
      DailyPrioritiesCompanion(
        done: Value<bool>(done),
        updatedAt: Value<DateTime>(ts),
      ),
    );
  }

  @override
  Future<void> reorderPriorities(
    String date,
    List<String> orderedIds, {
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.dailyPriorities)..where(
              ($DailyPrioritiesTable t) =>
                  t.id.equals(orderedIds[i]) & t.date.equals(date),
            ))
            .write(
              DailyPrioritiesCompanion(
                sortOrder: Value<int>(i),
                updatedAt: Value<DateTime>(ts),
              ),
            );
      }
    });
  }

  @override
  Future<void> softDeletePriority(String id, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.dailyPriorities,
    )..where(($DailyPrioritiesTable t) => t.id.equals(id))).write(
      DailyPrioritiesCompanion(
        deletedAt: Value<DateTime?>(ts),
        updatedAt: Value<DateTime>(ts),
      ),
    );
  }

  @override
  Stream<EveningCheckin?> watchCheckinForDate(String date) {
    final query = _db.select(_db.eveningCheckins)
      ..where(
        ($EveningCheckinsTable t) => t.date.equals(date) & t.deletedAt.isNull(),
      );
    return query.watchSingleOrNull();
  }

  @override
  Future<EveningCheckin?> getCheckinForDate(String date) {
    final query = _db.select(_db.eveningCheckins)
      ..where(
        ($EveningCheckinsTable t) => t.date.equals(date) & t.deletedAt.isNull(),
      );
    return query.getSingleOrNull();
  }

  @override
  Future<List<EveningCheckin>> getCheckinsInRange({
    required String startDate,
    required String endDate,
  }) {
    final query = _db.select(_db.eveningCheckins)
      ..where(
        ($EveningCheckinsTable t) =>
            t.deletedAt.isNull() &
            t.date.isBiggerOrEqualValue(startDate) &
            t.date.isSmallerOrEqualValue(endDate),
      )
      ..orderBy(<OrderClauseGenerator<$EveningCheckinsTable>>[
        ($EveningCheckinsTable t) => OrderingTerm.asc(t.date),
      ]);
    return query.get();
  }

  @override
  Future<EveningCheckin> upsertCheckin({
    required String date,
    CheckinBlocker? blocker,
    String? note,
    DateTime? now,
  }) {
    final validation = CheckinValidator.validateNote(note);
    if (validation != null) {
      throw ArgumentError(validation);
    }

    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final trimmed = note?.trim();
      final normalizedNote = (trimmed == null || trimmed.isEmpty)
          ? null
          : trimmed;

      final existing = await getCheckinForDate(date);
      if (existing != null) {
        await (_db.update(
          _db.eveningCheckins,
        )..where(($EveningCheckinsTable t) => t.id.equals(existing.id))).write(
          EveningCheckinsCompanion(
            blocker: Value<CheckinBlocker?>(blocker),
            note: Value<String?>(normalizedNote),
            updatedAt: Value<DateTime>(ts),
          ),
        );
        return (_db.select(_db.eveningCheckins)
              ..where(($EveningCheckinsTable t) => t.id.equals(existing.id)))
            .getSingle();
      }

      final id = _uuid.v4();
      await _db
          .into(_db.eveningCheckins)
          .insert(
            EveningCheckinsCompanion.insert(
              id: id,
              date: date,
              blocker: Value<CheckinBlocker?>(blocker),
              note: Value<String?>(normalizedNote),
              createdAt: ts,
              updatedAt: ts,
            ),
          );
      return (_db.select(
        _db.eveningCheckins,
      )..where(($EveningCheckinsTable t) => t.id.equals(id))).getSingle();
    });
  }
}
