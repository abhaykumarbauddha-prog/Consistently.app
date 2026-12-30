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

  /// Optional custom reduced target used on Hard Days (count & timed only).
  IntColumn get tinyTarget => integer().nullable()();
  TextColumn get scheduleType => text().map(const ScheduleTypeConverter())();
  TextColumn get scheduleDays => text()
      .map(const WeekdayListConverter())
      .withDefault(const Constant('[]'))();
  IntColumn get timesPerWeek => integer().nullable()();

  /// Local time stored as "HH:mm", or null if no reminder is set.
  TextColumn get reminderTime => text().nullable()();
  TextColumn get whyNote => text().nullable()();

  /// Optional implementation-intention cue (max 80 chars, e.g. "After dinner, at my desk").
  TextColumn get cueText => text().nullable()();

  /// Optional time-of-day bucket for grouping habits on Today (defaults to 'anytime').
  TextColumn get timeOfDay => text()
      .map(const TimeOfDayBucketConverter())
      .withDefault(const Constant('anytime'))();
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

  /// True when completed via the reduced Hard Day target (never hidden).
  BoolColumn get tiny => boolean().withDefault(const Constant(false))();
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

/// Focus sessions (Pomodoro) optionally linked to a timed habit.
///
/// Always carries UUID PK, `created_at`, `updated_at`, and nullable
/// `deleted_at` so future cloud sync stays compatible.
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().nullable().references(Habits, #id)();

  /// UTC timestamp when the session started.
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get plannedSeconds => integer()();
  IntColumn get actualSeconds => integer().nullable()();
  TextColumn get status => text().map(const FocusSessionStatusConverter())();
  IntColumn get distractionCount => integer().withDefault(const Constant(0))();

  /// Local calendar day (`"YYYY-MM-DD"`) when the session started.
  TextColumn get localDate => text().withLength(min: 10, max: 10)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Goals with deadline countdown (Phase 14).
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 60)();
  TextColumn get notes => text().nullable()();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get targetDate => text().withLength(min: 10, max: 10)();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Join table linking goals and habits.
///
/// Uniqueness on non-deleted `(goal_id, habit_id)` is enforced via a partial
/// SQLite unique index created in `AppDatabase.migration`.
class GoalHabits extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get habitId => text().references(Habits, #id)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Hard Day opt-in dates (Phase 15, max 4 per calendar month).
///
/// Uniqueness on non-deleted `date` is enforced via partial SQLite unique index
/// `idx_hard_days_active_date`.
class HardDays extends Table {
  TextColumn get id => text()();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Streak milestones and self-set rewards per habit (Phase 16).
///
/// Rows are created lazily. Uniqueness on non-deleted `(habit_id, threshold)`
/// is enforced via partial SQLite unique index
/// `idx_habit_milestones_active_unique`.
class HabitMilestones extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();
  IntColumn get threshold => integer()();
  TextColumn get rewardText => text().nullable()();

  /// Local calendar day `"YYYY-MM-DD"` when first reached, or null.
  TextColumn get reachedOn => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Daily Top 3 priorities (Phase 17). Max 3 non-deleted per date enforced in
/// the repository. Completely separate from habits and streaks.
class DailyPriorities extends Table {
  TextColumn get id => text()();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Evening check-in per local day (Phase 17). Uniqueness on non-deleted `date`
/// is enforced via partial SQLite unique index
/// `idx_evening_checkins_active_date`.
class EveningCheckins extends Table {
  TextColumn get id => text()();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  TextColumn get blocker =>
      text().map(const CheckinBlockerConverter()).nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Exam Mode windows (Phase 18). At most one active row at a time.
class ExamModes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();

  /// Inclusive end date `"YYYY-MM-DD"`.
  TextColumn get examDate => text().withLength(min: 10, max: 10)();

  /// Inclusive start date `"YYYY-MM-DD"`.
  TextColumn get startDate => text().withLength(min: 10, max: 10)();
  TextColumn get status => text().map(const ExamModeStatusConverter())();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Per-habit pause ranges tied to an Exam Mode window (Phase 18).
class HabitPauses extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get examModeId => text().references(ExamModes, #id)();
  TextColumn get startDate => text().withLength(min: 10, max: 10)();
  TextColumn get endDate => text().withLength(min: 10, max: 10)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// On-device-only mood & energy check-in logs (Phase 20).
///
/// Uniqueness on non-deleted `date` is enforced via partial SQLite unique index
/// `idx_mood_logs_active_date`. Never sent to any server or AI feature.
class MoodLogs extends Table {
  TextColumn get id => text()();

  /// Local calendar day in "YYYY-MM-DD" format.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  IntColumn get mood => integer()();
  IntColumn get energy => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
