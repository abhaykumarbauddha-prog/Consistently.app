import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../today/presentation/today_controller.dart';
import '../data/exam_mode_repository.dart';

final StreamProvider<ExamMode?> activeExamModeStreamProvider =
    StreamProvider<ExamMode?>(
      (Ref ref) => ref.watch(examModeRepositoryProvider).watchActiveExamMode(),
    );

final StreamProvider<List<HabitPause>> allHabitPausesStreamProvider =
    StreamProvider<List<HabitPause>>(
      (Ref ref) => ref.watch(examModeRepositoryProvider).watchAllPauses(),
    );

/// Expanded `Map<habitId, Set<YYYY-MM-DD>>` of active pause dates.
final FutureProvider<Map<String, Set<String>>> pausedDatesByHabitProvider =
    FutureProvider<Map<String, Set<String>>>((Ref ref) async {
      final pauses = await ref.watch(allHabitPausesStreamProvider.future);
      return DriftExamModeRepository.expandPausedDates(pauses);
    });

/// Habit IDs paused specifically on `today`.
final FutureProvider<Set<String>> pausedTodayHabitIdsProvider =
    FutureProvider<Set<String>>((Ref ref) async {
      final today = ref.watch(todayDateProvider);
      final map = await ref.watch(pausedDatesByHabitProvider.future);
      return map.entries
          .where((MapEntry<String, Set<String>> e) => e.value.contains(today))
          .map((MapEntry<String, Set<String>> e) => e.key)
          .toSet();
    });
