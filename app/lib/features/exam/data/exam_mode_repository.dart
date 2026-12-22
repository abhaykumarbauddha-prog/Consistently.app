import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../stats/domain/local_date.dart';
import '../domain/exam_mode_models.dart';

/// Data-access contract for Exam Mode and per-habit pauses.
abstract interface class ExamModeRepository {
  Stream<ExamMode?> watchActiveExamMode();

  Future<ExamMode?> getActiveExamMode();

  Stream<List<HabitPause>> watchAllPauses();

  Future<List<HabitPause>> getAllPauses();

  /// Activates Exam Mode. Pauses every non-archived, non-deleted habit NOT in
  /// [keepActiveHabitIds] from [startDate] through [examDate] inclusive.
  Future<ExamMode> activate({
    required String name,
    required String startDate,
    required String examDate,
    required Set<String> keepActiveHabitIds,
    DateTime? now,
  });

  /// Ends the active exam mode early. Pauses started today are soft-deleted;
  /// earlier pauses are clamped to yesterday.
  Future<void> endEarly({
    required String examModeId,
    required String today,
    DateTime? now,
  });
}

class DriftExamModeRepository implements ExamModeRepository {
  DriftExamModeRepository(this._db, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<ExamMode?> watchActiveExamMode() {
    final query = _db.select(_db.examModes)
      ..where(
        ($ExamModesTable t) =>
            t.status.equals(ExamModeStatus.active.wireValue) &
            t.deletedAt.isNull(),
      )
      ..limit(1);
    return query.watchSingleOrNull();
  }

  @override
  Future<ExamMode?> getActiveExamMode() {
    final query = _db.select(_db.examModes)
      ..where(
        ($ExamModesTable t) =>
            t.status.equals(ExamModeStatus.active.wireValue) &
            t.deletedAt.isNull(),
      )
      ..limit(1);
    return query.getSingleOrNull();
  }

  @override
  Stream<List<HabitPause>> watchAllPauses() {
    final query = _db.select(_db.habitPauses)
      ..where(($HabitPausesTable t) => t.deletedAt.isNull());
    return query.watch();
  }

  @override
  Future<List<HabitPause>> getAllPauses() {
    final query = _db.select(_db.habitPauses)
      ..where(($HabitPausesTable t) => t.deletedAt.isNull());
    return query.get();
  }

  @override
  Future<ExamMode> activate({
    required String name,
    required String startDate,
    required String examDate,
    required Set<String> keepActiveHabitIds,
    DateTime? now,
  }) {
    final trimmedName = name.trim().isEmpty ? 'Exams' : name.trim();
    if (LocalDate.daysBetween(startDate, examDate) < 0) {
      throw ArgumentError('Exam date must be today or later.');
    }

    return _db.transaction(() async {
      final active = await getActiveExamMode();
      if (active != null) {
        throw StateError('An exam mode is already active.');
      }

      final ts = (now ?? DateTime.now()).toUtc();
      final modeId = _uuid.v4();
      await _db
          .into(_db.examModes)
          .insert(
            ExamModesCompanion.insert(
              id: modeId,
              name: trimmedName,
              examDate: examDate,
              startDate: startDate,
              status: ExamModeStatus.active,
              createdAt: ts,
              updatedAt: ts,
            ),
          );

      final habits =
          await (_db.select(_db.habits)..where(
                ($HabitsTable t) =>
                    t.archived.equals(false) & t.deletedAt.isNull(),
              ))
              .get();

      for (final habit in habits) {
        if (keepActiveHabitIds.contains(habit.id)) continue;
        await _db
            .into(_db.habitPauses)
            .insert(
              HabitPausesCompanion.insert(
                id: _uuid.v4(),
                habitId: habit.id,
                examModeId: modeId,
                startDate: startDate,
                endDate: examDate,
                createdAt: ts,
                updatedAt: ts,
              ),
            );
      }

      return (_db.select(
        _db.examModes,
      )..where(($ExamModesTable t) => t.id.equals(modeId))).getSingle();
    });
  }

  @override
  Future<void> endEarly({
    required String examModeId,
    required String today,
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final yesterday = LocalDate.addDays(today, -1);

      await (_db.update(
        _db.examModes,
      )..where(($ExamModesTable t) => t.id.equals(examModeId))).write(
        ExamModesCompanion(
          status: const Value<ExamModeStatus>(ExamModeStatus.ended),
          updatedAt: Value<DateTime>(ts),
        ),
      );

      final pauses =
          await (_db.select(_db.habitPauses)..where(
                ($HabitPausesTable t) =>
                    t.examModeId.equals(examModeId) & t.deletedAt.isNull(),
              ))
              .get();

      for (final pause in pauses) {
        if (pause.startDate.compareTo(today) >= 0) {
          await (_db.update(
            _db.habitPauses,
          )..where(($HabitPausesTable t) => t.id.equals(pause.id))).write(
            HabitPausesCompanion(
              deletedAt: Value<DateTime?>(ts),
              updatedAt: Value<DateTime>(ts),
            ),
          );
        } else if (pause.endDate.compareTo(yesterday) > 0) {
          await (_db.update(
            _db.habitPauses,
          )..where(($HabitPausesTable t) => t.id.equals(pause.id))).write(
            HabitPausesCompanion(
              endDate: Value<String>(yesterday),
              updatedAt: Value<DateTime>(ts),
            ),
          );
        }
      }
    });
  }

  /// Helper converting active pause rows into `Map<habitId, Set<YYYY-MM-DD>>`
  /// for `StreakEngine.compute(..., pausedDates: ...)`.
  static Map<String, Set<String>> expandPausedDates(
    Iterable<HabitPause> pauses,
  ) {
    final result = <String, Set<String>>{};
    for (final pause in pauses) {
      if (pause.deletedAt != null) continue;
      final days = LocalDate.rangeInclusive(pause.startDate, pause.endDate);
      result.putIfAbsent(pause.habitId, () => <String>{}).addAll(days);
    }
    return result;
  }
}
