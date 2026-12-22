import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/streak_models.dart';

/// Plain-grid 90-day heatmap widget (zero third-party chart packages).
///
/// Uses the theme's color-blind-safe 5-level [HeatmapColors] extension and
/// keeps `missed` days visually distinct from `unscheduled` days.
class HeatmapGrid extends StatelessWidget {
  const HeatmapGrid({
    required this.days,
    this.tinyDates = const <String>{},
    this.onDayTap,
    super.key,
  });

  final List<HeatmapDay> days;
  final Set<String> tinyDates;
  final void Function(HeatmapDay day)? onDayTap;

  @override
  Widget build(BuildContext context) {
    final heatmap = Theme.of(context).extension<HeatmapColors>()!;
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // 15 columns × 6 rows = 90 cells (fits cleanly even at 360px).
            const crossAxisCount = 15;
            const spacing = 4.0;
            final cellSize =
                ((constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                        crossAxisCount)
                    .clamp(10.0, 28.0);

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: days.map((HeatmapDay day) {
                final style = _styleForDay(day, heatmap, colors);
                final tooltip = '${day.date} · ${_labelForDay(day)}';

                return Tooltip(
                  message: tooltip,
                  child: Semantics(
                    label: tooltip,
                    button: onDayTap != null,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppColors.radiusHeatmapCell,
                      ),
                      onTap: onDayTap == null ? null : () => onDayTap!(day),
                      child: Container(
                        key: ValueKey<String>('heatmap-${day.date}'),
                        width: cellSize,
                        height: cellSize,
                        decoration: BoxDecoration(
                          color: style.color,
                          borderRadius: BorderRadius.circular(
                            AppColors.radiusHeatmapCell,
                          ),
                          border: style.border,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _LegendSwatch(color: heatmap.unscheduled, label: 'Unscheduled'),
            _LegendSwatch(
              color: heatmap.missed,
              label: 'Missed',
              bordered: true,
              borderColor: colors.error.withValues(alpha: 0.55),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Less ',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                ...heatmap.levels.map(
                  (Color c) => Container(
                    width: 11,
                    height: 11,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  ' More',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  _CellStyle _styleForDay(
    HeatmapDay day,
    HeatmapColors heatmap,
    ColorScheme colors,
  ) {
    switch (day.outcome) {
      case DayOutcome.done:
        final level = day.level.clamp(0, 4);
        return _CellStyle(color: heatmap.levels[level]);
      case DayOutcome.missed:
        return _CellStyle(
          color: heatmap.missed,
          border: Border.all(
            color: colors.error.withValues(alpha: 0.55),
            width: 1,
          ),
        );
      case DayOutcome.skipped:
      case DayOutcome.frozen:
        return _CellStyle(
          color: heatmap.level0,
          border: Border.all(
            color: colors.primary.withValues(alpha: 0.45),
            width: 1,
          ),
        );
      case DayOutcome.paused:
        return _CellStyle(
          color: heatmap.unscheduled,
          border: Border.all(
            color: colors.secondary.withValues(alpha: 0.6),
            width: 1.5,
          ),
        );
      case DayOutcome.pending:
        return _CellStyle(
          color: heatmap.level0,
          border: Border.all(color: colors.outline, width: 1),
        );
      case DayOutcome.unscheduled:
      case DayOutcome.beforeCreation:
        return _CellStyle(color: heatmap.unscheduled);
    }
  }

  String _labelForDay(HeatmapDay day) {
    switch (day.outcome) {
      case DayOutcome.done:
        final prefix = tinyDates.contains(day.date)
            ? 'Done (hard day)'
            : 'Done';
        return '$prefix (level ${day.level}/4)';
      case DayOutcome.missed:
        return 'Missed';
      case DayOutcome.skipped:
        return 'Skipped';
      case DayOutcome.frozen:
        return 'Frozen';
      case DayOutcome.paused:
        return 'Paused';
      case DayOutcome.pending:
        return 'Pending';
      case DayOutcome.unscheduled:
      case DayOutcome.beforeCreation:
        return 'Not scheduled';
    }
  }
}

class _CellStyle {
  const _CellStyle({required this.color, this.border});

  final Color color;
  final Border? border;
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({
    required this.color,
    required this.label,
    this.bordered = false,
    this.borderColor,
  });

  final Color color;
  final String label;
  final bool bordered;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            border: bordered && borderColor != null
                ? Border.all(color: borderColor!)
                : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
