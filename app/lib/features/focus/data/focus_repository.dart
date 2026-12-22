import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../habits/data/log_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../domain/focus_enums.dart';
import '../domain/focus_state_machine.dart';

/// Data-access contract for focus sessions.
abstract interface class FocusRepository {
  Future<FocusSession> startSession({
    String? habitId,
    required int plannedSeconds,
    required String localDate,
    DateTime? nowUtc,
  });

  Future<FocusSession?> getRunningSession();

  Stream<FocusSession?> watchRunningSession();

  Future<FocusSession> incrementDistraction(
    String sessionId, {
    DateTime? nowUtc,
  });

  Future<FocusSession> finalizeSession({
    required String sessionId,
    required FocusSessionStatus status,
    required int actualSeconds,
    DateTime? nowUtc,
  });

  /// On app launch: if a running session's end time has passed, finalize it as
  /// completed with `actualSeconds == plannedSeconds`.
  Future<FocusSession?> finalizeOverdueRunningSession({
    required DateTime nowUtc,
  });

  Future<List<FocusSession>> getSessionsInRange({
    required String startDate,
    required String endDate,
  });
}

class DriftFocusRepository implements FocusRepository {
  DriftFocusRepository(
    this._db, {
    required LogRepository logRepository,
    Uuid? uuid,
  }) : _logRepository = logRepository,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final LogRepository _logRepository;
  final Uuid _uuid;

  @override
  Future<FocusSession> startSession({
    String? habitId,
    required int plannedSeconds,
    required String localDate,
    DateTime? nowUtc,
  }) {
    return _db.transaction(() async {
      final running = await getRunningSession();
      if (running != null) {
        throw StateError('A focus session is already running.');
      }

      if (habitId != null) {
        final habit =
            await (_db.select(_db.habits)..where(
                  ($HabitsTable t) =>
                      t.id.equals(habitId) & t.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (habit == null) {
          throw ArgumentError('Linked habit not found: $habitId');
        }
        if (habit.type != HabitType.timed) {
          throw ArgumentError('Focus sessions can only link to timed habits.');
        }
      }

      final ts = (nowUtc ?? DateTime.now()).toUtc();
      final id = _uuid.v4();
      await _db
          .into(_db.focusSessions)
          .insert(
            FocusSessionsCompanion.insert(
              id: id,
              habitId: Value<String?>(habitId),
              startedAt: ts,
              plannedSeconds: plannedSeconds,
              status: FocusSessionStatus.running,
              distractionCount: const Value<int>(0),
              localDate: localDate,
              createdAt: ts,
              updatedAt: ts,
            ),
          );

      return (_db.select(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(id))).getSingle();
    });
  }

  @override
  Future<FocusSession?> getRunningSession() {
    final query = _db.select(_db.focusSessions)
      ..where(
        ($FocusSessionsTable t) =>
            t.status.equals(FocusSessionStatus.running.wireValue) &
            t.deletedAt.isNull(),
      )
      ..limit(1);
    return query.getSingleOrNull();
  }

  @override
  Stream<FocusSession?> watchRunningSession() {
    final query = _db.select(_db.focusSessions)
      ..where(
        ($FocusSessionsTable t) =>
            t.status.equals(FocusSessionStatus.running.wireValue) &
            t.deletedAt.isNull(),
      )
      ..limit(1);
    return query.watchSingleOrNull();
  }

  @override
  Future<FocusSession> incrementDistraction(
    String sessionId, {
    DateTime? nowUtc,
  }) {
    return _db.transaction(() async {
      final session = await (_db.select(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).getSingle();
      final ts = (nowUtc ?? DateTime.now()).toUtc();
      await (_db.update(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).write(
        FocusSessionsCompanion(
          distractionCount: Value<int>(session.distractionCount + 1),
          updatedAt: Value<DateTime>(ts),
        ),
      );
      return (_db.select(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).getSingle();
    });
  }

  @override
  Future<FocusSession> finalizeSession({
    required String sessionId,
    required FocusSessionStatus status,
    required int actualSeconds,
    DateTime? nowUtc,
  }) {
    return _db.transaction(() async {
      final session = await (_db.select(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).getSingle();

      if (session.status != FocusSessionStatus.running) {
        return session;
      }

      final clampedActual = actualSeconds < 0
          ? 0
          : (actualSeconds > session.plannedSeconds
                ? session.plannedSeconds
                : actualSeconds);
      final ts = (nowUtc ?? DateTime.now()).toUtc();

      await (_db.update(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).write(
        FocusSessionsCompanion(
          status: Value<FocusSessionStatus>(status),
          actualSeconds: Value<int?>(clampedActual),
          updatedAt: Value<DateTime>(ts),
        ),
      );

      // Credit linked timed habit if session lasted at least 60 seconds.
      final habitId = session.habitId;
      final addedMinutes = FocusSessionStateMachine.creditMinutes(
        clampedActual,
      );
      if (habitId != null && addedMinutes > 0) {
        final habit =
            await (_db.select(_db.habits)..where(
                  ($HabitsTable t) =>
                      t.id.equals(habitId) & t.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (habit != null && habit.type == HabitType.timed) {
          final existingLog =
              await (_db.select(_db.habitLogs)..where(
                    ($HabitLogsTable t) =>
                        t.habitId.equals(habitId) &
                        t.date.equals(session.localDate) &
                        t.deletedAt.isNull(),
                  ))
                  .getSingleOrNull();
          final previousMinutes = existingLog?.value ?? 0;
          final totalMinutes = previousMinutes + addedMinutes;
          final target = habit.targetValue;
          final reachedTarget = target == null || totalMinutes >= target;
          final nextStatus = reachedTarget
              ? HabitLogStatus.done
              : (existingLog?.status ?? HabitLogStatus.skipped);

          await _logRepository.setLog(
            habitId: habitId,
            date: session.localDate,
            status: nextStatus,
            value: totalMinutes,
            note: existingLog?.note,
            now: ts,
          );
        }
      }

      return (_db.select(
        _db.focusSessions,
      )..where(($FocusSessionsTable t) => t.id.equals(sessionId))).getSingle();
    });
  }

  @override
  Future<FocusSession?> finalizeOverdueRunningSession({
    required DateTime nowUtc,
  }) async {
    final running = await getRunningSession();
    if (running == null) return null;
    final endsAtUtc = running.startedAt.toUtc().add(
      Duration(seconds: running.plannedSeconds),
    );
    if (!nowUtc.toUtc().isBefore(endsAtUtc)) {
      return finalizeSession(
        sessionId: running.id,
        status: FocusSessionStatus.completed,
        actualSeconds: running.plannedSeconds,
        nowUtc: nowUtc,
      );
    }
    return running;
  }

  @override
  Future<List<FocusSession>> getSessionsInRange({
    required String startDate,
    required String endDate,
  }) {
    final query = _db.select(_db.focusSessions)
      ..where(
        ($FocusSessionsTable t) =>
            t.deletedAt.isNull() &
            t.localDate.isBiggerOrEqualValue(startDate) &
            t.localDate.isSmallerOrEqualValue(endDate),
      )
      ..orderBy(<OrderClauseGenerator<$FocusSessionsTable>>[
        ($FocusSessionsTable t) => OrderingTerm.desc(t.startedAt),
      ]);
    return query.get();
  }
}
