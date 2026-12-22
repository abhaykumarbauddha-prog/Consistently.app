import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'goal_form_sheet.dart';
import 'goals_controller.dart';
import 'widgets/goal_countdown_text.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(goalsWithProgressProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.goalsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.goalsShowArchived,
            icon: Icon(
              _showArchived
                  ? Icons.inventory_2_rounded
                  : Icons.inventory_2_outlined,
            ),
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.goalsAdd,
        onPressed: () => showGoalFormModal(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace _) => Center(child: Text('$e')),
        data: (List<GoalWithProgress> all) {
          final visible = _showArchived
              ? all
              : all.where((GoalWithProgress g) => !g.goal.archived).toList();

          if (visible.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.flag_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      l10n.goalsEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => showGoalFormModal(context),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.goalsAdd),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int index) {
                  final item = visible[index];
                  final countdown = formatGoalCountdown(l10n, item.progress);
                  final consistency = item.progress.linkedConsistency;
                  final consistencyText = consistency == null
                      ? l10n.goalsNoActiveLinks
                      : '${(consistency * 100).round()}% · ${l10n.goalsConsistencyLabel}';

                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/goals/${item.goal.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    item.goal.title,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                if (item.isCompleted)
                                  Chip(label: Text(l10n.goalsCompletedBadge))
                                else if (item.goal.archived)
                                  Chip(label: Text(l10n.goalsArchivedBadge))
                                else
                                  Text(
                                    countdown,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: item.progress.isOverdue
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.error
                                              : null,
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
                            const SizedBox(height: 8),
                            Text(
                              '${item.goal.targetDate} · $consistencyText',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
