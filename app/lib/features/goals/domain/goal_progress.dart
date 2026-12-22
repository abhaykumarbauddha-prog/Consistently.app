import '../../stats/domain/local_date.dart';

/// Snapshot of a habit linked to a goal, populated from the Phase 2 streak engine.
class LinkedHabitSummary {
  const LinkedHabitSummary({
    required this.id,
    required this.name,
    required this.archived,
    required this.deleted,
    required this.currentStreak,
    required this.completionRate30,
  });

  final String id;
  final String name;
  final bool archived;
  final bool deleted;
  final int currentStreak;

  /// 30-day completion rate in `0.0..1.0` from `StreakEngine`.
  final double completionRate30;

  bool get isActiveForConsistency => !archived && !deleted;
}

/// Factual goal progress snapshot (never labels "on track" / "behind").
class GoalProgress {
  const GoalProgress({
    required this.daysLeft,
    required this.elapsedFraction,
    required this.linkedConsistency,
    required this.activeLinkedHabits,
    required this.allLinkedHabits,
  });

  /// `targetDate - today`. Negative means overdue by `-daysLeft` days.
  final int daysLeft;

  /// `(today - createdDate) / (targetDate - createdDate)`, clamped to `0..1`.
  final double elapsedFraction;

  /// Mean 30-day completion rate (`0.0..1.0`) of linked non-archived,
  /// non-deleted habits; `null` when there are zero active linked habits.
  final double? linkedConsistency;

  final List<LinkedHabitSummary> activeLinkedHabits;
  final List<LinkedHabitSummary> allLinkedHabits;

  bool get isOverdue => daysLeft < 0;
  int get overdueDays => daysLeft < 0 ? -daysLeft : 0;
}

/// Pure-Dart calculator for goal countdown and factual consistency.
abstract final class GoalProgressCalculator {
  static GoalProgress compute({
    required String createdDate,
    required String targetDate,
    required String today,
    required List<LinkedHabitSummary> linkedHabits,
  }) {
    final daysLeft = LocalDate.daysBetween(today, targetDate);
    final totalSpan = LocalDate.daysBetween(createdDate, targetDate);

    final double elapsedFraction;
    if (totalSpan <= 0) {
      elapsedFraction = daysLeft <= 0 ? 1.0 : 0.0;
    } else {
      final elapsed = LocalDate.daysBetween(createdDate, today);
      final raw = elapsed / totalSpan;
      elapsedFraction = raw < 0.0 ? 0.0 : (raw > 1.0 ? 1.0 : raw);
    }

    final active = linkedHabits
        .where((LinkedHabitSummary h) => h.isActiveForConsistency)
        .toList(growable: false);

    final double? consistency;
    if (active.isEmpty) {
      consistency = null;
    } else {
      final sum = active.fold<double>(
        0.0,
        (double acc, LinkedHabitSummary h) => acc + h.completionRate30,
      );
      consistency = sum / active.length;
    }

    return GoalProgress(
      daysLeft: daysLeft,
      elapsedFraction: elapsedFraction,
      linkedConsistency: consistency,
      activeLinkedHabits: active,
      allLinkedHabits: List<LinkedHabitSummary>.unmodifiable(linkedHabits),
    );
  }
}

/// Pure-Dart validation rules for creating/editing a goal.
abstract final class GoalValidator {
  static const int maxTitleLength = 60;

  static String? validateTitle(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Title is required.';
    }
    if (trimmed.length > maxTitleLength) {
      return 'Title must be $maxTitleLength characters or fewer.';
    }
    return null;
  }

  static String? validateTargetDate({
    required String? targetDate,
    required String today,
    required bool isCreating,
  }) {
    if (targetDate == null || targetDate.isEmpty) {
      return 'Target date is required.';
    }
    try {
      LocalDate.parse(targetDate);
    } catch (_) {
      return 'Enter a valid date.';
    }
    if (isCreating && LocalDate.daysBetween(today, targetDate) < 0) {
      return 'Target date cannot be in the past.';
    }
    return null;
  }
}
