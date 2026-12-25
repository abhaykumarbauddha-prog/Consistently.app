import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/milestone_engine.dart';

final habitMilestonesStreamProvider = StreamProvider.autoDispose
    .family<List<HabitMilestone>, String>((Ref ref, String habitId) {
      return ref.watch(habitMilestoneRepositoryProvider).watchForHabit(habitId);
    });

/// Displays all 5 streak milestones (7, 21, 30, 66, 100) on HabitDetailScreen
/// with reached dates and editable self-set rewards.
class HabitMilestonesSection extends ConsumerWidget {
  const HabitMilestonesSection({required this.habitId, super.key});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final milestonesAsync = ref.watch(habitMilestonesStreamProvider(habitId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.milestonesTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        milestonesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (Object err, StackTrace _) => Text('$err'),
          data: (List<HabitMilestone> rows) {
            final byThreshold = <int, HabitMilestone>{
              for (final r in rows) r.threshold: r,
            };

            return Card(
              child: Column(
                children: MilestoneEngine.thresholds.map((int threshold) {
                  final row = byThreshold[threshold];
                  final reached = row?.reachedOn != null;
                  final reward = row?.rewardText;

                  return ListTile(
                    leading: Icon(
                      reached
                          ? Icons.workspace_premium_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: reached
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(l10n.milestoneDayLabel(threshold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          reached
                              ? l10n.milestoneReachedOn(row!.reachedOn!)
                              : l10n.milestoneUpcoming,
                        ),
                        if (reward != null && reward.isNotEmpty)
                          Text(
                            reward,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: l10n.milestoneEditReward,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _editReward(
                        context,
                        ref,
                        threshold: threshold,
                        initialReward: reward,
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _editReward(
    BuildContext context,
    WidgetRef ref, {
    required int threshold,
    String? initialReward,
  }) async {
    final saved = await showDialog<String?>(
      context: context,
      builder: (_) => _MilestoneRewardDialog(
        threshold: threshold,
        initialReward: initialReward,
      ),
    );
    if (saved == null) return;
    await ref
        .read(habitMilestoneRepositoryProvider)
        .setRewardText(
          habitId: habitId,
          threshold: threshold,
          rewardText: saved,
        );
  }
}

class _MilestoneRewardDialog extends StatefulWidget {
  const _MilestoneRewardDialog({required this.threshold, this.initialReward});

  final int threshold;
  final String? initialReward;

  @override
  State<_MilestoneRewardDialog> createState() => _MilestoneRewardDialogState();
}

class _MilestoneRewardDialogState extends State<_MilestoneRewardDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialReward ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.milestoneDayLabel(widget.threshold)),
      content: TextField(
        controller: _controller,
        maxLength: MilestoneEngine.maxRewardLength,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.milestoneRewardLabel),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.milestoneSave),
        ),
      ],
    );
  }
}
