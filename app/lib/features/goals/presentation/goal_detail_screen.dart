import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/goal_progress.dart';
import 'goal_form_sheet.dart';
import 'goals_controller.dart';
import 'widgets/goal_countdown_text.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(goalsWithProgressProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace _) => Center(child: Text('$e')),
        data: (List<GoalWithProgress> all) {
          final item = all
              .where((GoalWithProgress g) => g.goal.id == goalId)
              .firstOrNull;
          if (item == null) {
            return Center(child: Text(l10n.goalsEmpty));
          }

          final goal = item.goal;
          final progress = item.progress;
          final countdown = formatGoalCountdown(l10n, progress);
          final consistency = progress.linkedConsistency;
          final repo = ref.read(goalRepositoryProvider);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            goal.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          if (goal.notes != null &&
                              goal.notes!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(goal.notes!),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(countdown),
                              Text(goal.targetDate),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: progress.elapsedFraction,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            consistency == null
                                ? l10n.goalsNoActiveLinks
                                : '${l10n.goalsConsistencyLabel}: ${(consistency * 100).round()}%',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.goalsFieldLinkedHabits,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (progress.allLinkedHabits.isEmpty)
                    Text(l10n.goalsNoActiveLinks)
                  else
                    ...progress.allLinkedHabits.map(
                      (LinkedHabitSummary h) => Card(
                        child: ListTile(
                          title: Text(h.name),
                          subtitle: h.isActiveForConsistency
                              ? Text(
                                  '${(h.completionRate30 * 100).round()}% · 30d',
                                )
                              : Text(l10n.goalsArchivedBadge),
                          trailing: h.isActiveForConsistency
                              ? Text('${h.currentStreak}d')
                              : null,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: () =>
                            repo.setCompleted(goal.id, !item.isCompleted),
                        icon: Icon(
                          item.isCompleted
                              ? Icons.replay_rounded
                              : Icons.check_circle_outline_rounded,
                        ),
                        label: Text(
                          item.isCompleted
                              ? l10n.goalsMarkIncomplete
                              : l10n.goalsMarkCompleted,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => showGoalFormModal(
                          context,
                          existing: goal,
                          initialHabitIds: progress.activeLinkedHabits
                              .map((LinkedHabitSummary h) => h.id)
                              .toList(),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.goalsEdit),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            repo.setArchived(goal.id, !goal.archived),
                        icon: Icon(
                          goal.archived
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                        ),
                        label: Text(
                          goal.archived
                              ? l10n.goalsUnarchive
                              : l10n.goalsArchive,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (BuildContext ctx) => AlertDialog(
                              title: Text(l10n.goalsDeleteTitle),
                              content: Text(l10n.goalsDeleteBody),
                              actions: <Widget>[
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await repo.softDelete(goal.id);
                            if (context.mounted) context.pop();
                          }
                        },
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        label: Text(
                          'Delete',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
