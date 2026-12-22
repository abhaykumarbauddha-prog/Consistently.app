import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../exam/data/exam_mode_repository.dart';
import '../../habits/data/habit_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../../milestones/presentation/milestone_celebration_sheet.dart';
import '../../settings/data/settings_repository.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/domain/streak_models.dart';
import '../domain/hard_day_policy.dart';
import '../domain/today_models.dart';

/// Current local calendar day (`YYYY-MM-DD`). Overridable in tests.
final Provider<String> todayDateProvider = Provider<String>(
  (Ref ref) => LocalDate.format(DateTime.now()),
);

/// Reactive stream of active (non-archived, non-deleted) habits.
final StreamProvider<List<Habit>> todayHabitsStreamProvider =
    StreamProvider<List<Habit>>(
      (Ref ref) => ref.watch(habitRepositoryProvider).watchAll(),
    );

/// Reactive stream of today's habit logs.
final StreamProvider<List<HabitLog>> todayLogsStreamProvider =
    StreamProvider<List<HabitLog>>((Ref ref) {
      final today = ref.watch(todayDateProvider);
      return ref.watch(logRepositoryProvider).watchLogsForDate(today);
    });

/// Reactive stream of whether today is marked as a Hard Day.
final StreamProvider<bool> isHardDayTodayProvider = StreamProvider<bool>((
  Ref ref,
) {
  final today = ref.watch(todayDateProvider);
  return ref.watch(hardDayRepositoryProvider).watchIsHardDay(today);
});

/// Reactive count of Hard Days used in the current calendar month.
final StreamProvider<int> hardDaysMonthCountProvider = StreamProvider<int>((
  Ref ref,
) {
  final monthKey = LocalDate.monthKey(ref.watch(todayDateProvider));
  return ref.watch(hardDayRepositoryProvider).watchCountForMonth(monthKey);
});

/// Combines repositories + Phase 2 [StreakEngine] into [TodayViewState].
final FutureProvider<TodayViewState>
todayStateProvider = FutureProvider<TodayViewState>((Ref ref) async {
  final today = ref.watch(todayDateProvider);
  final habits = await ref.watch(todayHabitsStreamProvider.future);
  final todayLogs = await ref.watch(todayLogsStreamProvider.future);
  final isHardDay = await ref.watch(isHardDayTodayProvider.future);
  final hardDaysUsed = await ref.watch(hardDaysMonthCountProvider.future);
  final canEnableHardDay = HardDayPolicy.canEnableHardDay(
    usedThisMonth: hardDaysUsed,
    alreadyActiveToday: isHardDay,
  );
  final logRepo = ref.watch(logRepositoryProvider);
  final allPauses = await ref.watch(examModeRepositoryProvider).getAllPauses();
  final pausedByHabit = DriftExamModeRepository.expandPausedDates(allPauses);

  if (habits.isEmpty) {
    return TodayViewState(
      todayDate: today,
      items: const <TodayHabitItem>[],
      completionPercent: 0,
      completedCount: 0,
      bestActiveStreak: 0,
      showBounceBack: false,
      hasAnyHabits: false,
      isHardDay: isHardDay,
      hardDaysUsedThisMonth: hardDaysUsed,
      canEnableHardDay: canEnableHardDay,
    );
  }

  // Fetch at least 90 days (or back to earliest habit creation date).
  var earliest = LocalDate.addDays(today, -89);
  for (final habit in habits) {
    final createdDate = LocalDate.format(habit.createdAt.toLocal());
    if (createdDate.compareTo(earliest) < 0) {
      earliest = createdDate;
    }
  }
  final historyLogs = await logRepo.getLogsInRange(
    startDate: earliest,
    endDate: today,
  );

  final logsByHabit = <String, List<HabitLogEntry>>{};
  for (final log in historyLogs) {
    logsByHabit
        .putIfAbsent(log.habitId, () => <HabitLogEntry>[])
        .add(
          HabitLogEntry(date: log.date, status: log.status, value: log.value),
        );
  }

  final todayLogByHabit = <String, HabitLog>{
    for (final log in todayLogs) log.habitId: log,
  };
  final monthKey = LocalDate.monthKey(today);

  final items = <TodayHabitItem>[];
  var completedCount = 0;
  var bestActiveStreak = 0;
  var showBounceBack = false;

  for (final habit in habits) {
    final scheduleInput = HabitScheduleInput(
      id: habit.id,
      scheduleType: habit.scheduleType,
      scheduleDays: habit.scheduleDays,
      timesPerWeek: habit.timesPerWeek,
      createdDate: LocalDate.format(habit.createdAt.toLocal()),
      targetValue: habit.targetValue,
    );

    if (!StreakEngine.isScheduled(scheduleInput, today)) continue;

    final entries = logsByHabit[habit.id] ?? const <HabitLogEntry>[];
    final habitPaused = pausedByHabit[habit.id] ?? const <String>{};
    final stats = StreakEngine.compute(
      scheduleInput,
      entries,
      today: today,
      pausedDates: habitPaused,
    );
    final freezesUsed = StreakEngine.freezesUsedInMonth(entries, monthKey);
    final todayLog = todayLogByHabit[habit.id];
    final isPausedToday =
        habitPaused.contains(today) && todayLog?.status != HabitLogStatus.done;

    final isAlreadyFrozenToday = todayLog?.status == HabitLogStatus.frozen;
    final canFreeze =
        isAlreadyFrozenToday || freezesUsed < StreakEngine.maxFreezesPerMonth;

    if (todayLog?.status == HabitLogStatus.done) {
      completedCount++;
    }
    if (stats.currentStreak > bestActiveStreak) {
      bestActiveStreak = stats.currentStreak;
    }
    if (stats.bounceBack) {
      showBounceBack = true;
    }

    items.add(
      TodayHabitItem(
        habit: habit,
        todayLog: todayLog,
        stats: stats,
        freezesUsedThisMonth: freezesUsed,
        canFreeze: canFreeze,
        effectiveTarget: HardDayPolicy.effectiveTarget(
          type: habit.type,
          targetValue: habit.targetValue,
          tinyTarget: habit.tinyTarget,
          isHardDay: isHardDay,
        ),
        isHardDay: isHardDay,
        isPausedToday: isPausedToday,
      ),
    );
  }

  final completionPercent = items.isEmpty
      ? 0
      : ((completedCount / items.length) * 100).round();

  return TodayViewState(
    todayDate: today,
    items: items,
    completionPercent: completionPercent,
    completedCount: completedCount,
    bestActiveStreak: bestActiveStreak,
    showBounceBack: showBounceBack,
    hasAnyHabits: true,
    isHardDay: isHardDay,
    hardDaysUsedThisMonth: hardDaysUsed,
    canEnableHardDay: canEnableHardDay,
  );
});

