import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/hard_day_policy.dart';

/// Data-access contract for Hard Day dates (max 4 per calendar month).
abstract interface class HardDayRepository {
  Future<bool> isHardDay(String date);

  Stream<bool> watchIsHardDay(String date);

  Future<int> countForMonth(String monthKey);

  Stream<int> watchCountForMonth(String monthKey);

  /// Enables Hard Day for [date]. Returns `false` if the monthly cap is reached.
  Future<bool> enable(String date, {DateTime? now});

  /// Disables Hard Day for [date] by soft-deleting the row.
  /// Logs already marked done stay done.
  Future<void> disable(String date, {DateTime? now});
}

class DriftHardDayRepository implements HardDayRepository {
  DriftHardDayRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<bool> isHardDay(String date) async {
    final row =
        await (_db.select(_db.hardDays)..where(
              ($HardDaysTable t) => t.date.equals(date) & t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Stream<bool> watchIsHardDay(String date) {
    final query = _db.select(_db.hardDays)
      ..where(($HardDaysTable t) => t.date.equals(date) & t.deletedAt.isNull());
    return query.watchSingleOrNull().map((HardDay? r) => r != null);
  }

  @override
  Future<int> countForMonth(String monthKey) async {
    final rows =
        await (_db.select(_db.hardDays)..where(
              ($HardDaysTable t) =>
                  t.date.like('$monthKey%') & t.deletedAt.isNull(),
            ))
            .get();
    return rows.length;
  }

  @override
  Stream<int> watchCountForMonth(String monthKey) {
    final query = _db.select(_db.hardDays)
      ..where(
        ($HardDaysTable t) => t.date.like('$monthKey%') & t.deletedAt.isNull(),
      );
    return query.watch().map((List<HardDay> rows) => rows.length);
  }

  @override
  Future<bool> enable(String date, {DateTime? now}) {
    return _db.transaction(() async {
      if (await isHardDay(date)) return true;

      final monthKey = date.substring(0, 7);
      final used = await countForMonth(monthKey);
      if (!HardDayPolicy.canEnableHardDay(
        usedThisMonth: used,
        alreadyActiveToday: false,
      )) {
        return false;
      }

      final ts = (now ?? DateTime.now()).toUtc();
      await _db
          .into(_db.hardDays)
          .insert(
            HardDaysCompanion.insert(
              id: _uuid.v4(),
              date: date,
              createdAt: ts,
              updatedAt: ts,
            ),
          );
      return true;
    });
  }

  @override
  Future<void> disable(String date, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await (_db.update(_db.hardDays)..where(
          ($HardDaysTable t) => t.date.equals(date) & t.deletedAt.isNull(),
        ))
        .write(
          HardDaysCompanion(
            deletedAt: Value<DateTime?>(ts),
            updatedAt: Value<DateTime>(ts),
          ),
        );
  }
}
