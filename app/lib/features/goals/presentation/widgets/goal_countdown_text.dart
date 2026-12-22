import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/goal_progress.dart';

/// Formats factual countdown copy from [GoalProgress] (no predictions).
String formatGoalCountdown(AppLocalizations l10n, GoalProgress progress) {
  if (progress.isOverdue) {
    return l10n.goalsOverdueBy(progress.overdueDays);
  }
  if (progress.daysLeft == 0) {
    return l10n.goalsDueToday;
  }
  return l10n.goalsDaysLeft(progress.daysLeft);
}
