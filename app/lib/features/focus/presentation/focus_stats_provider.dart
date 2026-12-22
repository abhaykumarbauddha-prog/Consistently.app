import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/focus_enums.dart';
import '../domain/focus_state_machine.dart';

class FocusSummaryStats {
  const FocusSummaryStats({
    required this.todayMinutes,
    required this.last7DaysMinutes,
    required this.sessionCount7Days,
  });

  final int todayMinutes;
  final int last7DaysMinutes;
  final int sessionCount7Days;
}

final FutureProvider<FocusSummaryStats> focusSummaryStatsProvider =
    FutureProvider.autoDispose<FocusSummaryStats>((Ref ref) async {
      final today = ref.watch(todayDateProvider);
      final start = LocalDate.addDays(today, -6);
      final sessions = await ref
          .watch(focusRepositoryProvider)
          .getSessionsInRange(startDate: start, endDate: today);

      var todayMinutes = 0;
      var totalMinutes = 0;
      var count = 0;

      for (final FocusSession s in sessions) {
        if (s.status == FocusSessionStatus.running) continue;
        final mins = FocusSessionStateMachine.creditMinutes(
          s.actualSeconds ?? 0,
        );
        count++;
        totalMinutes += mins;
        if (s.localDate == today) {
          todayMinutes += mins;
        }
      }

      return FocusSummaryStats(
        todayMinutes: todayMinutes,
        last7DaysMinutes: totalMinutes,
        sessionCount7Days: count,
      );
    });
