import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/milestone_engine.dart';

/// Result of evaluating streak milestones after a log change.
class MilestoneEvaluationResult {
  const MilestoneEvaluationResult({
    required this.newlyReached,
    required this.shouldCelebrate,
  });

  final List<HabitMilestone> newlyReached;
  final bool shouldCelebrate;
}

/// Data-access contract for lazy per-habit streak milestones & rewards.
abstract interface class HabitMilestoneRepository {
  Stream<List<HabitMilestone>> watchForHabit(String habitId);

  Future<List<HabitMilestone>> getForHabit(String habitId);

  Future<HabitMilestone> setRewardText({
    required String habitId,
    required int threshold,
    String? rewardText,
    DateTime? now,
  });

  Future<MilestoneEvaluationResult> evaluateAndRecord({
    required String habitId,
    required int previousStreak,
    required int newStreak,
    required String editedDate,
    required String today,
    DateTime? now,
  });
}

class DriftHabitMilestoneRepository implements HabitMilestoneRepository {
  DriftHabitMilestoneRepository(this._db, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<HabitMilestone>> watchForHabit(String habitId) {
    final query = _db.select(_db.habitMilestones)
      ..where(
        ($HabitMilestonesTable t) =>
            t.habitId.equals(habitId) & t.deletedAt.isNull(),
      )
      ..orderBy(<OrderClauseGenerator<$HabitMilestonesTable>>[
        ($HabitMilestonesTable t) => OrderingTerm.asc(t.threshold),
      ]);
    return query.watch();
  }

  @override
  Future<List<HabitMilestone>> getForHabit(String habitId) {
    final query = _db.select(_db.habitMilestones)
      ..where(
        ($HabitMilestonesTable t) =>
            t.habitId.equals(habitId) & t.deletedAt.isNull(),
      )
      ..orderBy(<OrderClauseGenerator<$HabitMilestonesTable>>[
        ($HabitMilestonesTable t) => OrderingTerm.asc(t.threshold),
      ]);
    return query.get();
  }

  @override
  Future<HabitMilestone> setRewardText({
    required String habitId,
    required int threshold,
    String? rewardText,
    DateTime? now,
  }) {
    final validation = MilestoneEngine.validateRewardText(rewardText);
    if (validation != null) {
      throw ArgumentError(validation);
    }

    return _db.transaction(() async {
      final ts = (now ?? DateTime.now()).toUtc();
      final trimmed = rewardText?.trim();
      final normalized = (trimmed == null || trimmed.isEmpty) ? null : trimmed;

      final existing =
          await (_db.select(_db.habitMilestones)..where(
                ($HabitMilestonesTable t) =>
                    t.habitId.equals(habitId) &
                    t.threshold.equals(threshold) &
                    t.deletedAt.isNull(),
              ))
              .getSingleOrNull();

      if (existing != null) {
        await (_db.update(
          _db.habitMilestones,
        )..where(($HabitMilestonesTable t) => t.id.equals(existing.id))).write(
          HabitMilestonesCompanion(
            rewardText: Value<String?>(normalized),
            updatedAt: Value<DateTime>(ts),
          ),
        );
        return (_db.select(_db.habitMilestones)
              ..where(($HabitMilestonesTable t) => t.id.equals(existing.id)))
            .getSingle();
      }

      final id = _uuid.v4();
      await _db
          .into(_db.habitMilestones)
          .insert(
            HabitMilestonesCompanion.insert(
              id: id,
              habitId: habitId,
              threshold: threshold,
              rewardText: Value<String?>(normalized),
              createdAt: ts,
              updatedAt: ts,
            ),
          );
      return (_db.select(
        _db.habitMilestones,
      )..where(($HabitMilestonesTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<MilestoneEvaluationResult> evaluateAndRecord({
    required String habitId,
    required int previousStreak,
    required int newStreak,
    required String editedDate,
    required String today,
    DateTime? now,
  }) {
    return _db.transaction(() async {
      final existingRows = await getForHabit(habitId);
      final byThreshold = <int, HabitMilestone>{
        for (final row in existingRows) row.threshold: row,
      };
      final alreadyReached = existingRows
          .where((HabitMilestone r) => r.reachedOn != null)
          .map((HabitMilestone r) => r.threshold)
          .toSet();

      final newly = MilestoneEngine.newlyReachedThresholds(
        previousStreak: previousStreak,
        newStreak: newStreak,
        alreadyReached: alreadyReached,
      );
      if (newly.isEmpty) {
        return const MilestoneEvaluationResult(
          newlyReached: <HabitMilestone>[],
          shouldCelebrate: false,
        );
      }

      final ts = (now ?? DateTime.now()).toUtc();
      final recorded = <HabitMilestone>[];

      for (final threshold in newly) {
        final existing = byThreshold[threshold];
        if (existing != null) {
          await (_db.update(_db.habitMilestones)
                ..where(($HabitMilestonesTable t) => t.id.equals(existing.id)))
              .write(
                HabitMilestonesCompanion(
                  reachedOn: Value<String?>(editedDate),
                  updatedAt: Value<DateTime>(ts),
                ),
              );
          recorded.add(
            await (_db.select(
                  _db.habitMilestones,
                )..where(($HabitMilestonesTable t) => t.id.equals(existing.id)))
                .getSingle(),
          );
        } else {
          final id = _uuid.v4();
          await _db
              .into(_db.habitMilestones)
              .insert(
                HabitMilestonesCompanion.insert(
                  id: id,
                  habitId: habitId,
                  threshold: threshold,
                  reachedOn: Value<String?>(editedDate),
                  createdAt: ts,
                  updatedAt: ts,
                ),
              );
          recorded.add(
            await (_db.select(
              _db.habitMilestones,
            )..where(($HabitMilestonesTable t) => t.id.equals(id))).getSingle(),
          );
        }
      }

      final celebrate = MilestoneEngine.shouldCelebrateForDate(
        editedDate: editedDate,
        today: today,
      );
      return MilestoneEvaluationResult(
        newlyReached: recorded,
        shouldCelebrate: celebrate,
      );
    });
  }
}
