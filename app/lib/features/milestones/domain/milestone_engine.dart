import '../../stats/domain/local_date.dart';

/// Pure-Dart rules for streak milestones and self-set rewards (Phase 16).
abstract final class MilestoneEngine {
  static const List<int> thresholds = <int>[7, 21, 30, 66, 100];
  static const int maxRewardLength = 80;

  /// Returns thresholds newly reached when moving from [previousStreak] to
  /// [newStreak], excluding any threshold already recorded in [alreadyReached].
  ///
  /// Handles jumps across multiple thresholds at once (e.g. `0 -> 30` yields
  /// `[7, 21, 30]`). A threshold already in [alreadyReached] is never returned
  /// again even if the streak later resets and climbs back.
  static List<int> newlyReachedThresholds({
    required int previousStreak,
    required int newStreak,
    required Set<int> alreadyReached,
  }) {
    if (newStreak <= previousStreak) return const <int>[];
    return thresholds
        .where(
          (int t) =>
              t > previousStreak &&
              t <= newStreak &&
              !alreadyReached.contains(t),
        )
        .toList(growable: false);
  }

  /// Only log changes on `today` or `yesterday` trigger a celebration sheet.
  /// Backfilled edits to older days mark milestones silently.
  static bool shouldCelebrateForDate({
    required String editedDate,
    required String today,
  }) {
    if (editedDate == today) return true;
    final yesterday = LocalDate.addDays(today, -1);
    return editedDate == yesterday;
  }

  /// Validates optional reward text (max 80 chars trimmed).
  static String? validateRewardText(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.length > maxRewardLength) {
      return 'Reward must be $maxRewardLength characters or fewer.';
    }
    return null;
  }
}
