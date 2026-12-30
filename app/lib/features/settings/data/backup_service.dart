import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../checkin/domain/checkin_models.dart';
import '../../exam/domain/exam_mode_models.dart';
import '../../focus/domain/focus_enums.dart';
import '../../habits/domain/habit_enums.dart';

/// Import conflict strategy for JSON backup restore.
enum ImportMode { merge, replace }

/// Thrown when a backup JSON file fails validation before/during import.
class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Summary returned after a successful JSON import.
class ImportSummary {
  const ImportSummary({
    required this.habitsImported,
    required this.logsImported,
    required this.settingsImported,
    this.focusSessionsImported = 0,
    this.goalsImported = 0,
    this.goalHabitsImported = 0,
    this.hardDaysImported = 0,
    this.milestonesImported = 0,
    this.dailyPrioritiesImported = 0,
    this.eveningCheckinsImported = 0,
    this.examModesImported = 0,
    this.habitPausesImported = 0,
    this.moodLogsImported = 0,
  });

  final int habitsImported;
  final int logsImported;
  final int settingsImported;
  final int focusSessionsImported;
  final int goalsImported;
  final int goalHabitsImported;
  final int hardDaysImported;
  final int milestonesImported;
  final int dailyPrioritiesImported;
  final int eveningCheckinsImported;
  final int examModesImported;
  final int habitPausesImported;
  final int moodLogsImported;
}

/// Versioned JSON backup, flattened CSV export, transactional import, and wipe.
class BackupService {
  BackupService(this._db);

  static const int currentSchemaVersion = 10;

  final AppDatabase _db;

