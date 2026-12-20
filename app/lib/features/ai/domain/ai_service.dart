import '../../habits/domain/habit_enums.dart';
import 'ai_models.dart';
import 'ai_response_validator.dart';

/// Opt-in gate + schema validator around [AiClient].
class AiService {
  const AiService({required AiClient client, required this.optedIn})
    : _client = client;

  final AiClient _client;
  final bool optedIn;

  void _requireOptIn() {
    if (!optedIn) {
      throw const AiValidationException(
        'AI features are turned off. Opt in from Settings to use them.',
      );
    }
  }

  Future<AiHabitDraft> parseHabitDraft(String rawText) async {
    _requireOptIn();
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      throw const AiValidationException('Enter a short habit description.');
    }
    if (trimmed.length > AiConfig.maxPromptChars) {
      throw const AiValidationException(
        'Description must be ${AiConfig.maxPromptChars} characters or fewer.',
      );
    }
    final response = await _client.parseHabit(trimmed);
    return AiResponseValidator.validateHabitDraft(response);
  }

  Future<AiWeeklyReview> generateWeeklyReview(
    AiWeeklyReviewRequest request,
  ) async {
    _requireOptIn();
    final response = await _client.weeklyReview(request);
    return AiResponseValidator.validateWeeklyReview(response);
  }

  Future<AiTinyHabitSuggestion> suggestTinyHabit({
    required HabitType type,
    required int currentTarget,
    required double recentCompletionRate,
  }) async {
    _requireOptIn();
    final response = await _client.suggestTinyHabit(
      type: type,
      currentTarget: currentTarget,
      recentCompletionRate: recentCompletionRate,
    );
    return AiResponseValidator.validateTinyHabit(response);
  }
}
