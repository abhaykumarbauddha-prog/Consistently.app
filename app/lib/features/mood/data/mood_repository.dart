import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/mood_models.dart';

/// Data-access contract for private, on-device mood & energy logs.
abstract interface class MoodRepository {
  Stream<MoodLog?> watchForDate(String date);

  Future<MoodLog?> getForDate(String date);

  Future<List<MoodLog>> getAllActive();

  Future<MoodLog> upsert({
    required String date,
    required int mood,
    required int energy,
    DateTime? now,
  });
}

class DriftMoodRepository implements MoodRepository {
  DriftMoodRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<MoodLog?> watchForDate(String date) {
    final query = _db.select(_db.moodLogs)
      ..where(($MoodLogsTable t) => t.date.equals(date) & t.deletedAt.isNull());
    return query.watchSingleOrNull();
  }

  @override
  Future<MoodLog?> getForDate(String date) {
    final query = _db.select(_db.moodLogs)
      ..where(($MoodLogsTable t) => t.date.equals(date) & t.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  @override
  Future<List<MoodLog>> getAllActive() {
    final query = _db.select(_db.moodLogs)
      ..where(($MoodLogsTable t) => t.deletedAt.isNull())
      ..orderBy(<OrderClauseGenerator<$MoodLogsTable>>[
        ($MoodLogsTable t) => OrderingTerm.asc(t.date),
      ]);
    return query.get();
  }

  @override
  Future<MoodLog> upsert({
    required String date,
    required int mood,
    required int energy,
    DateTime? now,
  }) {
    MoodInsightsCalculator.validateScale(mood, 'mood');
    MoodInsightsCalculator.validateScale(energy, 'energy');

    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final existing = await getForDate(date);
      if (existing != null) {
        await (_db.update(
          _db.moodLogs,
        )..where(($MoodLogsTable t) => t.id.equals(existing.id))).write(
          MoodLogsCompanion(
            mood: Value<int>(mood),
            energy: Value<int>(energy),
            updatedAt: Value<DateTime>(ts),
          ),
        );
        return (_db.select(
          _db.moodLogs,
        )..where(($MoodLogsTable t) => t.id.equals(existing.id))).getSingle();
      }

      final id = _uuid.v4();
      await _db
          .into(_db.moodLogs)
          .insert(
            MoodLogsCompanion.insert(
              id: id,
              date: date,
              mood: mood,
              energy: energy,
              createdAt: ts,
              updatedAt: ts,
            ),
          );
      return (_db.select(
        _db.moodLogs,
      )..where(($MoodLogsTable t) => t.id.equals(id))).getSingle();
    });
  }
}
