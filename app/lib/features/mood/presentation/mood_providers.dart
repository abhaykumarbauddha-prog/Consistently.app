import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/domain/streak_models.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/mood_models.dart';

final StreamProvider<MoodLog?> todayMoodStreamProvider =
    StreamProvider<MoodLog?>((Ref ref) {
      final today = ref.watch(todayDateProvider);
      return ref.watch(moodRepositoryProvider).watchForDate(today);
    });

final moodForDateStreamProvider = StreamProvider.autoDispose
    .family<MoodLog?, String>((Ref ref, String date) {
      return ref.watch(moodRepositoryProvider).watchForDate(date);
    });

final FutureProvider<MoodInsights> moodInsightsProvider =
    FutureProvider<MoodInsights>((Ref ref) async {
      await ref.watch(todayMoodStreamProvider.future);
      final entriesRaw = await ref.watch(moodRepositoryProvider).getAllActive();
      if (entriesRaw.length < MoodInsightsCalculator.minEntriesForInsight) {
        return MoodInsightsCalculator.compute(
          entries: entriesRaw
              .map(
                (MoodLog m) =>
                    MoodLogEntry(date: m.date, mood: m.mood, energy: m.energy),
              )
              .toList(growable: false),
          completionRateByDate: const <String, double>{},
        );
      }

      final habits = await ref.watch(todayHabitsStreamProvider.future);
      final earliest = entriesRaw.first.date;
      final latest = entriesRaw.last.date;
      final logs = await ref
          .watch(logRepositoryProvider)
          .getLogsInRange(startDate: earliest, endDate: latest);

      final inputs = habits
          .map(
            (Habit h) => HabitScheduleInput(
              id: h.id,
              scheduleType: h.scheduleType,
              scheduleDays: h.scheduleDays,
              timesPerWeek: h.timesPerWeek,
              createdDate: LocalDate.format(h.createdAt.toLocal()),
              targetValue: h.targetValue,
            ),
          )
          .toList(growable: false);

      final doneByDate = <String, int>{};
      for (final log in logs) {
        if (log.status == HabitLogStatus.done) {
          doneByDate[log.date] = (doneByDate[log.date] ?? 0) + 1;
        }
      }

      final completionByDate = <String, double>{};
      for (final entry in entriesRaw) {
        var scheduled = 0;
        for (final input in inputs) {
          if (StreakEngine.isScheduled(input, entry.date)) scheduled++;
        }
        if (scheduled > 0) {
          final done = doneByDate[entry.date] ?? 0;
          completionByDate[entry.date] = (done / scheduled).clamp(0.0, 1.0);
        }
      }

      return MoodInsightsCalculator.compute(
        entries: entriesRaw
            .map(
              (MoodLog m) =>
                  MoodLogEntry(date: m.date, mood: m.mood, energy: m.energy),
            )
            .toList(growable: false),
        completionRateByDate: completionByDate,
      );
    });
