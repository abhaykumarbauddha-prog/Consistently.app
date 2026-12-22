import 'dart:math' as math;

import '../../habits/domain/habit_enums.dart';

/// Pure-Dart policy for Hard Day mode (anti-guilt, Phase 15).
///
/// The Phase 2 streak engine is intentionally NOT modified: a completed hard-day
/// log is simply stored with `status = done` and `tiny = true` for honesty.
abstract final class HardDayPolicy {
  static const int maxHardDaysPerMonth = 4;

  /// Returns the effective target for a habit on a given day.
  ///
  /// - `yes_no` habits are unchanged (`null`).
  /// - Normal day: returns [targetValue].
  /// - Hard day: returns [tinyTarget] if set (`>= 1`), else
  ///   `max(1, ceil(targetValue / 3))`.
  static int? effectiveTarget({
    required HabitType type,
    required int? targetValue,
    required int? tinyTarget,
    required bool isHardDay,
  }) {
    if (type == HabitType.yesNo) return null;
    if (!isHardDay) return targetValue;
    if (tinyTarget != null && tinyTarget >= 1) return tinyTarget;
    if (targetValue == null || targetValue <= 0) return 1;
    return math.max(1, (targetValue / 3).ceil());
  }

  /// Evaluates a numeric/timed log value against full and hard-day targets.
  static ({HabitLogStatus status, bool tiny}) evaluateNumericLog({
    required HabitType type,
    required int value,
    required int? targetValue,
    required int? tinyTarget,
    required bool isHardDay,
  }) {
    final fullTarget = (targetValue == null || targetValue <= 0)
        ? 1
        : targetValue;
    if (value >= fullTarget) {
      return (status: HabitLogStatus.done, tiny: false);
    }
    if (isHardDay) {
      final hardTarget =
          effectiveTarget(
            type: type,
            targetValue: targetValue,
            tinyTarget: tinyTarget,
            isHardDay: true,
          ) ??
          1;
      if (value >= hardTarget) {
        return (status: HabitLogStatus.done, tiny: true);
      }
    }
    return (status: HabitLogStatus.skipped, tiny: false);
  }

  /// Whether the user can toggle Hard Day ON today given monthly usage.
  static bool canEnableHardDay({
    required int usedThisMonth,
    required bool alreadyActiveToday,
  }) {
    return alreadyActiveToday || usedThisMonth < maxHardDaysPerMonth;
  }
}
