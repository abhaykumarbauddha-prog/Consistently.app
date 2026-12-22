import 'dart:io';

import 'package:consistently/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('migrates seeded v8 database to v9 without data loss', () async {
    final tempDir = await Directory.systemTemp.createTemp('consistently_mig9_');
    final dbFile = File('${tempDir.path}/test.sqlite');

    try {
      final ts = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch ~/ 1000;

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
            INSERT OR IGNORE INTO habits (id, name, icon, color, category, type,
              target_value, schedule_type, schedule_days, cue_text, sort_order,
              archived, created_at, updated_at)
            VALUES ('h-1', 'Code', 'code', '#34D399', 'coding', 'yes_no', NULL,
              'daily', '[]', 'After dinner', 0, 0, $ts, $ts);
          ''');
          raw.execute('PRAGMA user_version = 8;');
        },
      );

      final db = AppDatabase(seedDb);
      final habits = await db.select(db.habits).get();
      final moodLogs = await db.select(db.moodLogs).get();

      expect(habits.single.cueText, 'After dinner');
      expect(moodLogs, isEmpty);

      await db.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
