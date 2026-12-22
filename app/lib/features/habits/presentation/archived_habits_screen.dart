import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../../l10n/generated/app_localizations.dart';

final StreamProvider<List<Habit>> archivedHabitsStreamProvider =
    StreamProvider.autoDispose<List<Habit>>((Ref ref) {
      return ref
          .watch(habitRepositoryProvider)
          .watchAll(includeArchived: true)
          .map(
            (List<Habit> habits) =>
                habits.where((Habit h) => h.archived).toList(growable: false),
          );
    });

class ArchivedHabitsScreen extends ConsumerWidget {
  const ArchivedHabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final archivedAsync = ref.watch(archivedHabitsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsArchivedHabits)),
      body: archivedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) => Center(child: Text('$err')),
        data: (List<Habit> habits) {
          if (habits.isEmpty) {
            return Center(child: Text(l10n.archivedEmpty));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: habits.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final habit = habits[index];
              final color = habitColorFromHex(habit.color);
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.16),
                    child: Icon(habitIconFromKey(habit.icon), color: color),
                  ),
                  title: Text(habit.name),
                  subtitle: Text(habit.category),
                  onTap: () => context.push('/habits/${habit.id}'),
                  trailing: TextButton(
                    onPressed: () => ref
                        .read(habitRepositoryProvider)
                        .archive(habit.id, archived: false),
                    child: Text(l10n.actionUnarchive),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
