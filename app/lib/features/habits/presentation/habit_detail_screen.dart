import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../milestones/presentation/habit_milestones_section.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/habit_enums.dart';
import 'habit_form_modal.dart';

final habitByIdProvider = FutureProvider.autoDispose.family<Habit?, String>((
  Ref ref,
  String id,
) {
  return ref.watch(habitRepositoryProvider).getById(id);
});

final habitHistoryProvider = FutureProvider.autoDispose
    .family<List<HabitLog>, String>((Ref ref, String habitId) async {
      final today = ref.watch(todayDateProvider);
      final start = LocalDate.addDays(today, -365);
      final logs = await ref
          .watch(logRepositoryProvider)
          .getLogsInRange(startDate: start, endDate: today, habitId: habitId);
      return logs.reversed.toList(growable: false);
    });

class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({required this.habitId, super.key});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitAsync = ref.watch(habitByIdProvider(habitId));
    final historyAsync = ref.watch(habitHistoryProvider(habitId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit details'),
        actions: habitAsync.maybeWhen(
          data: (Habit? habit) {
            if (habit == null) return const <Widget>[];
            return <Widget>[
              IconButton(
                tooltip: 'Edit habit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final changed = await showHabitFormModal(
                    context,
                    existing: habit,
                  );
                  if (changed == true) {
                    ref.invalidate(habitByIdProvider(habitId));
                  }
                },
              ),
            ];
          },
          orElse: () => const <Widget>[],
        ),
      ),
      body: habitAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) =>
            Center(child: Text('Failed to load habit: $err')),
        data: (Habit? habit) {
          if (habit == null) {
            return const Center(child: Text('Habit not found.'));
          }

          final theme = Theme.of(context);
          final color = habitColorFromHex(habit.color);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: color.withValues(alpha: 0.16),
                            child: Icon(
                              habitIconFromKey(habit.icon),
                              color: color,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  habit.name,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  habit.archived
                                      ? '${habit.category} · Archived'
                                      : habit.category,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                if (habit.cueText != null &&
                                    habit.cueText!.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Text(
                                    habit.cueText!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                                if (habit.whyNote != null &&
                                    habit.whyNote!.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 8),
                                  Text(
                                    habit.whyNote!,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      OutlinedButton.icon(
                        icon: Icon(
                          habit.archived
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                        ),
                        label: Text(habit.archived ? 'Unarchive' : 'Archive'),
                        onPressed: () async {
                          await ref
                              .read(habitRepositoryProvider)
                              .archive(habit.id, archived: !habit.archived);
                          ref.invalidate(habitByIdProvider(habitId));
                        },
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Delete'),
                        onPressed: () => _confirmDelete(context, ref, habit),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Recent history', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  historyAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (Object err, StackTrace _) =>
                        Text('Could not load history: $err'),
                    data: (List<HabitLog> logs) {
                      if (logs.isEmpty) {
                        return const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('No logs recorded yet.'),
                          ),
                        );
                      }
                      return Card(
                        child: Column(
                          children: logs.map((HabitLog log) {
                            final icon = switch (log.status) {
                              HabitLogStatus.done => Icons.check_circle_rounded,
                              HabitLogStatus.skipped => Icons.skip_next_rounded,
                              HabitLogStatus.frozen => Icons.ac_unit_rounded,
                            };
                            final label = switch (log.status) {
                              HabitLogStatus.done => 'Done',
                              HabitLogStatus.skipped => 'Skipped',
                              HabitLogStatus.frozen => 'Frozen',
                            };
                            return ListTile(
                              leading: Icon(icon, size: 20),
                              title: Text(log.date),
                              subtitle: log.note != null && log.note!.isNotEmpty
                                  ? Text(log.note!)
                                  : null,
                              trailing: Text(
                                log.value != null &&
                                        habit.type != HabitType.yesNo
                                    ? '$label · ${log.value}'
                                    : label,
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  HabitMilestonesSection(habitId: habit.id),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          'This will remove "${habit.name}" from your habits list. You can archive it instead to keep it tucked away.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(habitRepositoryProvider).softDelete(habit.id);
      if (context.mounted) {
        await Navigator.of(context).maybePop();
      }
    }
  }
}
