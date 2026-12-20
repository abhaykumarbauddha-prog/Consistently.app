import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/challenges/domain/challenge_models.dart';
import 'package:consistently/features/challenges/presentation/share_progress_card.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ChallengeCalculator computes 7-day sprint progress accurately', () {
    const challenge = Challenge(
      id: 'c1',
      name: '7-Day Coding Sprint',
      habitId: 'h1',
      startDate: '2026-12-14',
      duration: ChallengeDuration.week,
    );

    final progress = ChallengeCalculator.compute(
      challenge: challenge,
      habitLogs: const <HabitLogEntry>[
        HabitLogEntry(date: '2026-12-14', status: HabitLogStatus.done),
        HabitLogEntry(date: '2026-12-15', status: HabitLogStatus.done),
        HabitLogEntry(date: '2026-12-16', status: HabitLogStatus.skipped),
        HabitLogEntry(date: '2026-12-17', status: HabitLogStatus.done),
      ],
      today: '2026-12-18', // pending
    );

    expect(progress.totalDays, 7);
    expect(progress.completedDays, 3);
    expect(progress.currentStreak, 3);
    expect(progress.isComplete, isFalse);
    expect(progress.heatmapCells, hasLength(7));
    expect(progress.heatmapCells[0].outcome, DayOutcome.done);
    expect(progress.heatmapCells[2].outcome, DayOutcome.skipped);
    expect(progress.heatmapCells[4].outcome, DayOutcome.pending);
  });

  testWidgets('ShareProgressCard shows only name, streak, count, and heatmap', (
    WidgetTester tester,
  ) async {
    const challenge = Challenge(
      id: 'c2',
      name: '30-Day Gym Sprint',
      habitId: 'h2',
      startDate: '2026-12-01',
      duration: ChallengeDuration.month,
    );
    final progress = ChallengeCalculator.compute(
      challenge: challenge,
      habitLogs: const <HabitLogEntry>[
        HabitLogEntry(date: '2026-12-01', status: HabitLogStatus.done),
        HabitLogEntry(date: '2026-12-02', status: HabitLogStatus.done),
      ],
      today: '2026-12-03',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: ShareProgressCard(progress: progress)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('30-Day Gym Sprint'), findsOneWidget);
    expect(find.text('2d streak'), findsOneWidget);
    expect(find.text('2/30 days completed'), findsOneWidget);
    expect(find.text('Consistently'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
