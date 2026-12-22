import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';

/// Data-access contract for goals and goal-habit links.
abstract interface class GoalRepository {
  Stream<List<Goal>> watchAll({bool includeArchived = false});

  Stream<List<GoalHabit>> watchAllLinks();

  Future<Goal?> getById(String id);

  Future<List<String>> getLinkedHabitIds(String goalId);

  Future<Goal> create({
    required String title,
    String? notes,
    required String targetDate,
    List<String> habitIds = const <String>[],
    DateTime? now,
  });

  Future<Goal> update({
    required String id,
    required String title,
    String? notes,
    required String targetDate,
    List<String>? habitIds,
    DateTime? now,
  });

  Future<void> setCompleted(String id, bool completed, {DateTime? now});

  Future<void> setArchived(String id, bool archived, {DateTime? now});

  Future<void> softDelete(String id, {DateTime? now});

  Future<void> setLinkedHabits(
    String goalId,
    List<String> habitIds, {
    DateTime? now,
  });
}

class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<Goal>> watchAll({bool includeArchived = false}) {
    final query = _db.select(_db.goals)
      ..where(($GoalsTable t) {
        final notDeleted = t.deletedAt.isNull();
        return includeArchived
            ? notDeleted
            : notDeleted & t.archived.equals(false);
      })
      ..orderBy(<OrderClauseGenerator<$GoalsTable>>[
        ($GoalsTable t) => OrderingTerm.asc(t.targetDate),
        ($GoalsTable t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch();
  }

  @override
  Stream<List<GoalHabit>> watchAllLinks() {
    final query = _db.select(_db.goalHabits)
      ..where(($GoalHabitsTable t) => t.deletedAt.isNull());
    return query.watch();
  }

  @override
  Future<Goal?> getById(String id) {
    final query = _db.select(_db.goals)
      ..where(($GoalsTable t) => t.id.equals(id) & t.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  @override
  Future<List<String>> getLinkedHabitIds(String goalId) async {
    final rows =
        await (_db.select(_db.goalHabits)..where(
              ($GoalHabitsTable t) =>
                  t.goalId.equals(goalId) & t.deletedAt.isNull(),
            ))
            .get();
    return rows.map((GoalHabit r) => r.habitId).toList(growable: false);
  }

  @override
  Future<Goal> create({
    required String title,
    String? notes,
    required String targetDate,
    List<String> habitIds = const <String>[],
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final id = _uuid.v4();
      final trimmedNotes = notes?.trim();
      await _db
          .into(_db.goals)
          .insert(
            GoalsCompanion.insert(
              id: id,
              title: title.trim(),
              notes: Value<String?>(
                trimmedNotes == null || trimmedNotes.isEmpty
                    ? null
                    : trimmedNotes,
              ),
              targetDate: targetDate,
              createdAt: ts,
              updatedAt: ts,
            ),
          );

      for (final habitId in habitIds.toSet()) {
        await _db
            .into(_db.goalHabits)
            .insert(
              GoalHabitsCompanion.insert(
                id: _uuid.v4(),
                goalId: id,
                habitId: habitId,
                createdAt: ts,
                updatedAt: ts,
              ),
            );
      }

      return (_db.select(
        _db.goals,
      )..where(($GoalsTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<Goal> update({
    required String id,
    required String title,
    String? notes,
    required String targetDate,
    List<String>? habitIds,
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final trimmedNotes = notes?.trim();
      await (_db.update(
        _db.goals,
      )..where(($GoalsTable t) => t.id.equals(id))).write(
        GoalsCompanion(
          title: Value<String>(title.trim()),
          notes: Value<String?>(
            trimmedNotes == null || trimmedNotes.isEmpty ? null : trimmedNotes,
          ),
          targetDate: Value<String>(targetDate),
          updatedAt: Value<DateTime>(ts),
        ),
      );

      if (habitIds != null) {
        await _syncLinks(id, habitIds, ts);
      }

      return (_db.select(
        _db.goals,
      )..where(($GoalsTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<void> setCompleted(String id, bool completed, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.goals,
    )..where(($GoalsTable t) => t.id.equals(id))).write(
      GoalsCompanion(
        completedAt: Value<DateTime?>(completed ? ts : null),
        updatedAt: Value<DateTime>(ts),
      ),
    );
  }

  @override
  Future<void> setArchived(String id, bool archived, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.goals,
    )..where(($GoalsTable t) => t.id.equals(id))).write(
      GoalsCompanion(
        archived: Value<bool>(archived),
        updatedAt: Value<DateTime>(ts),
      ),
    );
  }

  @override
  Future<void> softDelete(String id, {DateTime? now}) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      await (_db.update(
        _db.goals,
      )..where(($GoalsTable t) => t.id.equals(id))).write(
        GoalsCompanion(
          deletedAt: Value<DateTime?>(ts),
          updatedAt: Value<DateTime>(ts),
        ),
      );
      await (_db.update(_db.goalHabits)..where(
            ($GoalHabitsTable t) => t.goalId.equals(id) & t.deletedAt.isNull(),
          ))
          .write(
            GoalHabitsCompanion(
              deletedAt: Value<DateTime?>(ts),
              updatedAt: Value<DateTime>(ts),
            ),
          );
    });
  }

  @override
  Future<void> setLinkedHabits(
    String goalId,
    List<String> habitIds, {
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      await _syncLinks(goalId, habitIds, ts);
    });
  }

  Future<void> _syncLinks(
    String goalId,
    List<String> habitIds,
    DateTime ts,
  ) async {
    final desired = habitIds.toSet();
    final existing =
        await (_db.select(_db.goalHabits)..where(
              ($GoalHabitsTable t) =>
                  t.goalId.equals(goalId) & t.deletedAt.isNull(),
            ))
            .get();
    final existingIds = existing.map((GoalHabit r) => r.habitId).toSet();

    for (final row in existing) {
      if (!desired.contains(row.habitId)) {
        await (_db.update(
          _db.goalHabits,
        )..where(($GoalHabitsTable t) => t.id.equals(row.id))).write(
          GoalHabitsCompanion(
            deletedAt: Value<DateTime?>(ts),
            updatedAt: Value<DateTime>(ts),
          ),
        );
      }
    }

    for (final habitId in desired) {
      if (!existingIds.contains(habitId)) {
        await _db
            .into(_db.goalHabits)
            .insert(
              GoalHabitsCompanion.insert(
                id: _uuid.v4(),
                goalId: goalId,
                habitId: habitId,
                createdAt: ts,
                updatedAt: ts,
              ),
            );
      }
    }
  }
}
