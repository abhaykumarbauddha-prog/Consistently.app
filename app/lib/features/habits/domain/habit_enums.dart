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

/// Optional time-of-day bucket for grouping habits on Today.
enum TimeOfDayBucket {
  morning('morning'),
  afternoon('afternoon'),
  evening('evening'),
  anytime('anytime');

  const TimeOfDayBucket(this.wireValue);

  final String wireValue;

  static TimeOfDayBucket fromWire(String? value) {
    if (value == null || value.isEmpty) return TimeOfDayBucket.anytime;
    return TimeOfDayBucket.values.firstWhere(
      (TimeOfDayBucket bucket) => bucket.wireValue == value,
      orElse: () => TimeOfDayBucket.anytime,
    );
  }
}
