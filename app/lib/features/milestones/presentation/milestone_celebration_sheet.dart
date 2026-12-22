import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Shows a calm celebration bottom sheet for newly reached milestone(s).
///
/// Uses built-in Flutter animations only and respects the platform's
/// reduce-motion setting (`MediaQuery.disableAnimationsOf(context)`).
Future<void> showMilestoneCelebrationSheet(
  BuildContext context, {
  required String habitName,
  required List<HabitMilestone> milestones,
}) {
  if (milestones.isEmpty) return Future<void>.value();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (BuildContext ctx) => _MilestoneCelebrationSheet(
      habitName: habitName,
      milestones: milestones,
    ),
  );
}

class _MilestoneCelebrationSheet extends StatelessWidget {
  const _MilestoneCelebrationSheet({
    required this.habitName,
    required this.milestones,
  });

  final String habitName;
  final List<HabitMilestone> milestones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final badge = Icon(
      Icons.workspace_premium_rounded,
      size: 48,
      color: theme.colorScheme.primary,
    );

    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (reduceMotion)
            badge
          else
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.7, end: 1.0),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) {
                return Transform.scale(scale: value, child: child);
              },
              child: badge,
            ),
          const SizedBox(height: 12),
          Text(
            l10n.milestoneCelebrationTitle,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            habitName,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ...milestones.map(
            (HabitMilestone m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: <Widget>[
                  Text(
                    l10n.milestoneDayLabel(m.threshold),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  if (m.rewardText != null && m.rewardText!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        m.rewardText!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.milestoneCelebrationButton),
            ),
          ),
        ],
      ),
    );

    if (reduceMotion) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 280),
      builder: (BuildContext context, double opacity, Widget? child) {
        return Opacity(opacity: opacity, child: child);
      },
      child: content,
    );
  }
}
