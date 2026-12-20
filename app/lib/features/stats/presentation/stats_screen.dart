import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final heatmap = Theme.of(context).extension<HeatmapColors>()!;

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('Stats & Heatmap', style: textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                '90-day heatmaps arrive in Phase 5.',
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.65),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Design-system preview of the color-blind-safe 5-level scale.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: heatmap.levels
                    .map(
                      (color) => Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(
                            AppColors.radiusHeatmapCell,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
