import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../stats/domain/streak_models.dart';
import '../domain/challenge_models.dart';

/// Privacy-safe shareable progress card.
///
/// Intentionally displays ONLY the challenge name, streak, completed-day
/// count, and sprint heatmap — never habit notes or other habit names.
class ShareProgressCard extends StatelessWidget {
  const ShareProgressCard({required this.progress, super.key});

  final ChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heatmap = theme.extension<HeatmapColors>()!;
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    progress.challengeName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.accentBorder),
                  ),
                  child: Text(
                    '${progress.currentStreak}d streak',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${progress.completedDays}/${progress.totalDays} days completed',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: progress.heatmapCells.map((HeatmapDay day) {
                final color = switch (day.outcome) {
                  DayOutcome.done => heatmap.level4,
                  DayOutcome.missed => heatmap.missed,
                  DayOutcome.skipped || DayOutcome.frozen => heatmap.level0,
                  _ => heatmap.unscheduled,
                };
                return Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(
                      AppColors.radiusHeatmapCell,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              'Consistently',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
