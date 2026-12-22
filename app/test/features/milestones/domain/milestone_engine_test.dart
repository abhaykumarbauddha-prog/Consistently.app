import 'package:consistently/features/milestones/domain/milestone_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('newlyReachedThresholds handles jumps across multiple thresholds', () {
    expect(
      MilestoneEngine.newlyReachedThresholds(
        previousStreak: 0,
        newStreak: 30,
        alreadyReached: const <int>{},
      ),
      <int>[7, 21, 30],
    );
  });

  test('never returns already-reached thresholds even after streak reset', () {
    expect(
      MilestoneEngine.newlyReachedThresholds(
        previousStreak: 0,
        newStreak: 7,
        alreadyReached: const <int>{7},
      ),
      isEmpty,
    );
    expect(
      MilestoneEngine.newlyReachedThresholds(
        previousStreak: 6,
        newStreak: 25,
        alreadyReached: const <int>{7},
      ),
      <int>[21],
    );
  });

  test('shouldCelebrateForDate only celebrates today and yesterday', () {
    expect(
      MilestoneEngine.shouldCelebrateForDate(
        editedDate: '2026-12-22',
        today: '2026-12-22',
      ),
      isTrue,
    );
    expect(
      MilestoneEngine.shouldCelebrateForDate(
        editedDate: '2026-12-21',
        today: '2026-12-22',
      ),
      isTrue,
    );
    expect(
      MilestoneEngine.shouldCelebrateForDate(
        editedDate: '2026-12-20',
        today: '2026-12-22',
      ),
      isFalse,
    );
  });

  test('validateRewardText allows empty and enforces 80-char max', () {
    expect(MilestoneEngine.validateRewardText(null), isNull);
    expect(MilestoneEngine.validateRewardText('   '), isNull);
    expect(MilestoneEngine.validateRewardText('Coffee'), isNull);
    expect(MilestoneEngine.validateRewardText('x' * 81), isNotNull);
  });
}
