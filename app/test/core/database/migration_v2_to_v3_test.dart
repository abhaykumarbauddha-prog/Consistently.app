import 'dart:io';

import 'package:consistently/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('migrates seeded v2 database to v3 without data loss', () async {
    final tempDir = await Directory.systemTemp.createTemp('consistently_mig3_');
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
              schedule_type TEXT NOT NULL,
              schedule_days TEXT NOT NULL DEFAULT '[]',
              times_per_week INTEGER NULL,
              reminder_time TEXT NULL,
              why_note TEXT NULL,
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
            INSERT OR IGNORE INTO habits (id, name, icon, color, category, type,
              target_value, schedule_type, schedule_days, sort_order, archived,
              created_at, updated_at)
            VALUES ('h-1', 'Study', 'study', '#34D399', 'study', 'timed', 60,
              'daily', '[]', 0, 0, $ts, $ts);
          ''');
          raw.execute('''
            INSERT OR IGNORE INTO focus_sessions (id, habit_id, started_at,
              planned_seconds, actual_seconds, status, distraction_count,
              local_date, created_at, updated_at)
            VALUES ('f-1', 'h-1', $ts, 1500, 1500, 'completed', 0,
              '2026-12-20', $ts, $ts);
          ''');
          raw.execute('PRAGMA user_version = 2;');
        },
      );

      final db = AppDatabase(seedDb);
      final habits = await db.select(db.habits).get();
      final sessions = await db.select(db.focusSessions).get();
      final goals = await db.select(db.goals).get();
      final links = await db.select(db.goalHabits).get();

      expect(habits.single.id, 'h-1');
      expect(sessions.single.id, 'f-1');
      expect(goals, isEmpty);
      expect(links, isEmpty);

      await db.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
