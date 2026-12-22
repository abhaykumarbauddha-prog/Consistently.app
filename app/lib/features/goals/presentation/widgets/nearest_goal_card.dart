import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../goals_controller.dart';
import 'goal_countdown_text.dart';

/// Compact Today card for the single active goal with the nearest deadline.
/// Renders nothing when no active goal exists.
class NearestGoalCard extends ConsumerWidget {
  const NearestGoalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearestAsync = ref.watch(nearestActiveGoalProvider);
    final l10n = AppLocalizations.of(context);

    return nearestAsync.maybeWhen(
      data: (GoalWithProgress? item) {
        if (item == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final countdown = formatGoalCountdown(l10n, item.progress);
        final consistency = item.progress.linkedConsistency;
        final consistencyText = consistency == null
            ? l10n.goalsNoActiveLinks
            : '${(consistency * 100).round()}% · ${l10n.goalsConsistencyLabel}';

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            button: true,
            label:
                '${l10n.goalsNextDeadline}: ${item.goal.title}, $countdown, $consistencyText',
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/goals/${item.goal.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.flag_outlined,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.goal.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            countdown,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: item.progress.isOverdue
                                  ? colors.error
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: item.progress.elapsedFraction,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        consistencyText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