/// Write actions invoked by the Today screen UI (keeps business logic out of widgets).
class TodayActions {
  const TodayActions(this._ref);

  final Ref _ref;

  String get _today => _ref.read(todayDateProvider);

  Future<void> _checkMilestones(
    TodayHabitItem item,
    BuildContext? context,
  ) async {
    final habit = item.habit;
    final logRepo = _ref.read(logRepositoryProvider);
    final earliest = LocalDate.format(habit.createdAt.toLocal());
    final logs = await logRepo.getLogsInRange(
      startDate: earliest,
      endDate: _today,
      habitId: habit.id,
    );
    final entries = logs
        .map(
          (HabitLog l) =>
              HabitLogEntry(date: l.date, status: l.status, value: l.value),
        )
        .toList(growable: false);
    final newStats = StreakEngine.compute(
      HabitScheduleInput(
        id: habit.id,
        scheduleType: habit.scheduleType,
        scheduleDays: habit.scheduleDays,
        timesPerWeek: habit.timesPerWeek,
        createdDate: earliest,
        targetValue: habit.targetValue,
      ),
      entries,
      today: _today,
    );
    final eval = await _ref
        .read(habitMilestoneRepositoryProvider)
        .evaluateAndRecord(
          habitId: habit.id,
          previousStreak: item.stats.currentStreak,
          newStreak: newStats.currentStreak,
          editedDate: _today,
          today: _today,
        );
    if (eval.shouldCelebrate &&
        eval.newlyReached.isNotEmpty &&
        context != null &&
        context.mounted) {
      await showMilestoneCelebrationSheet(
        context,
        habitName: habit.name,
        milestones: eval.newlyReached,
      );
    }
  }

  Future<void> toggleYesNo(TodayHabitItem item, {BuildContext? context}) async {
    final logRepo = _ref.read(logRepositoryProvider);
    if (item.isDone) {
      await logRepo.removeLog(habitId: item.habit.id, date: _today);
    } else {
      await logRepo.setLog(
        habitId: item.habit.id,
        date: _today,
        status: HabitLogStatus.done,
        value: 1,
        note: item.note,
      );
      if (context != null && context.mounted) {
        await _checkMilestones(item, context);
      }
    }
  }

