/// Habit tracking mode stored in SQLite as explicit wire strings.
enum HabitType {
  yesNo('yes_no'),
  count('count'),
  timed('timed');

  const HabitType(this.wireValue);

  final String wireValue;

  static HabitType fromWire(String value) {
    return HabitType.values.firstWhere(
      (HabitType type) => type.wireValue == value,
      orElse: () => throw FormatException('Unknown HabitType: $value'),
    );
  }
}

/// Habit scheduling rule stored in SQLite as explicit wire strings.
enum ScheduleType {
  daily('daily'),
  weekdays('weekdays'),
  timesPerWeek('times_per_week');

  const ScheduleType(this.wireValue);

  final String wireValue;

  static ScheduleType fromWire(String value) {
    return ScheduleType.values.firstWhere(
      (ScheduleType type) => type.wireValue == value,
      orElse: () => throw FormatException('Unknown ScheduleType: $value'),
    );
  }
}

/// Daily log status stored in SQLite as explicit wire strings.
enum HabitLogStatus {
  done('done'),
  skipped('skipped'),
  frozen('frozen');

  const HabitLogStatus(this.wireValue);

  final String wireValue;

  static HabitLogStatus fromWire(String value) {
    return HabitLogStatus.values.firstWhere(
      (HabitLogStatus status) => status.wireValue == value,
      orElse: () => throw FormatException('Unknown HabitLogStatus: $value'),
    );
  }
}
