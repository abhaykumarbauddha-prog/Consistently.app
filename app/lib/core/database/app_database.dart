import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/checkin/domain/checkin_models.dart';
import '../../features/exam/domain/exam_mode_models.dart';
import '../../features/focus/domain/focus_enums.dart';
import '../../features/habits/domain/habit_enums.dart';
import 'converters.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Offline-first SQLite database backed by Drift.
///
/// Migration plan for future versions:
/// - Always increment [schemaVersion] when changing any table, column, or index.
/// - Keep every upgrade step additive and idempotent inside `onUpgrade` using
///   `if (from < N) { ... }` guards so users can upgrade from any older version.
/// - Preserve soft-delete (`deleted_at`) and UUID primary keys across migrations
///   so Phase 10 sync remains backwards-compatible.
/// - Add a migration test in `test/core/database/` for each new schema version.
@DriftDatabase(
  tables: <Type>[
    Habits,
    HabitLogs,
    Settings,
    FocusSessions,
    Goals,
    GoalHabits,
    HardDays,
    HabitMilestones,
    DailyPriorities,
    EveningCheckins,
    ExamModes,
    HabitPauses,
    MoodLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'consistently_db'));

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_goal_habits_active_unique '
        'ON goal_habits (goal_id, habit_id) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_hard_days_active_date '
        'ON hard_days (date) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_habit_milestones_active_unique '
        'ON habit_milestones (habit_id, threshold) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_evening_checkins_active_date '
        'ON evening_checkins (date) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_mood_logs_active_date '
        'ON mood_logs (date) WHERE deleted_at IS NULL',
      );
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.createTable(focusSessions);
      }
      if (from < 3) {
        await m.createTable(goals);
        await m.createTable(goalHabits);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_goal_habits_active_unique '
          'ON goal_habits (goal_id, habit_id) WHERE deleted_at IS NULL',
        );
      }
      if (from < 4) {
        await m.addColumn(habits, habits.tinyTarget);
        await m.addColumn(habitLogs, habitLogs.tiny);
        await m.createTable(hardDays);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_hard_days_active_date '
          'ON hard_days (date) WHERE deleted_at IS NULL',
        );
      }
      if (from < 5) {
        await m.createTable(habitMilestones);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_habit_milestones_active_unique '
          'ON habit_milestones (habit_id, threshold) WHERE deleted_at IS NULL',
        );
      }
      if (from < 6) {
        await m.createTable(dailyPriorities);
        await m.createTable(eveningCheckins);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_evening_checkins_active_date '
          'ON evening_checkins (date) WHERE deleted_at IS NULL',
        );
      }
      if (from < 7) {
        await m.createTable(examModes);
        await m.createTable(habitPauses);
      }
      if (from < 8) {
        await m.addColumn(habits, habits.cueText);
      }
      if (from < 9) {
        await m.createTable(moodLogs);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_mood_logs_active_date '
          'ON mood_logs (date) WHERE deleted_at IS NULL',
        );
      }
      if (from < 10) {
        await m.addColumn(habits, habits.timeOfDay);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