  /// Exports all local tables (including personal `moodLogs`) as versioned JSON.
  Future<String> exportJson({DateTime? now}) async {
    final habits = await _db.select(_db.habits).get();
    final logs = await _db.select(_db.habitLogs).get();
    final settings = await _db.select(_db.settings).get();
    final focusSessions = await _db.select(_db.focusSessions).get();
    final goals = await _db.select(_db.goals).get();
    final goalHabits = await _db.select(_db.goalHabits).get();
    final hardDays = await _db.select(_db.hardDays).get();
    final milestones = await _db.select(_db.habitMilestones).get();
    final priorities = await _db.select(_db.dailyPriorities).get();
    final checkins = await _db.select(_db.eveningCheckins).get();
    final examModes = await _db.select(_db.examModes).get();
    final habitPauses = await _db.select(_db.habitPauses).get();
    final moodLogs = await _db.select(_db.moodLogs).get();

    final payload = <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'habits': habits
          .map(
            (Habit h) => <String, Object?>{
              'id': h.id,
              'name': h.name,
              'icon': h.icon,
              'color': h.color,
              'category': h.category,
              'type': h.type.wireValue,
              'targetValue': h.targetValue,
              'tinyTarget': h.tinyTarget,
              'scheduleType': h.scheduleType.wireValue,
              'scheduleDays': h.scheduleDays,
              'timesPerWeek': h.timesPerWeek,
              'reminderTime': h.reminderTime,
              'whyNote': h.whyNote,
              'cueText': h.cueText,
              'timeOfDay': h.timeOfDay.wireValue,
              'sortOrder': h.sortOrder,
              'archived': h.archived,
              'createdAt': h.createdAt.toUtc().toIso8601String(),
              'updatedAt': h.updatedAt.toUtc().toIso8601String(),
              'deletedAt': h.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'habitLogs': logs
          .map(
            (HabitLog l) => <String, Object?>{
              'id': l.id,
              'habitId': l.habitId,
              'date': l.date,
              'value': l.value,
              'status': l.status.wireValue,
              'tiny': l.tiny,
              'note': l.note,
              'createdAt': l.createdAt.toUtc().toIso8601String(),
              'updatedAt': l.updatedAt.toUtc().toIso8601String(),
              'deletedAt': l.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'settings': settings
          .map(
            (Setting s) => <String, Object?>{
              'key': s.key,
              'value': s.value,
              'createdAt': s.createdAt.toUtc().toIso8601String(),
              'updatedAt': s.updatedAt.toUtc().toIso8601String(),
              'deletedAt': s.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'focusSessions': focusSessions
          .map(
            (FocusSession f) => <String, Object?>{
              'id': f.id,
              'habitId': f.habitId,
              'startedAt': f.startedAt.toUtc().toIso8601String(),
              'plannedSeconds': f.plannedSeconds,
              'actualSeconds': f.actualSeconds,
              'status': f.status.wireValue,
              'distractionCount': f.distractionCount,
              'localDate': f.localDate,
              'createdAt': f.createdAt.toUtc().toIso8601String(),
              'updatedAt': f.updatedAt.toUtc().toIso8601String(),
              'deletedAt': f.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'goals': goals
          .map(
            (Goal g) => <String, Object?>{
              'id': g.id,
              'title': g.title,
              'notes': g.notes,
              'targetDate': g.targetDate,
              'archived': g.archived,
              'completedAt': g.completedAt?.toUtc().toIso8601String(),
              'createdAt': g.createdAt.toUtc().toIso8601String(),
              'updatedAt': g.updatedAt.toUtc().toIso8601String(),
              'deletedAt': g.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'goalHabits': goalHabits
          .map(
            (GoalHabit gh) => <String, Object?>{
              'id': gh.id,
              'goalId': gh.goalId,
              'habitId': gh.habitId,
              'createdAt': gh.createdAt.toUtc().toIso8601String(),
              'updatedAt': gh.updatedAt.toUtc().toIso8601String(),
              'deletedAt': gh.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'hardDays': hardDays
          .map(
            (HardDay hd) => <String, Object?>{
              'id': hd.id,
              'date': hd.date,
              'createdAt': hd.createdAt.toUtc().toIso8601String(),
              'updatedAt': hd.updatedAt.toUtc().toIso8601String(),
              'deletedAt': hd.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'habitMilestones': milestones
          .map(
            (HabitMilestone m) => <String, Object?>{
              'id': m.id,
              'habitId': m.habitId,
              'threshold': m.threshold,
              'rewardText': m.rewardText,
              'reachedOn': m.reachedOn,
              'createdAt': m.createdAt.toUtc().toIso8601String(),
              'updatedAt': m.updatedAt.toUtc().toIso8601String(),
              'deletedAt': m.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'dailyPriorities': priorities
          .map(
            (DailyPriority p) => <String, Object?>{
              'id': p.id,
              'date': p.date,
              'title': p.title,
              'done': p.done,
              'sortOrder': p.sortOrder,
              'createdAt': p.createdAt.toUtc().toIso8601String(),
              'updatedAt': p.updatedAt.toUtc().toIso8601String(),
              'deletedAt': p.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'eveningCheckins': checkins
          .map(
            (EveningCheckin c) => <String, Object?>{
              'id': c.id,
              'date': c.date,
              'blocker': c.blocker?.wireValue,
              'note': c.note,
              'createdAt': c.createdAt.toUtc().toIso8601String(),
              'updatedAt': c.updatedAt.toUtc().toIso8601String(),
              'deletedAt': c.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'examModes': examModes
          .map(
            (ExamMode em) => <String, Object?>{
              'id': em.id,
              'name': em.name,
              'examDate': em.examDate,
              'startDate': em.startDate,
              'status': em.status.wireValue,
              'createdAt': em.createdAt.toUtc().toIso8601String(),
              'updatedAt': em.updatedAt.toUtc().toIso8601String(),
              'deletedAt': em.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'habitPauses': habitPauses
          .map(
            (HabitPause hp) => <String, Object?>{
              'id': hp.id,
              'habitId': hp.habitId,
              'examModeId': hp.examModeId,
              'startDate': hp.startDate,
              'endDate': hp.endDate,
              'createdAt': hp.createdAt.toUtc().toIso8601String(),
              'updatedAt': hp.updatedAt.toUtc().toIso8601String(),
              'deletedAt': hp.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'moodLogs': moodLogs
          .map(
            (MoodLog ml) => <String, Object?>{
              'id': ml.id,
              'date': ml.date,
              'mood': ml.mood,
              'energy': ml.energy,
              'createdAt': ml.createdAt.toUtc().toIso8601String(),
              'updatedAt': ml.updatedAt.toUtc().toIso8601String(),
              'deletedAt': ml.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Exports `habit_logs` flattened with habit names in RFC-4180 CSV format.
  Future<String> exportCsv() async {
    final habits = await _db.select(_db.habits).get();
    final logs = await _db.select(_db.habitLogs).get();
    final habitNames = <String, String>{for (final h in habits) h.id: h.name};

    final buffer = StringBuffer()
      ..writeln(
        'habit_id,habit_name,date,status,value,note,created_at,updated_at,deleted_at',
      );

    for (final log in logs) {
      final row = <String>[
        log.habitId,
        habitNames[log.habitId] ?? '',
        log.date,
        log.status.wireValue,
        log.value?.toString() ?? '',
        log.note ?? '',
        log.createdAt.toUtc().toIso8601String(),
        log.updatedAt.toUtc().toIso8601String(),
        log.deletedAt?.toUtc().toIso8601String() ?? '',
      ];
      buffer.writeln(row.map(_escapeCsvField).join(','));
    }

    return buffer.toString();
  }

  /// Validates and imports a JSON backup inside a single SQLite transaction.
  ///
  /// Any error rolls back the entire import so no partial data is written.
  Future<ImportSummary> importJson(
    String rawJson, {
    required ImportMode mode,
  }) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const BackupValidationException('Backup file is not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupValidationException(
        'Backup root must be a JSON object.',
      );
    }

    final version = decoded['schemaVersion'];
    if (version is! int || version < 1 || version > currentSchemaVersion) {
      throw BackupValidationException(
        'Unsupported backup schema version: $version (expected 1..$currentSchemaVersion).',
      );
    }

    final rawHabits = decoded['habits'];
    final rawLogs = decoded['habitLogs'];
    final rawSettings = decoded['settings'];
    final rawFocusSessions = decoded['focusSessions'];
    final rawGoals = decoded['goals'];
    final rawGoalHabits = decoded['goalHabits'];
    final rawHardDays = decoded['hardDays'];
    final rawMilestones = decoded['habitMilestones'];
    final rawPriorities = decoded['dailyPriorities'];
    final rawCheckins = decoded['eveningCheckins'];
    final rawExamModes = decoded['examModes'];
    final rawHabitPauses = decoded['habitPauses'];
    final rawMoodLogs = decoded['moodLogs'];

    if (rawHabits is! List<dynamic> ||
        rawLogs is! List<dynamic> ||
        rawSettings is! List<dynamic>) {
      throw const BackupValidationException(
        'Backup must contain habits, habitLogs, and settings arrays.',
      );
    }
    if (rawFocusSessions != null && rawFocusSessions is! List<dynamic>) {
      throw const BackupValidationException(
        'focusSessions must be an array when present.',
      );
    }
    if (rawGoals != null && rawGoals is! List<dynamic>) {
      throw const BackupValidationException(
        'goals must be an array when present.',
      );
    }
    if (rawGoalHabits != null && rawGoalHabits is! List<dynamic>) {
      throw const BackupValidationException(
        'goalHabits must be an array when present.',
      );
    }
    if (rawHardDays != null && rawHardDays is! List<dynamic>) {
      throw const BackupValidationException(
        'hardDays must be an array when present.',
      );
    }
    if (rawMilestones != null && rawMilestones is! List<dynamic>) {
      throw const BackupValidationException(
        'habitMilestones must be an array when present.',
      );
    }
    if (rawPriorities != null && rawPriorities is! List<dynamic>) {
      throw const BackupValidationException(
        'dailyPriorities must be an array when present.',
      );
    }
    if (rawCheckins != null && rawCheckins is! List<dynamic>) {
      throw const BackupValidationException(
        'eveningCheckins must be an array when present.',
      );
    }
    if (rawExamModes != null && rawExamModes is! List<dynamic>) {
      throw const BackupValidationException(
        'examModes must be an array when present.',
      );
    }
    if (rawHabitPauses != null && rawHabitPauses is! List<dynamic>) {
      throw const BackupValidationException(
        'habitPauses must be an array when present.',
      );
    }
    if (rawMoodLogs != null && rawMoodLogs is! List<dynamic>) {
      throw const BackupValidationException(
        'moodLogs must be an array when present.',
      );
    }
    final focusList = rawFocusSessions is List<dynamic>
        ? rawFocusSessions
        : const <dynamic>[];
    final goalsList = rawGoals is List<dynamic> ? rawGoals : const <dynamic>[];
    final goalHabitsList = rawGoalHabits is List<dynamic>
        ? rawGoalHabits
        : const <dynamic>[];
    final hardDaysList = rawHardDays is List<dynamic>
        ? rawHardDays
        : const <dynamic>[];
    final milestonesList = rawMilestones is List<dynamic>
        ? rawMilestones
        : const <dynamic>[];
    final prioritiesList = rawPriorities is List<dynamic>
        ? rawPriorities
        : const <dynamic>[];
    final checkinsList = rawCheckins is List<dynamic>
        ? rawCheckins
        : const <dynamic>[];
    final examModesList = rawExamModes is List<dynamic>
        ? rawExamModes
        : const <dynamic>[];
    final habitPausesList = rawHabitPauses is List<dynamic>
        ? rawHabitPauses
        : const <dynamic>[];
    final moodLogsList = rawMoodLogs is List<dynamic>
        ? rawMoodLogs
        : const <dynamic>[];

    return _db.transaction(() async {
      if (mode == ImportMode.replace) {
        await _db.delete(_db.moodLogs).go();
        await _db.delete(_db.habitPauses).go();
        await _db.delete(_db.examModes).go();
        await _db.delete(_db.eveningCheckins).go();
        await _db.delete(_db.dailyPriorities).go();
        await _db.delete(_db.habitMilestones).go();
        await _db.delete(_db.hardDays).go();
        await _db.delete(_db.goalHabits).go();
        await _db.delete(_db.goals).go();
        await _db.delete(_db.focusSessions).go();
        await _db.delete(_db.habitLogs).go();
        await _db.delete(_db.habits).go();
        await _db.delete(_db.settings).go();
      }

      for (final raw in rawHabits) {
        final m = _requireMap(raw, 'habit');
        final type = HabitType.fromWire(_requireString(m, 'type'));
        final scheduleType = ScheduleType.fromWire(
          _requireString(m, 'scheduleType'),
        );
        final rawDays = m['scheduleDays'];
        final days = rawDays is List<dynamic>
            ? rawDays.map((dynamic d) => d as int).toList(growable: false)
            : const <int>[];

        await _db
            .into(_db.habits)
            .insertOnConflictUpdate(
              HabitsCompanion.insert(
                id: _requireString(m, 'id'),
                name: _requireString(m, 'name'),
                icon: _requireString(m, 'icon'),
                color: _requireString(m, 'color'),
                category: Value<String>(m['category'] as String? ?? 'general'),
                type: type,
                targetValue: Value<int?>(m['targetValue'] as int?),
                tinyTarget: Value<int?>(m['tinyTarget'] as int?),
                scheduleType: scheduleType,
                scheduleDays: Value<List<int>>(days),
                timesPerWeek: Value<int?>(m['timesPerWeek'] as int?),
                reminderTime: Value<String?>(m['reminderTime'] as String?),
                whyNote: Value<String?>(m['whyNote'] as String?),
                cueText: Value<String?>(m['cueText'] as String?),
                timeOfDay: Value<TimeOfDayBucket>(
                  TimeOfDayBucket.fromWire(m['timeOfDay'] as String?),
                ),
                sortOrder: Value<int>(m['sortOrder'] as int? ?? 0),
                archived: Value<bool>(m['archived'] as bool? ?? false),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in rawLogs) {
        final m = _requireMap(raw, 'habitLog');
        final status = HabitLogStatus.fromWire(_requireString(m, 'status'));
        await _db
            .into(_db.habitLogs)
            .insertOnConflictUpdate(
              HabitLogsCompanion.insert(
                id: _requireString(m, 'id'),
                habitId: _requireString(m, 'habitId'),
                date: _requireString(m, 'date'),
                value: Value<int?>(m['value'] as int?),
                status: status,
                tiny: Value<bool>(m['tiny'] as bool? ?? false),
                note: Value<String?>(m['note'] as String?),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in rawSettings) {
        final m = _requireMap(raw, 'setting');
        await _db
            .into(_db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: _requireString(m, 'key'),
                value: _requireString(m, 'value'),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in focusList) {
        final m = _requireMap(raw, 'focusSession');
        final status = FocusSessionStatus.fromWire(_requireString(m, 'status'));
        await _db
            .into(_db.focusSessions)
            .insertOnConflictUpdate(
              FocusSessionsCompanion.insert(
                id: _requireString(m, 'id'),
                habitId: Value<String?>(m['habitId'] as String?),
                startedAt: _requireDateTime(m, 'startedAt'),
                plannedSeconds: m['plannedSeconds'] as int,
                actualSeconds: Value<int?>(m['actualSeconds'] as int?),
                status: status,
                distractionCount: Value<int>(
                  m['distractionCount'] as int? ?? 0,
                ),
                localDate: _requireString(m, 'localDate'),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in goalsList) {
        final m = _requireMap(raw, 'goal');
        await _db
            .into(_db.goals)
            .insertOnConflictUpdate(
              GoalsCompanion.insert(
                id: _requireString(m, 'id'),
                title: _requireString(m, 'title'),
                notes: Value<String?>(m['notes'] as String?),
                targetDate: _requireString(m, 'targetDate'),
                archived: Value<bool>(m['archived'] as bool? ?? false),
                completedAt: Value<DateTime?>(
                  _optionalDateTime(m, 'completedAt'),
                ),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in goalHabitsList) {
        final m = _requireMap(raw, 'goalHabit');
        await _db
            .into(_db.goalHabits)
            .insertOnConflictUpdate(
              GoalHabitsCompanion.insert(
                id: _requireString(m, 'id'),
                goalId: _requireString(m, 'goalId'),
                habitId: _requireString(m, 'habitId'),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in hardDaysList) {
        final m = _requireMap(raw, 'hardDay');
        await _db
            .into(_db.hardDays)
            .insertOnConflictUpdate(
              HardDaysCompanion.insert(
                id: _requireString(m, 'id'),
                date: _requireString(m, 'date'),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      // Imported milestones are stored silently (no celebration triggered).
      for (final raw in milestonesList) {
        final m = _requireMap(raw, 'habitMilestone');
        await _db
            .into(_db.habitMilestones)
            .insertOnConflictUpdate(
              HabitMilestonesCompanion.insert(
                id: _requireString(m, 'id'),
                habitId: _requireString(m, 'habitId'),
                threshold: m['threshold'] as int,
                rewardText: Value<String?>(m['rewardText'] as String?),
                reachedOn: Value<String?>(m['reachedOn'] as String?),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in prioritiesList) {
        final m = _requireMap(raw, 'dailyPriority');
        await _db
            .into(_db.dailyPriorities)
            .insertOnConflictUpdate(
              DailyPrioritiesCompanion.insert(
                id: _requireString(m, 'id'),
                date: _requireString(m, 'date'),
                title: _requireString(m, 'title'),
                done: Value<bool>(m['done'] as bool? ?? false),
                sortOrder: Value<int>(m['sortOrder'] as int? ?? 0),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in checkinsList) {
        final m = _requireMap(raw, 'eveningCheckin');
        final rawBlocker = m['blocker'] as String?;
        await _db
            .into(_db.eveningCheckins)
            .insertOnConflictUpdate(
              EveningCheckinsCompanion.insert(
                id: _requireString(m, 'id'),
                date: _requireString(m, 'date'),
                blocker: Value<CheckinBlocker?>(
                  rawBlocker == null
                      ? null
                      : CheckinBlocker.fromWire(rawBlocker),
                ),
                note: Value<String?>(m['note'] as String?),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in examModesList) {
        final m = _requireMap(raw, 'examMode');
        await _db
            .into(_db.examModes)
            .insertOnConflictUpdate(
              ExamModesCompanion.insert(
                id: _requireString(m, 'id'),
                name: _requireString(m, 'name'),
                examDate: _requireString(m, 'examDate'),
                startDate: _requireString(m, 'startDate'),
                status: ExamModeStatus.fromWire(_requireString(m, 'status')),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in habitPausesList) {
        final m = _requireMap(raw, 'habitPause');
        await _db
            .into(_db.habitPauses)
            .insertOnConflictUpdate(
              HabitPausesCompanion.insert(
                id: _requireString(m, 'id'),
                habitId: _requireString(m, 'habitId'),
                examModeId: _requireString(m, 'examModeId'),
                startDate: _requireString(m, 'startDate'),
                endDate: _requireString(m, 'endDate'),
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      for (final raw in moodLogsList) {
        final m = _requireMap(raw, 'moodLog');
        await _db
            .into(_db.moodLogs)
            .insertOnConflictUpdate(
              MoodLogsCompanion.insert(
                id: _requireString(m, 'id'),
                date: _requireString(m, 'date'),
                mood: m['mood'] as int,
                energy: m['energy'] as int,
                createdAt: _requireDateTime(m, 'createdAt'),
                updatedAt: _requireDateTime(m, 'updatedAt'),
                deletedAt: Value<DateTime?>(_optionalDateTime(m, 'deletedAt')),
              ),
            );
      }

      return ImportSummary(
        habitsImported: rawHabits.length,
        logsImported: rawLogs.length,
        settingsImported: rawSettings.length,
        focusSessionsImported: focusList.length,
        goalsImported: goalsList.length,
        goalHabitsImported: goalHabitsList.length,
        hardDaysImported: hardDaysList.length,
        milestonesImported: milestonesList.length,
        dailyPrioritiesImported: prioritiesList.length,
        eveningCheckinsImported: checkinsList.length,
        examModesImported: examModesList.length,
        habitPausesImported: habitPausesList.length,
        moodLogsImported: moodLogsList.length,
      );
    });
  }

  /// Permanently deletes all local data across all tables.
  Future<void> deleteAllData() {
    return _db.transaction(() async {
      await _db.delete(_db.moodLogs).go();
      await _db.delete(_db.habitPauses).go();
      await _db.delete(_db.examModes).go();
      await _db.delete(_db.eveningCheckins).go();
      await _db.delete(_db.dailyPriorities).go();
      await _db.delete(_db.habitMilestones).go();
      await _db.delete(_db.hardDays).go();
      await _db.delete(_db.goalHabits).go();
      await _db.delete(_db.goals).go();
      await _db.delete(_db.focusSessions).go();
      await _db.delete(_db.habitLogs).go();
      await _db.delete(_db.habits).go();
      await _db.delete(_db.settings).go();
    });
  }

  static String _escapeCsvField(String field) {
    if (field.contains(',') ||
        field.contains('"') ||
        field.contains('\n') ||
        field.contains('\r')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  static Map<String, dynamic> _requireMap(Object? raw, String label) {
    if (raw is! Map<String, dynamic>) {
      throw BackupValidationException('Invalid $label entry in backup.');
    }
    return raw;
  }

  static String _requireString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.isEmpty) {
      throw BackupValidationException('Missing or invalid field: $key.');
    }
    return value;
  }

  static DateTime _requireDateTime(Map<String, dynamic> map, String key) {
    final raw = _requireString(map, key);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw BackupValidationException('Invalid timestamp for field: $key.');
    }
    return parsed.toUtc();
  }

  static DateTime? _optionalDateTime(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw == null) return null;
    if (raw is! String) {
      throw BackupValidationException('Invalid timestamp for field: $key.');
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw BackupValidationException('Invalid timestamp for field: $key.');
    }
    return parsed.toUtc();
  }
}
