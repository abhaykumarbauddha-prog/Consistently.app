import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/habit_enums.dart';

/// Data-access contract for daily habit logs.
///
/// Dates are local calendar strings formatted as `"YYYY-MM-DD"`.
abstract interface class LogRepository {
  /// Inserts or updates the single log row for `(habitId, date)`.
  ///
  /// If a soft-deleted row exists for that day, it is revived cleanly so the
  /// unique `(habit_id, date)` constraint is always respected.
  Future<HabitLog> setLog({
    required String habitId,
    required String date,
    required HabitLogStatus status,
    int? value,
    String? note,
    bool tiny = false,
    DateTime? now,
  });

  /// Soft-deletes the log row for `(habitId, date)`.
  Future<void> removeLog({
    required String habitId,
    required String date,
    DateTime? now,
  });

  Stream<List<HabitLog>> watchLogsForDate(String date);

  /// Returns non-deleted logs with `startDate <= date <= endDate`.
  Future<List<HabitLog>> getLogsInRange({
    required String startDate,
    required String endDate,
    String? habitId,
  });
}

class DriftLogRepository implements LogRepository {
  DriftLogRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<HabitLog> setLog({
    required String habitId,
    required String date,
    required HabitLogStatus status,
    int? value,
    String? note,
    bool tiny = false,
    DateTime? now,
  }) async {
    _validateDateKey(date);
    final timestamp = (now ?? DateTime.now()).toUtc();

    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.habitLogs)..where(
                ($HabitLogsTable t) =>
                    t.habitId.equals(habitId) & t.date.equals(date),
              ))
              .getSingleOrNull();

      if (existing != null) {
        await (_db.update(
          _db.habitLogs,
        )..where(($HabitLogsTable t) => t.id.equals(existing.id))).write(
          HabitLogsCompanion(
            status: Value<HabitLogStatus>(status),
            value: Value<int?>(value),
            note: Value<String?>(note),
            tiny: Value<bool>(tiny),
            deletedAt: const Value<DateTime?>(null),
            updatedAt: Value<DateTime>(timestamp),
          ),
        );
        return (_db.select(
          _db.habitLogs,
        )..where(($HabitLogsTable t) => t.id.equals(existing.id))).getSingle();
      }

      final id = _uuid.v4();
      await _db
          .into(_db.habitLogs)
          .insert(
            HabitLogsCompanion.insert(
              id: id,
              habitId: habitId,
              date: date,
              status: status,
              value: Value<int?>(value),
              note: Value<String?>(note),
              tiny: Value<bool>(tiny),
              createdAt: timestamp,
              updatedAt: timestamp,
            ),
          );

      return (_db.select(
        _db.habitLogs,
      )..where(($HabitLogsTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<void> removeLog({
    required String habitId,
    required String date,
    DateTime? now,
  }) async {
    _validateDateKey(date);
    final timestamp = (now ?? DateTime.now()).toUtc();
    await (_db.update(_db.habitLogs)..where(
          ($HabitLogsTable t) =>
              t.habitId.equals(habitId) & t.date.equals(date),
        ))
        .write(
          HabitLogsCompanion(
            deletedAt: Value<DateTime?>(timestamp),
            updatedAt: Value<DateTime>(timestamp),
          ),
        );
  }

  @override
  Stream<List<HabitLog>> watchLogsForDate(String date) {
    _validateDateKey(date);
    final query = _db.select(
      _db.habitLogs,
    )..where(($HabitLogsTable t) => t.date.equals(date) & t.deletedAt.isNull());
    return query.watch();
  }

  @override
  Future<List<HabitLog>> getLogsInRange({
    required String startDate,
    required String endDate,
    String? habitId,
  }) {
    _validateDateKey(startDate);
    _validateDateKey(endDate);
    final query = _db.select(_db.habitLogs)
      ..where(($HabitLogsTable t) {
        final base =
            t.deletedAt.isNull() &
            t.date.isBiggerOrEqualValue(startDate) &
            t.date.isSmallerOrEqualValue(endDate);
        if (habitId == null) return base;
        return base & t.habitId.equals(habitId);
      })
      ..orderBy(<OrderClauseGenerator<$HabitLogsTable>>[
        ($HabitLogsTable t) => OrderingTerm.asc(t.date),
      ]);
    return query.get();
  }

  static final RegExp _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  void _validateDateKey(String date) {
    if (!_dateKeyPattern.hasMatch(date)) {
      throw ArgumentError.value(
        date,
        'date',
        'Expected local calendar date in YYYY-MM-DD format.',
      );
    }
  }
}
