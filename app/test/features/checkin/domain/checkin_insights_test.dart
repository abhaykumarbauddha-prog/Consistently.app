import 'package:consistently/features/checkin/domain/checkin_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('computes 7-day priority completion rate and handles empty list', () {
    final empty = CheckinInsightsCalculator.compute(
      priorities7Days: const <DailyPriorityEntry>[],
      checkins30Days: const <EveningCheckinEntry>[],
    );
    expect(empty.prioritiesCompletionRate7, isNull);
    expect(empty.topBlocker30, isNull);

    final partial = CheckinInsightsCalculator.compute(
      priorities7Days: const <DailyPriorityEntry>[
        DailyPriorityEntry(date: '2026-12-20', done: true),
        DailyPriorityEntry(date: '2026-12-21', done: true),
        DailyPriorityEntry(date: '2026-12-22', done: false),
      ],
      checkins30Days: const <EveningCheckinEntry>[],
    );
    expect(partial.prioritiesCompletionRate7, closeTo(2 / 3, 0.0001));
    expect(partial.prioritiesDone7, 2);
    expect(partial.prioritiesTotal7, 3);
  });

  test(
    'enforces minimum 7 check-ins with a blocker for top blocker insight',
    () {
      final sixBlockers = List<EveningCheckinEntry>.generate(
        6,
        (int i) => EveningCheckinEntry(
          date: '2026-12-${(i + 1).toString().padLeft(2, '0')}',
          blocker: CheckinBlocker.tired,
        ),
      );
      // Add one check-in with null blocker -> still only 6 with blocker.
      final belowThreshold = CheckinInsightsCalculator.compute(
        priorities7Days: const <DailyPriorityEntry>[],
        checkins30Days: <EveningCheckinEntry>[
          ...sixBlockers,
          const EveningCheckinEntry(date: '2026-12-10', blocker: null),
        ],
      );
      expect(belowThreshold.checkinsWithBlocker30, 6);
      expect(belowThreshold.topBlocker30, isNull);

      // 7th check-in with blocker crosses threshold.
      final atThreshold = CheckinInsightsCalculator.compute(
        priorities7Days: const <DailyPriorityEntry>[],
        checkins30Days: <EveningCheckinEntry>[
          ...sixBlockers,
          const EveningCheckinEntry(
            date: '2026-12-11',
            blocker: CheckinBlocker.phoneOrSocialMedia,
          ),
        ],
      );
      expect(atThreshold.checkinsWithBlocker30, 7);
      expect(atThreshold.topBlocker30?.blocker, CheckinBlocker.tired);
      expect(atThreshold.topBlocker30?.count, 6);
      expect(atThreshold.topBlocker30?.totalWithBlocker, 7);
    },
  );

  test('evening prompt shows only at or after 18:00 local time', () {
    expect(
      CheckinInsightsCalculator.shouldShowEveningPrompt(localHour: 17),
      isFalse,
    );
    expect(
      CheckinInsightsCalculator.shouldShowEveningPrompt(localHour: 18),
      isTrue,
    );
    expect(
      CheckinInsightsCalculator.shouldShowEveningPrompt(localHour: 23),
      isTrue,
    );
  });

  test('validator enforces title 1..80 and note max 200', () {
    expect(CheckinValidator.validateTitle(''), isNotNull);
    expect(CheckinValidator.validateTitle('a' * 81), isNotNull);
    expect(CheckinValidator.validateTitle('Revise DBMS'), isNull);
    expect(CheckinValidator.validateNote('n' * 201), isNotNull);
    expect(CheckinValidator.validateNote('Focused today'), isNull);
  });
}
