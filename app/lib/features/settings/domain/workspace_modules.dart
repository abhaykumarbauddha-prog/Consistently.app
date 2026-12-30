import '../../stats/domain/local_date.dart';

/// Pure-Dart policy for Minimal Mode (progressive disclosure) and optional
/// workspace module visibility on Today.
class WorkspaceModules {
  const WorkspaceModules({
    required this.minimalModeEnabled,
    required this.goalsOnToday,
    required this.top3Priorities,
    required this.eveningCheckin,
    required this.moodAndEnergy,
    required this.examMode,
    required this.daysSinceFirstLaunch,
  });

  // Canonical key names matching `SettingKeys` in settings_repository.dart.
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyFirstLaunchDate = 'first_launch_date';
  static const String keyMinimalModeEnabled = 'minimal_mode_enabled';
  static const String keyModuleGoalsEnabled = 'module_goals_enabled';
  static const String keyModuleTop3Enabled = 'module_top3_enabled';
  static const String keyModuleEveningCheckinEnabled =
      'module_evening_checkin_enabled';
  static const String keyModuleMoodEnabled = 'module_mood_enabled';
  static const String keyModuleExamModeEnabled = 'module_exam_mode_enabled';

  /// Recommended number of keystone habits for a user's first 21 days.
  static const int keystoneHabitLimit = 3;

  /// Number of days after first launch before the unlock-modules nudge appears
  /// and before the 4th-habit onboarding guardrail turns off.
  static const int earlyDaysThreshold = 7;

  final bool minimalModeEnabled;
  final bool goalsOnToday;
  final bool top3Priorities;
  final bool eveningCheckin;
  final bool moodAndEnergy;
  final bool examMode;
  final int daysSinceFirstLaunch;

  bool get showGoalsCard => !minimalModeEnabled && goalsOnToday;
  bool get showTop3Card => !minimalModeEnabled && top3Priorities;
  bool get showEveningCheckin => !minimalModeEnabled && eveningCheckin;
  bool get showMoodChip => !minimalModeEnabled && moodAndEnergy;
  bool get showExamMode => !minimalModeEnabled && examMode;

  /// Subtle non-intrusive card to unlock extra modules after Day 7.
  bool get showUnlockModulesPrompt =>
      minimalModeEnabled && daysSinceFirstLaunch >= earlyDaysThreshold;

  /// True during the user's first 7 days (days 0..6 since first launch).
  bool get isWithinFirst7Days => daysSinceFirstLaunch < earlyDaysThreshold;

  /// Resolves defaults from the `settings` table:
  /// - Fresh install (no explicit `minimal_mode_enabled` and no existing user
  ///   data/onboarding): defaults `minimalModeEnabled` to `true`.
  /// - Upgrade (existing habits or `onboarding_complete == 'true'` with no
  ///   explicit `minimal_mode_enabled` flag): defaults to `false` so nothing
  ///   already in use is hidden.
  factory WorkspaceModules.fromSettings({
    required Map<String, String> settings,
    required bool hasExistingUserData,
    required String today,
  }) {
    final explicitMinimal = settings[keyMinimalModeEnabled];
    final onboardingDone = settings[keyOnboardingComplete] == 'true';
    final isExistingUpgrade = hasExistingUserData || onboardingDone;

    final minimalModeEnabled = explicitMinimal != null
        ? explicitMinimal == 'true'
        : !isExistingUpgrade;

    final firstLaunch = settings[keyFirstLaunchDate];
    final daysSinceFirstLaunch = _computeDaysSince(firstLaunch, today);

    return WorkspaceModules(
      minimalModeEnabled: minimalModeEnabled,
      goalsOnToday: _parseBool(settings[keyModuleGoalsEnabled], true),
      top3Priorities: _parseBool(settings[keyModuleTop3Enabled], true),
      eveningCheckin: _parseBool(
        settings[keyModuleEveningCheckinEnabled],
        true,
      ),
      moodAndEnergy: _parseBool(settings[keyModuleMoodEnabled], true),
      examMode: _parseBool(settings[keyModuleExamModeEnabled], true),
      daysSinceFirstLaunch: daysSinceFirstLaunch,
    );
  }

  /// Whether to show the calm, non-blocking 4th-habit tip when adding a habit.
  static bool shouldShowKeystoneTip({
    required int activeHabitCount,
    required int daysSinceFirstLaunch,
  }) {
    return activeHabitCount >= keystoneHabitLimit &&
        daysSinceFirstLaunch < earlyDaysThreshold;
  }

  static bool _parseBool(String? raw, bool fallback) {
    if (raw == null) return fallback;
    return raw == 'true';
  }

  static int _computeDaysSince(String? firstLaunchDate, String today) {
    if (firstLaunchDate == null || firstLaunchDate.isEmpty) return 0;
    try {
      final start = LocalDate.parse(firstLaunchDate);
      final current = LocalDate.parse(today);
      final diff = current.difference(start).inDays;
      return diff < 0 ? 0 : diff;
    } on FormatException {
      return 0;
    }
  }
}
