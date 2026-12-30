import 'dart:convert';

import 'package:drift/drift.dart';

import '../../features/checkin/domain/checkin_models.dart';
import '../../features/exam/domain/exam_mode_models.dart';
import '../../features/focus/domain/focus_enums.dart';
import '../../features/habits/domain/habit_enums.dart';

/// Maps a list of weekday numbers (1 = Monday .. 7 = Sunday) to JSON text.
class WeekdayListConverter extends TypeConverter<List<int>, String> {
  const WeekdayListConverter();

  @override
  List<int> fromSql(String fromDb) {
    if (fromDb.isEmpty) return const <int>[];
    final decoded = jsonDecode(fromDb);
    if (decoded is! List<dynamic>) {
      throw FormatException('Expected JSON array for schedule_days: $fromDb');
    }
    final days = decoded
        .map((dynamic e) {
          if (e is! int || e < 1 || e > 7) {
            throw FormatException(
              'Invalid weekday number in schedule_days: $e',
            );
          }
          return e;
        })
        .toList(growable: false);
    return days;
  }

  @override
  String toSql(List<int> value) {
    for (final day in value) {
      if (day < 1 || day > 7) {
        throw ArgumentError.value(
          day,
          'value',
          'Weekday numbers must be between 1 (Monday) and 7 (Sunday).',
        );
      }
    }
    return jsonEncode(value);
  }
}

class HabitTypeConverter extends TypeConverter<HabitType, String> {
  const HabitTypeConverter();

  @override
  HabitType fromSql(String fromDb) => HabitType.fromWire(fromDb);

  @override
  String toSql(HabitType value) => value.wireValue;
}

class ScheduleTypeConverter extends TypeConverter<ScheduleType, String> {
  const ScheduleTypeConverter();

  @override
  ScheduleType fromSql(String fromDb) => ScheduleType.fromWire(fromDb);

  @override
  String toSql(ScheduleType value) => value.wireValue;
}

class HabitLogStatusConverter extends TypeConverter<HabitLogStatus, String> {
  const HabitLogStatusConverter();

  @override
  HabitLogStatus fromSql(String fromDb) => HabitLogStatus.fromWire(fromDb);

  @override
  String toSql(HabitLogStatus value) => value.wireValue;
}

class TimeOfDayBucketConverter extends TypeConverter<TimeOfDayBucket, String> {
  const TimeOfDayBucketConverter();

  @override
  TimeOfDayBucket fromSql(String fromDb) => TimeOfDayBucket.fromWire(fromDb);

  @override
  String toSql(TimeOfDayBucket value) => value.wireValue;
}

class FocusSessionStatusConverter
    extends TypeConverter<FocusSessionStatus, String> {
  const FocusSessionStatusConverter();

  @override
  FocusSessionStatus fromSql(String fromDb) =>
      FocusSessionStatus.fromWire(fromDb);

  @override
  String toSql(FocusSessionStatus value) => value.wireValue;
}

class CheckinBlockerConverter extends TypeConverter<CheckinBlocker, String> {
  const CheckinBlockerConverter();

  @override
  CheckinBlocker fromSql(String fromDb) => CheckinBlocker.fromWire(fromDb);

  @override
  String toSql(CheckinBlocker value) => value.wireValue;
}

class ExamModeStatusConverter extends TypeConverter<ExamModeStatus, String> {
  const ExamModeStatusConverter();

  @override
  ExamModeStatus fromSql(String fromDb) => ExamModeStatus.fromWire(fromDb);

  @override
  String toSql(ExamModeStatus value) => value.wireValue;
}
