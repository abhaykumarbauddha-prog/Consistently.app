import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../today/presentation/today_controller.dart';
import '../data/settings_repository.dart';
import '../domain/workspace_modules.dart';

final StreamProvider<Map<String, String>> _workspaceSettingsStreamProvider =
    StreamProvider<Map<String, String>>(
      (Ref ref) => ref.watch(settingsRepositoryProvider).watchAll(),
    );

final StreamProvider<List<Habit>> _workspaceHabitsStreamProvider =
    StreamProvider<List<Habit>>(
      (Ref ref) => ref.watch(habitRepositoryProvider).watchAll(),
    );

/// Resolves [WorkspaceModules] from local settings, existing habit presence,
/// and the current local date key. Never performs network calls.
final Provider<WorkspaceModules> workspaceModulesProvider =
    Provider<WorkspaceModules>((Ref ref) {
      final settings =
          ref.watch(_workspaceSettingsStreamProvider).asData?.value ??
          const <String, String>{};
      final habits =
          ref.watch(_workspaceHabitsStreamProvider).asData?.value ??
          const <Habit>[];
      final today = ref.watch(todayDateProvider);

      return WorkspaceModules.fromSettings(
        settings: settings,
        hasExistingUserData: habits.isNotEmpty,
        today: today,
      );
    });

/// Count of non-archived habits used by the 1–3 keystone habits guardrail.
final Provider<int> activeHabitCountProvider = Provider<int>((Ref ref) {
  final habits =
      ref.watch(_workspaceHabitsStreamProvider).asData?.value ??
      const <Habit>[];
  return habits.where((Habit h) => !h.archived).length;
});