  Future<void> setNumericValue(
    TodayHabitItem item,
    int rawValue, {
    BuildContext? context,
  }) async {
    final value = rawValue < 0 ? 0 : rawValue;
    final logRepo = _ref.read(logRepositoryProvider);
    if (value == 0) {
      await logRepo.removeLog(habitId: item.habit.id, date: _today);
      return;
    }

    final isHardDay = await _ref
        .read(hardDayRepositoryProvider)
        .isHardDay(_today);
    final evaluated = HardDayPolicy.evaluateNumericLog(
      type: item.habit.type,
      value: value,
      targetValue: item.habit.targetValue,
      tinyTarget: item.habit.tinyTarget,
      isHardDay: isHardDay,
    );

    await logRepo.setLog(
      habitId: item.habit.id,
      date: _today,
      status: evaluated.status,
      tiny: evaluated.tiny,
      value: value,
      note: item.note,
    );
    if (evaluated.status == HabitLogStatus.done &&
        context != null &&
        context.mounted) {
      await _checkMilestones(item, context);
    }
  }

  /// Toggles Hard Day for today. Returns `false` if blocked by the monthly cap.
  Future<bool> toggleHardDay(bool enable) async {
    final repo = _ref.read(hardDayRepositoryProvider);
    if (!enable) {
      await repo.disable(_today);
      return true;
    }
    return repo.enable(_today);
  }

  Future<bool> hasSeenHardDayIntro() async {
    final val = await _ref
        .read(settingsRepositoryProvider)
        .getValue(SettingKeys.hardDayIntroSeen);
    return val == 'true';
  }

  Future<void> markHardDayIntroSeen() {
    return _ref
        .read(settingsRepositoryProvider)
        .setValue(SettingKeys.hardDayIntroSeen, 'true');
  }

  Future<void> skip(TodayHabitItem item) async {
    final logRepo = _ref.read(logRepositoryProvider);
    await logRepo.setLog(
      habitId: item.habit.id,
      date: _today,
      status: HabitLogStatus.skipped,
      note: item.note,
    );
  }

  /// Applies a freeze if within the monthly cap. Returns `false` if blocked.
  Future<bool> freeze(TodayHabitItem item) async {
    if (!item.canFreeze) return false;
    final logRepo = _ref.read(logRepositoryProvider);
    await logRepo.setLog(
      habitId: item.habit.id,
      date: _today,
      status: HabitLogStatus.frozen,
      note: item.note,
    );
    return true;
  }

  Future<void> saveNote(TodayHabitItem item, String note) async {
    final logRepo = _ref.read(logRepositoryProvider);
    final trimmed = note.trim();
    final status = item.todayLog?.status ?? HabitLogStatus.skipped;
    await logRepo.setLog(
      habitId: item.habit.id,
      date: _today,
      status: status,
      value: item.todayLog?.value,
      note: trimmed.isEmpty ? null : trimmed,
    );
  }

  Future<void> createStarterHabit(StarterHabitSpec spec) async {
    final habitRepo = _ref.read(habitRepositoryProvider);
    final createdAt = LocalDate.parse(_today);
    await habitRepo.create(
      NewHabitInput(
        name: spec.name,
        icon: spec.icon,
        color: spec.color,
        category: spec.category,
        type: spec.type,
        targetValue: spec.targetValue,
        scheduleType: ScheduleType.daily,
      ),
      now: createdAt,
    );
  }

  Future<void> reorder(
    List<TodayHabitItem> current,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final ids = current.map((TodayHabitItem i) => i.habit.id).toList();
    final moved = ids.removeAt(oldIndex);
    ids.insert(newIndex, moved);
    await _ref.read(habitRepositoryProvider).reorder(ids);
  }
}

/// Tracks `"habitId:YYYY-MM-DD"` keys where the Skip "why" prompt has already
/// been shown today, ensuring it appears at most once per habit per day.
class WhyPromptShownNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  bool hasShown(String habitId, String date) =>
      state.contains('$habitId:$date');

  void markShown(String habitId, String date) {
    state = <String>{...state, '$habitId:$date'};
  }
}

final whyPromptShownProvider =
    NotifierProvider<WhyPromptShownNotifier, Set<String>>(
      WhyPromptShownNotifier.new,
    );

final Provider<TodayActions> todayActionsProvider = Provider<TodayActions>(
  (Ref ref) => TodayActions(ref),
);
