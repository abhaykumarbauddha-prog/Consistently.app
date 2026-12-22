import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/checkin/data/checkin_repository.dart';
import '../../features/exam/data/exam_mode_repository.dart';
import '../../features/focus/data/focus_repository.dart';
import '../../features/goals/data/goal_repository.dart';
import '../../features/habits/data/habit_repository.dart';
import '../../features/habits/data/log_repository.dart';
import '../../features/milestones/data/milestone_repository.dart';
import '../../features/mood/data/mood_repository.dart';
import '../../features/settings/data/backup_service.dart';
import '../../features/settings/data/settings_repository.dart';
import '../../features/today/data/hard_day_repository.dart';
import 'app_database.dart';

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((
  Ref ref,
) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final Provider<HabitRepository> habitRepositoryProvider =
    Provider<HabitRepository>(
      (Ref ref) => DriftHabitRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<LogRepository> logRepositoryProvider = Provider<LogRepository>(
  (Ref ref) => DriftLogRepository(ref.watch(appDatabaseProvider)),
);

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) => DriftSettingsRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<BackupService> backupServiceProvider = Provider<BackupService>(
  (Ref ref) => BackupService(ref.watch(appDatabaseProvider)),
);

final Provider<FocusRepository> focusRepositoryProvider =
    Provider<FocusRepository>(
      (Ref ref) => DriftFocusRepository(
        ref.watch(appDatabaseProvider),
        logRepository: ref.watch(logRepositoryProvider),
      ),
    );

final Provider<GoalRepository> goalRepositoryProvider =
    Provider<GoalRepository>(
      (Ref ref) => DriftGoalRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<HardDayRepository> hardDayRepositoryProvider =
    Provider<HardDayRepository>(
      (Ref ref) => DriftHardDayRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<HabitMilestoneRepository> habitMilestoneRepositoryProvider =
    Provider<HabitMilestoneRepository>(
      (Ref ref) =>
          DriftHabitMilestoneRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<CheckinRepository> checkinRepositoryProvider =
    Provider<CheckinRepository>(
      (Ref ref) => DriftCheckinRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<ExamModeRepository> examModeRepositoryProvider =
    Provider<ExamModeRepository>(
      (Ref ref) => DriftExamModeRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<MoodRepository> moodRepositoryProvider =
    Provider<MoodRepository>(
      (Ref ref) => DriftMoodRepository(ref.watch(appDatabaseProvider)),
    );
