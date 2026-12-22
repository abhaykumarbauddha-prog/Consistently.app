import 'dart:io';

import 'package:consistently/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('migrates seeded v3 database to v4 without data loss', () async {
    final tempDir = await Directory.systemTemp.createTemp('consistently_mig4_');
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
            INSERT OR IGNORE INTO habits (id, name, icon, color, category, type,
              target_value, schedule_type, schedule_days, sort_order, archived,
              created_at, updated_at)
            VALUES ('h-1', 'Code', 'code', '#34D399', 'coding', 'timed', 60,
              'daily', '[]', 0, 0, $ts, $ts);
          ''');
          raw.execute('''
            INSERT OR IGNORE INTO habit_logs (id, habit_id, date, value, status,
              note, created_at, updated_at)
            VALUES ('l-1', 'h-1', '2026-12-20', 60, 'done', 'Kept', $ts, $ts);
          ''');
          raw.execute('PRAGMA user_version = 3;');
        },
      );

      final db = AppDatabase(seedDb);
      final habits = await db.select(db.habits).get();
      final logs = await db.select(db.habitLogs).get();
      final hardDays = await db.select(db.hardDays).get();

      expect(habits.single.id, 'h-1');
      expect(habits.single.tinyTarget, isNull);
      expect(logs.single.note, 'Kept');
      expect(logs.single.tiny, isFalse);
      expect(hardDays, isEmpty);

      await db.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
