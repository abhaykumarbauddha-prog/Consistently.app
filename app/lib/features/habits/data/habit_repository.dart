import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/habit_enums.dart';

/// Input payload for creating a habit row with a client-generated UUID.
class NewHabitInput {
  const NewHabitInput({
    required this.name,
    required this.icon,
    required this.color,
    this.category = 'general',
    required this.type,
    this.targetValue,
    this.tinyTarget,
    required this.scheduleType,
    this.scheduleDays = const <int>[],
    this.timesPerWeek,
    this.reminderTime,
    this.whyNote,
    this.cueText,
    this.timeOfDay = TimeOfDayBucket.anytime,
    this.sortOrder = 0,
  });

  final String name;
  final String icon;
  final String color;
  final String category;
  final HabitType type;
  final int? targetValue;
  final int? tinyTarget;
  final ScheduleType scheduleType;
  final List<int> scheduleDays;
  final int? timesPerWeek;
  final String? reminderTime;
  final String? whyNote;
  final String? cueText;
  final TimeOfDayBucket timeOfDay;
  final int sortOrder;
}

/// Data-access contract for habits.
abstract interface class HabitRepository {
  Future<Habit> create(NewHabitInput input, {DateTime? now});

  Future<void> update(Habit habit, {DateTime? now});

  Future<void> archive(String id, {required bool archived, DateTime? now});

  Future<void> softDelete(String id, {DateTime? now});

  Future<void> reorder(List<String> orderedIds, {DateTime? now});

  Stream<List<Habit>> watchAll({bool includeArchived = false});

  Future<Habit?> getById(String id);
}

class DriftHabitRepository implements HabitRepository {
  DriftHabitRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<Habit> create(NewHabitInput input, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    final id = _uuid.v4();

    final companion = HabitsCompanion.insert(
      id: id,
      name: input.name,
      icon: input.icon,
      color: input.color,
      category: Value<String>(input.category),
      type: input.type,
      targetValue: Value<int?>(input.targetValue),
      tinyTarget: Value<int?>(input.tinyTarget),
      scheduleType: input.scheduleType,
      scheduleDays: Value<List<int>>(input.scheduleDays),
      timesPerWeek: Value<int?>(input.timesPerWeek),
      reminderTime: Value<String?>(input.reminderTime),
      whyNote: Value<String?>(input.whyNote),
      cueText: Value<String?>(input.cueText),
      timeOfDay: Value<TimeOfDayBucket>(input.timeOfDay),
      sortOrder: Value<int>(input.sortOrder),
      archived: const Value<bool>(false),
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    await _db.into(_db.habits).insert(companion);
    return (await getById(id))!;
  }

  @override
  Future<void> update(Habit habit, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.habits,
    )..where(($HabitsTable t) => t.id.equals(habit.id))).write(
      HabitsCompanion(
        name: Value<String>(habit.name),
        icon: Value<String>(habit.icon),
        color: Value<String>(habit.color),
        category: Value<String>(habit.category),
        type: Value<HabitType>(habit.type),
        targetValue: Value<int?>(habit.targetValue),
        tinyTarget: Value<int?>(habit.tinyTarget),
        scheduleType: Value<ScheduleType>(habit.scheduleType),
        scheduleDays: Value<List<int>>(habit.scheduleDays),
        timesPerWeek: Value<int?>(habit.timesPerWeek),
        reminderTime: Value<String?>(habit.reminderTime),
        whyNote: Value<String?>(habit.whyNote),
        cueText: Value<String?>(habit.cueText),
        timeOfDay: Value<TimeOfDayBucket>(habit.timeOfDay),
        sortOrder: Value<int>(habit.sortOrder),
        archived: Value<bool>(habit.archived),
        updatedAt: Value<DateTime>(timestamp),
      ),
    );
  }

  @override
  Future<void> archive(
    String id, {
    required bool archived,
    DateTime? now,
  }) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.habits,
    )..where(($HabitsTable t) => t.id.equals(id))).write(
      HabitsCompanion(
        archived: Value<bool>(archived),
        updatedAt: Value<DateTime>(timestamp),
      ),
    );
  }

  @override
  Future<void> softDelete(String id, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    await (_db.update(
      _db.habits,
    )..where(($HabitsTable t) => t.id.equals(id))).write(
      HabitsCompanion(
        deletedAt: Value<DateTime?>(timestamp),
        updatedAt: Value<DateTime>(timestamp),
      ),
    );
  }

  @override
  Future<void> reorder(List<String> orderedIds, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(
          _db.habits,
        )..where(($HabitsTable t) => t.id.equals(orderedIds[i]))).write(
          HabitsCompanion(
            sortOrder: Value<int>(i),
            updatedAt: Value<DateTime>(timestamp),
          ),
        );
      }
    });
  }

  @override
  Stream<List<Habit>> watchAll({bool includeArchived = false}) {
    final query = _db.select(_db.habits)
      ..where(($HabitsTable t) {
        final notDeleted = t.deletedAt.isNull();
        if (includeArchived) return notDeleted;
        return notDeleted & t.archived.equals(false);
      })
      ..orderBy(<OrderClauseGenerator<$HabitsTable>>[
        ($HabitsTable t) => OrderingTerm.asc(t.sortOrder),
        ($HabitsTable t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch();
  }

  @override
  Future<Habit?> getById(String id) {
    final query = _db.select(_db.habits)
      ..where(($HabitsTable t) => t.id.equals(id) & t.deletedAt.isNull());
    return query.getSingleOrNull();
  }
}
