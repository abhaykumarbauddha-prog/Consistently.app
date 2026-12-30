import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/rolling_momentum.dart';

/// Compact 21-box color-blind-safe grid tracking the user's current 21-day run
/// toward the Day-21 milestone. Never relies on color alone (adds semantic
/// labels and subtle icon/shape cues).
class LockIn21GridCard extends StatelessWidget {
  const LockIn21GridCard({super.key, required this.momentum});

  final RollingMomentumResult momentum;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final heatmap =
        theme.extension<HeatmapColors>() ??
        (theme.brightness == Brightness.dark
            ? HeatmapColors.dark
            : HeatmapColors.light);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.lockIn21Title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  l10n.lockIn21Progress(
                    momentum.lockInCompletedDays,
                    RollingMomentumCalculator.windowDays,
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: List<Widget>.generate(momentum.days.length, (
                int index,
              ) {
                final status = momentum.days[index];
                final Color fill;
                final String label;
                IconData? cueIcon;

                switch (status) {
                  case LockInDayStatus.completed:
                    fill = heatmap.level4;
                    label = 'Day ${index + 1}: completed';
                    cueIcon = Icons.check_rounded;
                  case LockInDayStatus.hardDayWin:
                    fill = heatmap.level3;
                    label = 'Day ${index + 1}: done (hard day)';
                    cueIcon = Icons.bolt_rounded;
                  case LockInDayStatus.partial:
                    fill = heatmap.level2;
                    label = 'Day ${index + 1}: partial';
                  case LockInDayStatus.missed:
                    fill = heatmap.missed;
                    label = 'Day ${index + 1}: missed';
                  case LockInDayStatus.paused:
                    fill = heatmap.unscheduled;
                    label = 'Day ${index + 1}: paused';
                    cueIcon = Icons.pause_rounded;
                  case LockInDayStatus.empty:
                    fill = heatmap.level0;
                    label = 'Day ${index + 1}: not scheduled';
                }

                return Semantics(
                  label: label,
                  child: Tooltip(
                    message: label,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(5),
                        border: status == LockInDayStatus.paused
                            ? Border.all(
                                color: theme.colorScheme.outlineVariant,
                              )
                            : null,
                      ),
                      child: cueIcon == null
                          ? null
                          : Icon(
                              cueIcon,
                              size: 13,
                              color: status == LockInDayStatus.paused
                                  ? theme.colorScheme.onSurface.withValues(
                                      alpha: 0.6,
                                    )
                                  : Colors.black87,
                            ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
