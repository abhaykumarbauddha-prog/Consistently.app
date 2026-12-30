import '../../../core/database/app_database.dart';
import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/rolling_momentum.dart';
import '../../stats/domain/streak_models.dart';

/// Pre-configured starter habit offered on the Phase 3 empty state.
class StarterHabitSpec {
  const StarterHabitSpec({
    required this.name,
    required this.icon,
    required this.color,
    required this.category,
    required this.type,
    this.targetValue,
    required this.subtitle,
  });

  final String name;
  final String icon;
  final String color;
  final String category;
  final HabitType type;
  final int? targetValue;
  final String subtitle;

  static const List<StarterHabitSpec> defaults = <StarterHabitSpec>[
    StarterHabitSpec(
      name: 'Code practice',
      icon: 'code',
      color: '#34D399',
      category: 'coding',
      type: HabitType.timed,
      targetValue: 60,
      subtitle: '60 min daily',
    ),
    StarterHabitSpec(
      name: 'Study',
      icon: 'study',
      color: '#38BDF8',
      category: 'college',
      type: HabitType.count,
      targetValue: 2,
      subtitle: '2 sessions daily',
    ),
    StarterHabitSpec(
      name: 'Gym',
      icon: 'gym',
      color: '#FB923C',
      category: 'fitness',
      type: HabitType.yesNo,
      subtitle: 'Daily check-in',
    ),
  ];
}

/// Combined view model for a single habit row on the Today screen.
class TodayHabitItem {
  const TodayHabitItem({
    required this.habit,
    required this.todayLog,
    required this.stats,
    required this.freezesUsedThisMonth,
    required this.canFreeze,
    this.effectiveTarget,
    this.isHardDay = false,
    this.isPausedToday = false,
    this.missedYesterday = false,
    this.missedTwoConsecutiveDays = false,
  });

  final Habit habit;
  final HabitLog? todayLog;
  final HabitStats stats;
  final int freezesUsedThisMonth;
  final bool canFreeze;
  final int? effectiveTarget;
  final bool isHardDay;
  final bool isPausedToday;
  final bool missedYesterday;
  final bool missedTwoConsecutiveDays;

  bool get isDone => todayLog?.status == HabitLogStatus.done;
  bool get isTinyDone => isDone && (todayLog?.tiny ?? false);
  bool get isSkipped => todayLog?.status == HabitLogStatus.skipped;
  bool get isFrozen => todayLog?.status == HabitLogStatus.frozen;
  int get loggedValue => todayLog?.value ?? 0;
  String? get note => todayLog?.note;
}

/// Aggregated state rendered by the Today screen.
class TodayViewState {
  const TodayViewState({
    required this.todayDate,
    required this.items,
    required this.completionPercent,
    required this.completedCount,
    required this.bestActiveStreak,
    required this.showBounceBack,
    required this.hasAnyHabits,
    this.isHardDay = false,
    this.hardDaysUsedThisMonth = 0,
    this.canEnableHardDay = true,
    this.momentum,
    this.identityStatement,
  });

  final String todayDate;
  final List<TodayHabitItem> items;
  final int completionPercent;
  final int completedCount;
  final int bestActiveStreak;
  final bool showBounceBack;
  final bool hasAnyHabits;
  final bool isHardDay;
  final int hardDaysUsedThisMonth;
  final bool canEnableHardDay;
  final RollingMomentumResult? momentum;
  final String? identityStatement;

  /// Active, unpaused habits missed yesterday and still unresolved today.
  List<TodayHabitItem> get missedYesterdayItems => items
      .where((TodayHabitItem i) => i.missedYesterday && !i.isPausedToday)
      .toList(growable: false);

  /// True if any unpaused active habit missed its last 2 scheduled days.
  bool get hasTwoConsecutiveMisses => items.any(
    (TodayHabitItem i) => i.missedTwoConsecutiveDays && !i.isPausedToday,
  );
}
