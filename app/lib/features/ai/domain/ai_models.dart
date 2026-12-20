import '../../habits/domain/habit_enums.dart';

/// Feature flag for opt-in AI backend calls (always off by default).
abstract final class AiConfig {
  static const bool enableAi = bool.fromEnvironment(
    'ENABLE_AI',
    defaultValue: false,
  );
  static const int maxPromptChars = 160;
}

class AiValidationException implements Exception {
  const AiValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Validated habit draft returned from natural-language parsing.
///
/// Must always be previewed and explicitly confirmed by the user before saving.
class AiHabitDraft {
  const AiHabitDraft({
    required this.name,
    required this.type,
    this.targetValue,
    required this.scheduleType,
    this.scheduleDays = const <int>[],
    this.reminderTime,
  });

  final String name;
  final HabitType type;
  final int? targetValue;
  final ScheduleType scheduleType;
  final List<int> scheduleDays;
  final String? reminderTime;
}

class AiWeeklyReview {
  const AiWeeklyReview({
    required this.worked,
    required this.slipped,
    required this.oneSuggestion,
  });

  final String worked;
  final String slipped;
  final String oneSuggestion;
}

class AiTinyHabitSuggestion {
  const AiTinyHabitSuggestion({
    required this.newTargetValue,
    required this.reason,
  });

  final int newTargetValue;
  final String reason;
}

/// Minimum-data payload sent for weekly reviews.
///
/// Intentionally contains ONLY aggregated statistics — never notes, why-notes,
/// email addresses, or WhatsApp numbers.
class AiWeeklyReviewRequest {
  const AiWeeklyReviewRequest({
    required this.completionRate7,
    required this.completionRate30,
    required this.currentStreak,
    required this.bestWeekday,
    required this.worstWeekday,
  });

  final double completionRate7;
  final double completionRate30;
  final int currentStreak;
  final int? bestWeekday;
  final int? worstWeekday;

  Map<String, Object?> toJson() => <String, Object?>{
    'completionRate7': completionRate7,
    'completionRate30': completionRate30,
    'currentStreak': currentStreak,
    'bestWeekday': bestWeekday,
    'worstWeekday': worstWeekday,
  };
}

/// Abstract backend proxy contract (implemented with our Node.js server or
/// a fake client in tests). The Flutter app never holds AI provider keys.
abstract interface class AiClient {
  Future<Map<String, dynamic>> parseHabit(String text);

  Future<Map<String, dynamic>> weeklyReview(AiWeeklyReviewRequest request);

  Future<Map<String, dynamic>> suggestTinyHabit({
    required HabitType type,
    required int currentTarget,
    required double recentCompletionRate,
  });
}
