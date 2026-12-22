import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/checkin_models.dart';

/// Current local hour (`0..23`), overridable in tests.
final Provider<int> localHourProvider = Provider<int>(
  (Ref ref) => DateTime.now().hour,
);

final StreamProvider<List<DailyPriority>> todayPrioritiesStreamProvider =
    StreamProvider<List<DailyPriority>>((Ref ref) {
      final today = ref.watch(todayDateProvider);
      return ref.watch(checkinRepositoryProvider).watchPrioritiesForDate(today);
    });

final StreamProvider<EveningCheckin?> todayCheckinStreamProvider =
    StreamProvider<EveningCheckin?>((Ref ref) {
      final today = ref.watch(todayDateProvider);
      return ref.watch(checkinRepositoryProvider).watchCheckinForDate(today);
    });

/// Pure-Dart factual insights across last 7 days (priorities) and 30 days
/// (evening check-in blockers).
final FutureProvider<CheckinInsights> checkinInsightsProvider =
    FutureProvider<CheckinInsights>((Ref ref) async {
      final today = ref.watch(todayDateProvider);
      await ref.watch(todayPrioritiesStreamProvider.future);
      await ref.watch(todayCheckinStreamProvider.future);
      final repo = ref.watch(checkinRepositoryProvider);

      final pStart = LocalDate.addDays(today, -6);
      final cStart = LocalDate.addDays(today, -29);
      final priorities = await repo.getPrioritiesInRange(
        startDate: pStart,
        endDate: today,
      );
      final checkins = await repo.getCheckinsInRange(
        startDate: cStart,
        endDate: today,
      );

      return CheckinInsightsCalculator.compute(
        priorities7Days: priorities
            .map(
              (DailyPriority p) =>
                  DailyPriorityEntry(date: p.date, done: p.done),
            )
            .toList(growable: false),
        checkins30Days: checkins
            .map(
              (EveningCheckin c) =>
                  EveningCheckinEntry(date: c.date, blocker: c.blocker),
            )
            .toList(growable: false),
      );
    });
