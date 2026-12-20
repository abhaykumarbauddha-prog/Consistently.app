import 'package:drift/drift.dart';

import 'converters.dart';

/// Core habits table. Primary keys are client-generated UUID strings.
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  TextColumn get category => text().withDefault(const Constant('general'))();
  TextColumn get type => text().map(const HabitTypeConverter())();
  IntColumn get targetValue => integer().nullable()();
  TextColumn get scheduleType => text().map(const ScheduleTypeConverter())();
  TextColumn get scheduleDays => text()
      .map(const WeekdayListConverter())
      .withDefault(const Constant('[]'))();
  IntColumn get timesPerWeek => integer().nullable()();

  /// Local time stored as "HH:mm", or null if no reminder is set.
  TextColumn get reminderTime => text().nullable()();
  TextColumn get whyNote => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Daily habit logs.
///
/// Each log's [date] is a local calendar day formatted as "YYYY-MM-DD" to
/// avoid timezone drift across days and travel.
class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  IntColumn get value => integer().nullable()();
  TextColumn get status => text().map(const HabitLogStatusConverter())();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{habitId, date},
  ];
}

/// Key/value local settings table with sync/soft-delete timestamps.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
