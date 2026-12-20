import 'package:consistently/features/ai/domain/ai_models.dart';
import 'package:consistently/features/ai/domain/ai_response_validator.dart';
import 'package:consistently/features/ai/domain/ai_service.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAiClient implements AiClient {
  int calls = 0;

  @override
  Future<Map<String, dynamic>> parseHabit(String text) async {
    calls++;
    return <String, dynamic>{
      'name': 'Gym',
      'type': 'yes_no',
      'targetValue': null,
      'scheduleType': 'weekdays',
      'scheduleDays': <int>[1, 3, 5],
      'reminderTime': '06:00',
    };
  }

  @override
  Future<Map<String, dynamic>> suggestTinyHabit({
    required HabitType type,
    required int currentTarget,
    required double recentCompletionRate,
  }) async {
    calls++;
    return <String, dynamic>{
      'newTargetValue': 10,
      'reason': 'Start small for 7 days to rebuild momentum.',
    };
  }

  @override
  Future<Map<String, dynamic>> weeklyReview(
    AiWeeklyReviewRequest request,
  ) async {
    calls++;
    return <String, dynamic>{
      'worked': 'Strong weekday streak.',
      'slipped': 'Weekend consistency dipped.',
      'oneSuggestion': 'Set a tiny 10-minute Sunday target.',
    };
  }
}

void main() {
  test('opt-in gate blocks any AI client call when disabled', () async {
    final client = _FakeAiClient();
    final service = AiService(client: client, optedIn: false);

    await expectLater(
      service.parseHabitDraft('gym Mon/Wed/Fri 6am'),
      throwsA(isA<AiValidationException>()),
    );
    expect(client.calls, 0);
  });

  test(
    'valid natural-language draft passes strict schema validation',
    () async {
      final client = _FakeAiClient();
      final service = AiService(client: client, optedIn: true);

      final draft = await service.parseHabitDraft('gym Mon/Wed/Fri 6am');
      expect(draft.name, 'Gym');
      expect(draft.type, HabitType.yesNo);
      expect(draft.scheduleType, ScheduleType.weekdays);
      expect(draft.scheduleDays, <int>[1, 3, 5]);
      expect(draft.reminderTime, '06:00');
    },
  );

  test('rejects invalid AI payloads and oversized prompts', () async {
    final client = _FakeAiClient();
    final service = AiService(client: client, optedIn: true);

    await expectLater(
      service.parseHabitDraft('a' * 161),
      throwsA(isA<AiValidationException>()),
    );
    expect(client.calls, 0);

    expect(
      () => AiResponseValidator.validateHabitDraft(<String, dynamic>{
        'name': 'Bad',
        'type': 'magic_type',
        'scheduleType': 'daily',
      }),
      throwsA(isA<AiValidationException>()),
    );
    expect(
      () => AiResponseValidator.validateHabitDraft(<String, dynamic>{
        'name': 'a' * 41,
        'type': 'yes_no',
        'scheduleType': 'daily',
      }),
      throwsA(isA<AiValidationException>()),
    );
    expect(
      () => AiResponseValidator.validateHabitDraft(<String, dynamic>{
        'name': 'Gym',
        'type': 'yes_no',
        'scheduleType': 'weekdays',
        'scheduleDays': <int>[8],
      }),
      throwsA(isA<AiValidationException>()),
    );
    expect(
      () => AiResponseValidator.validateHabitDraft(<String, dynamic>{
        'name': 'Gym',
        'type': 'yes_no',
        'scheduleType': 'daily',
        'reminderTime': '99:99',
      }),
      throwsA(isA<AiValidationException>()),
    );
  });

  test('weekly review payload contains only aggregated metrics (no notes)', () {
    const req = AiWeeklyReviewRequest(
      completionRate7: 0.8,
      completionRate30: 0.72,
      currentStreak: 5,
      bestWeekday: DateTime.monday,
      worstWeekday: DateTime.sunday,
    );
    final json = req.toJson();
    expect(
      json.keys,
      unorderedEquals(<String>[
        'completionRate7',
        'completionRate30',
        'currentStreak',
        'bestWeekday',
        'worstWeekday',
      ]),
    );
  });
}
