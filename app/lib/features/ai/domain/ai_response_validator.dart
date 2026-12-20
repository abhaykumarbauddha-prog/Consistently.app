import '../../habits/domain/habit_enums.dart';
import '../../reminders/domain/reminder_planner.dart';
import 'ai_models.dart';

/// Strict client-side schema validator for all AI backend responses.
abstract final class AiResponseValidator {
  static AiHabitDraft validateHabitDraft(Map<String, dynamic> raw) {
    final name = raw['name'];
    if (name is! String || name.trim().isEmpty || name.trim().length > 40) {
      throw const AiValidationException('Invalid habit name from AI response.');
    }

    final rawType = raw['type'];
    if (rawType is! String) {
      throw const AiValidationException('Missing habit type from AI response.');
    }
    final HabitType type;
    try {
      type = HabitType.fromWire(rawType);
    } on FormatException {
      throw AiValidationException('Unsupported habit type: $rawType');
    }

    final rawTarget = raw['targetValue'];
    int? targetValue;
    if (type == HabitType.yesNo) {
      if (rawTarget != null) {
        throw const AiValidationException(
          'yes_no habit must have null targetValue.',
        );
      }
    } else {
      if (rawTarget is! int || rawTarget < 1 || rawTarget > 1440) {
        throw const AiValidationException(
          'targetValue must be an integer between 1 and 1440.',
        );
      }
      targetValue = rawTarget;
    }

    final rawSchedule = raw['scheduleType'];
    if (rawSchedule is! String) {
      throw const AiValidationException(
        'Missing scheduleType from AI response.',
      );
    }
    final ScheduleType scheduleType;
    try {
      scheduleType = ScheduleType.fromWire(rawSchedule);
    } on FormatException {
      throw AiValidationException('Unsupported scheduleType: $rawSchedule');
    }

    final rawDays = raw['scheduleDays'];
    final scheduleDays = <int>[];
    if (rawDays != null) {
      if (rawDays is! List<dynamic>) {
        throw const AiValidationException('scheduleDays must be an array.');
      }
      final seen = <int>{};
      for (final d in rawDays) {
        if (d is! int || d < 1 || d > 7 || !seen.add(d)) {
          throw AiValidationException('Invalid weekday value: $d');
        }
        scheduleDays.add(d);
      }
    }
    if (scheduleType == ScheduleType.weekdays && scheduleDays.isEmpty) {
      throw const AiValidationException(
        'weekdays schedule requires at least one weekday.',
      );
    }

    final rawReminder = raw['reminderTime'];
    String? reminderTime;
    if (rawReminder != null) {
      if (rawReminder is! String ||
          ReminderPlanner.parseTime(rawReminder) == null) {
        throw const AiValidationException(
          'Invalid reminderTime format (expected HH:mm).',
        );
      }
      reminderTime = rawReminder.trim();
    }

    return AiHabitDraft(
      name: name.trim(),
      type: type,
      targetValue: targetValue,
      scheduleType: scheduleType,
      scheduleDays: scheduleDays,
      reminderTime: reminderTime,
    );
  }

  static AiWeeklyReview validateWeeklyReview(Map<String, dynamic> raw) {
    final worked = raw['worked'];
    final slipped = raw['slipped'];
    final suggestion = raw['oneSuggestion'];
    if (worked is! String ||
        worked.trim().isEmpty ||
        slipped is! String ||
        slipped.trim().isEmpty ||
        suggestion is! String ||
        suggestion.trim().isEmpty) {
      throw const AiValidationException('Incomplete weekly review payload.');
    }
    return AiWeeklyReview(
      worked: worked.trim(),
      slipped: slipped.trim(),
      oneSuggestion: suggestion.trim(),
    );
  }

  static AiTinyHabitSuggestion validateTinyHabit(Map<String, dynamic> raw) {
    final target = raw['newTargetValue'];
    final reason = raw['reason'];
    if (target is! int || target < 1 || target > 1440) {
      throw const AiValidationException('Invalid tiny-habit target value.');
    }
    if (reason is! String || reason.trim().isEmpty) {
      throw const AiValidationException('Missing tiny-habit reason.');
    }
    return AiTinyHabitSuggestion(newTargetValue: target, reason: reason.trim());
  }
}
