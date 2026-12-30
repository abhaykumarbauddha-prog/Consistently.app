import 'dart:convert';
import 'dart:io';

import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/settings/data/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'migrates seeded v9 database to v10 preserving UUIDs, timestamps, and defaulting time_of_day',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'consistently_mig10_',
      );
      final dbFile = File('${tempDir.path}/test.sqlite');

      try {
        final ts = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch ~/ 1000;
        final deletedTs =
            DateTime.utc(2026, 12, 10).millisecondsSinceEpoch ~/ 1000;

        final seedDb = NativeDatabase(
          dbFile,
          setup: (raw) {
            raw.execute('''
              CREATE TABLE IF NOT EXISTS habits (
                id TEXT NOT NULL PRIMARY KEY,
                name TEXT NOT NULL,
                icon TEXT NOT NULL,
                color TEXT NOT NULL,
                category TEXT NOT NULL DEFAULT 'general',
                type TEXT NOT NULL,
                target_value INTEGER NULL,
                tiny_target INTEGER NULL,
                schedule_type TEXT NOT NULL,
                schedule_days TEXT NOT NULL DEFAULT '[]',
                times_per_week INTEGER NULL,
                reminder_time TEXT NULL,
                why_note TEXT NULL,
                cue_text TEXT NULL,
                sort_order INTEGER NOT NULL DEFAULT 0,
                archived INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS habit_logs (
                id TEXT NOT NULL PRIMARY KEY,
                habit_id TEXT NOT NULL REFERENCES habits (id),
                date TEXT NOT NULL,
                value INTEGER NULL,
                status TEXT NOT NULL,
                tiny INTEGER NOT NULL DEFAULT 0,
                note TEXT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL,
                UNIQUE (habit_id, date)
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS settings (
                "key" TEXT NOT NULL PRIMARY KEY,
                value TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS focus_sessions (
                id TEXT NOT NULL PRIMARY KEY,
                habit_id TEXT NULL REFERENCES habits (id),
                started_at INTEGER NOT NULL,
                planned_seconds INTEGER NOT NULL,
                actual_seconds INTEGER NULL,
                status TEXT NOT NULL,
                distraction_count INTEGER NOT NULL DEFAULT 0,
                local_date TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS goals (
                id TEXT NOT NULL PRIMARY KEY,
                title TEXT NOT NULL,
                notes TEXT NULL,
                target_date TEXT NOT NULL,
                archived INTEGER NOT NULL DEFAULT 0,
                completed_at INTEGER NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS goal_habits (
                id TEXT NOT NULL PRIMARY KEY,
                goal_id TEXT NOT NULL REFERENCES goals (id),
                habit_id TEXT NOT NULL REFERENCES habits (id),
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS hard_days (
                id TEXT NOT NULL PRIMARY KEY,
                date TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS habit_milestones (
                id TEXT NOT NULL PRIMARY KEY,
                habit_id TEXT NOT NULL REFERENCES habits (id),
                threshold INTEGER NOT NULL,
                reward_text TEXT NULL,
                reached_on TEXT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS daily_priorities (
                id TEXT NOT NULL PRIMARY KEY,
                date TEXT NOT NULL,
                title TEXT NOT NULL,
                done INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS evening_checkins (
                id TEXT NOT NULL PRIMARY KEY,
                date TEXT NOT NULL,
                blocker TEXT NULL,
                note TEXT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS exam_modes (
                id TEXT NOT NULL PRIMARY KEY,
                name TEXT NOT NULL,
                exam_date TEXT NOT NULL,
                start_date TEXT NOT NULL,
                status TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS habit_pauses (
                id TEXT NOT NULL PRIMARY KEY,
                habit_id TEXT NOT NULL REFERENCES habits (id),
                exam_mode_id TEXT NOT NULL REFERENCES exam_modes (id),
                start_date TEXT NOT NULL,
                end_date TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              CREATE TABLE IF NOT EXISTS mood_logs (
                id TEXT NOT NULL PRIMARY KEY,
                date TEXT NOT NULL,
                mood INTEGER NOT NULL,
                energy INTEGER NOT NULL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER NULL
              );
            ''');
            raw.execute('''
              INSERT INTO habits (id, name, icon, color, category, type,
                target_value, schedule_type, schedule_days, cue_text, sort_order,
                archived, created_at, updated_at, deleted_at)
              VALUES
                ('h-active', 'Code', 'code', '#34D399', 'coding', 'yes_no', NULL,
                 'daily', '[]', 'After breakfast', 0, 0, $ts, $ts, NULL),
                ('h-deleted', 'Old', 'check', '#38BDF8', 'general', 'yes_no', NULL,
                 'daily', '[]', NULL, 1, 1, $ts, $ts, $deletedTs);
            ''');
            raw.execute('PRAGMA user_version = 9;');
          },
        );

        final db = AppDatabase(seedDb);
        final habits = await db.select(db.habits).get();
        expect(habits, hasLength(2));

        final active = habits.firstWhere((Habit h) => h.id == 'h-active');
        expect(active.timeOfDay, TimeOfDayBucket.anytime);
        expect(active.cueText, 'After breakfast');
        expect(active.createdAt.toUtc(), DateTime.utc(2026, 12, 1));
        expect(active.deletedAt, isNull);

        final deleted = habits.firstWhere((Habit h) => h.id == 'h-deleted');
        expect(deleted.timeOfDay, TimeOfDayBucket.anytime);
        expect(deleted.deletedAt?.toUtc(), DateTime.utc(2026, 12, 10));

        await db.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    },
  );

  test(
    'BackupService imports legacy v9 JSON defaulting missing timeOfDay to anytime',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final backup = BackupService(db);

      final v9Json = jsonEncode(<String, Object?>{
        'schemaVersion': 9,
        'exportedAt': '2026-12-20T00:00:00.000Z',
        'habits': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'legacy-h1',
            'name': 'Read',
            'icon': 'read',
            'color': '#38BDF8',
            'category': 'study',
            'type': 'yes_no',
            'scheduleType': 'daily',
            'scheduleDays': <int>[],
            'sortOrder': 0,
            'archived': false,
            'createdAt': '2026-12-01T00:00:00.000Z',
            'updatedAt': '2026-12-01T00:00:00.000Z',
            'deletedAt': null,
          },
        ],
        'habitLogs': <Object?>[],
        'settings': <Object?>[],
      });

      final summary = await backup.importJson(v9Json, mode: ImportMode.replace);
      expect(summary.habitsImported, 1);

      final habits = await db.select(db.habits).get();
      expect(habits.single.id, 'legacy-h1');
      expect(habits.single.timeOfDay, TimeOfDayBucket.anytime);

      // Exported JSON now uses schemaVersion 10 and includes timeOfDay.
      final exported =
          jsonDecode(await backup.exportJson()) as Map<String, Object?>;
      expect(exported['schemaVersion'], 10);
      final exportedHabits = exported['habits'] as List<dynamic>;
      expect(
        (exportedHabits.single as Map<String, Object?>)['timeOfDay'],
        'anytime',
      );

      await db.close();
    },
  );
}
