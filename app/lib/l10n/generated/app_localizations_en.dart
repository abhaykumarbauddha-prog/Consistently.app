// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Consistently';

  @override
  String get navToday => 'Today';

  @override
  String get navStats => 'Stats';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navSettings => 'Settings';

  @override
  String get todayEmptyTitle => 'Start with one habit';

  @override
  String get todayEmptySubtitle =>
      'Tap any starter habit below to add it to Today.';

  @override
  String get todayNoScheduled => 'No habits scheduled for today.';

  @override
  String get todayAddHabit => 'Add habit';

  @override
  String get bounceBackTitle => 'Bounce back — never miss twice';

  @override
  String get bounceBackSubtitle =>
      'You missed your last scheduled day. One check-in today keeps the momentum.';

  @override
  String get actionSkipToday => 'Skip today';

  @override
  String get actionFreezeToday => 'Freeze today';

  @override
  String get actionAddNote => 'Add note';

  @override
  String get actionEditNote => 'Edit note';

  @override
  String get actionViewDetails => 'View details / Edit';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionArchive => 'Archive';

  @override
  String get actionUnarchive => 'Unarchive';

  @override
  String get freezeLimitReached =>
      'Monthly freeze limit reached (2/2 used this month).';

  @override
  String get freezeHelper => 'Protects your streak without adding to it.';

  @override
  String get statsHeatmapTitle => '90-day heatmap';

  @override
  String get statsOverall => 'Overall';

  @override
  String get calendarHint => 'Tap any day to view or edit habit statuses.';

  @override
  String get calendarDone => 'Done';

  @override
  String get calendarSkip => 'Skip';

  @override
  String get calendarFreeze => 'Freeze';

  @override
  String get calendarClear => 'Clear';

  @override
  String get calendarNoHabits => 'No active habits yet.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsAccentColor => 'Accent color';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी (Beta)';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsWeekStartsOn => 'Week starts on';

  @override
  String get weekdayMonday => 'Monday';

  @override
  String get weekdaySunday => 'Sunday';

  @override
  String get settingsMonthlyFreeze => 'Monthly freeze allowance';

  @override
  String get settingsMonthlyFreezeSub =>
      'Applies per habit each calendar month';

  @override
  String get settingsDefaultReminder => 'Default reminder time';

  @override
  String get settingsQuickAddHotkey => 'Quick-add hotkey';

  @override
  String get remindersUnsupportedPlatform =>
      'Scheduled reminders are not supported on this platform.';

  @override
  String get settingsArchivedHabits => 'Archived habits';

  @override
  String get settingsArchivedSub => 'View, unarchive, or inspect history';

  @override
  String get archivedEmpty => 'No archived habits.';

  @override
  String get settingsDataBackup => 'Data & backup';

  @override
  String get settingsExportJson => 'Export JSON backup';

  @override
  String get settingsExportJsonSub =>
      'Full versioned backup (schema v9, includes mood logs)';

  @override
  String get settingsExportCsv => 'Export CSV';

  @override
  String get settingsExportCsvSub => 'Logs flattened with habit names';

  @override
  String get settingsImportJson => 'Import JSON backup';

  @override
  String get settingsImportJsonSub => 'Validated merge or replace';

  @override
  String get settingsDeleteAll => 'Delete all data';

  @override
  String get settingsDeleteAllSub => 'Double-confirmed permanent wipe';

  @override
  String get settingsAboutTitle => 'About Consistently';

  @override
  String get settingsAboutSub => 'Offline-first habit tracker · v0.1.0';

  @override
  String get habitDetailsTitle => 'Habit details';

  @override
  String get habitNotFound => 'Habit not found.';

  @override
  String get habitRecentHistory => 'Recent history';

  @override
  String get habitNoLogsYet => 'No logs recorded yet.';

  @override
  String get habitDeleteDialogTitle => 'Delete habit?';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingDone => 'Get started';

  @override
  String get onboardingWelcomeTitle => 'Fix your routine, one day at a time';

  @override
  String get onboardingWelcomeBody =>
      'Fast, honest, offline-first habit tracking built for students and developers. No account needed.';

  @override
  String get onboardingHabitsTitle => 'Pick up to 3 starter habits';

  @override
  String get onboardingHabitsBody =>
      'You can always edit, reorder, or add more later.';

  @override
  String get onboardingRemindersTitle => 'Stay gently reminded';

  @override
  String get onboardingRemindersBody =>
      'Enable local reminders so you never forget your scheduled habits. Completely optional.';

  @override
  String get onboardingEnableReminders => 'Enable reminders';

  @override
  String get onboardingRemindersEnabled => 'Reminders enabled';

  @override
  String get onboardingRemindersDenied =>
      'Permission denied — you can enable it later in system settings.';

  @override
  String get focusTitle => 'Focus session';

  @override
  String get focusFreeFocus => 'Free focus';

  @override
  String get focusCustomMinutes => 'Custom (5–180 min)';

  @override
  String get focusStart => 'Start focus';

  @override
  String get focusStopEarly => 'Stop early';

  @override
  String get focusDistracted => 'I got distracted';

  @override
  String get focusDistractionsLabel => 'Distractions';

  @override
  String get focusCompletedTitle => 'Session complete';

  @override
  String get focusStoppedTitle => 'Session stopped early';

  @override
  String get focusStartBreak => 'Start break';

  @override
  String get focusSkipBreak => 'Done';

  @override
  String get focusNoPauseHint =>
      'No pause — stop early if you need to step away.';

  @override
  String get focusCreditedUnderMin =>
      'Under 1 minute — saved, no habit minutes credited.';

  @override
  String get focusStatsTitle => 'Focus sessions';

  @override
  String get focusTodayMinutes => 'Today';

  @override
  String get focusLast7Minutes => 'Last 7 days';

  @override
  String get focusSessionCount => 'Sessions';

  @override
  String get goalsTitle => 'Goals';

  @override
  String get goalsEmpty =>
      'No goals yet. Add one with a deadline to track your linked habits.';

  @override
  String get goalsAdd => 'Add goal';

  @override
  String get goalsEdit => 'Edit goal';

  @override
  String get goalsFieldTitle => 'Goal title';

  @override
  String get goalsFieldNotes => 'Notes (optional)';

  @override
  String get goalsFieldTargetDate => 'Target date';

  @override
  String get goalsFieldLinkedHabits => 'Linked habits';

  @override
  String goalsDaysLeft(int count) {
    return '$count days left';
  }

  @override
  String get goalsDueToday => 'Due today';

  @override
  String goalsOverdueBy(int count) {
    return 'Overdue by $count days';
  }

  @override
  String get goalsConsistencyLabel => '30-day consistency';

  @override
  String get goalsNoActiveLinks => 'No active linked habits';

  @override
  String get goalsMarkCompleted => 'Mark completed';

  @override
  String get goalsMarkIncomplete => 'Reopen goal';

  @override
  String get goalsCompletedBadge => 'Completed';

  @override
  String get goalsArchivedBadge => 'Archived';

  @override
  String get goalsArchive => 'Archive';

  @override
  String get goalsUnarchive => 'Unarchive';

  @override
  String get goalsDeleteTitle => 'Delete goal?';

  @override
  String get goalsDeleteBody =>
      'This removes the goal and its habit links. Your habits and logs stay intact.';

  @override
  String get goalsShowArchived => 'Show archived';

  @override
  String get goalsNextDeadline => 'Next goal';

  @override
  String get hardDayTitle => 'Hard day';

  @override
  String get hardDayToggleLabel => 'Hard day mode';

  @override
  String hardDayUsage(int used, int max) {
    return '$used/$max hard days used this month';
  }

  @override
  String hardDayLimitReached(int used, int max) {
    return 'Monthly hard day limit reached ($used/$max used this month).';
  }

  @override
  String get hardDayActiveBanner =>
      'Hard day active — reduced targets shown for today.';

  @override
  String hardDayReducedTarget(int target) {
    return 'Hard day target: $target';
  }

  @override
  String get hardDayDoneLabel => 'Done (hard day)';

  @override
  String get hardDayCompletionsStat => 'Hard-day completions';

  @override
  String get hardDayIntroTitle => 'What is Hard Day mode?';

  @override
  String get hardDayIntroBody =>
      'Some days are rough. Turning on Hard Day lowers count and timed targets for today (your custom tiny target, or 1/3 rounded up, minimum 1). Your streak stays honest and these completions are clearly labeled as hard-day completions. Max 4 per month.';

  @override
  String get hardDayIntroGotIt => 'Got it';

  @override
  String get habitTinyTargetLabel => 'Tiny target (Hard day, optional)';

  @override
  String get habitTinyTargetHint => 'Leave blank to use 1/3 of target (min 1)';

  @override
  String get milestonesTitle => 'Milestones';

  @override
  String milestoneDayLabel(int days) {
    return '$days-day streak';
  }

  @override
  String milestoneReachedOn(String date) {
    return 'Reached on $date';
  }

  @override
  String get milestoneUpcoming => 'Upcoming';

  @override
  String get milestoneRewardLabel => 'Self-set reward (optional)';

  @override
  String get milestoneEditReward => 'Edit reward';

  @override
  String get milestoneSave => 'Save';

  @override
  String get milestoneCelebrationTitle => 'Milestone reached';

  @override
  String get milestoneCelebrationButton => 'Keep going';

  @override
  String get top3Title => 'Daily Top 3';

  @override
  String get top3AddHint => 'Add a priority for today...';

  @override
  String get top3AddButton => 'Add';

  @override
  String get top3Empty =>
      'Pick up to 3 priorities for today (separate from streaks).';

  @override
  String get top3LimitReached => '3/3 priorities added for today.';

  @override
  String get checkinTitle => 'Evening check-in';

  @override
  String get checkinPromptTitle => 'Ready for a 30-second evening check-in?';

  @override
  String get checkinPromptAction => 'Check in';

  @override
  String get checkinBlockerLabel => 'Main blocker (optional)';

  @override
  String get checkinNoteLabel => 'One-line note (optional)';

  @override
  String get checkinSaveButton => 'Save check-in';

  @override
  String get checkinSavedToast => 'Evening check-in saved.';

  @override
  String get blockerTired => 'Tired';

  @override
  String get blockerPhone => 'Phone / social media';

  @override
  String get blockerMotivation => 'Low motivation';

  @override
  String get blockerWork => 'Too much work';

  @override
  String get blockerUnexpected => 'Unexpected event';

  @override
  String get blockerOther => 'Other';

  @override
  String get checkinInsightTitle => 'Priorities & check-ins';

  @override
  String get checkinPrioritiesRate7 => 'Top 3 (7 days)';

  @override
  String checkinTopBlockerFormat(String blocker, int count, int total) {
    return '$blocker on $count of $total check-ins';
  }

  @override
  String get examModeTitle => 'Exam mode';

  @override
  String get examModeNameLabel => 'Exam name';

  @override
  String get examModeDefaultName => 'Exams';

  @override
  String get examModeDateLabel => 'Exam date';

  @override
  String get examModeKeepActiveLabel => 'Keep active during exams';

  @override
  String get examModeActivateButton => 'Start exam mode';

  @override
  String get examModeEndEarlyButton => 'End early';

  @override
  String examModeCountdown(int days, String name) {
    return '$days days to $name';
  }

  @override
  String examModeTodayBanner(String name) {
    return '$name is today';
  }

  @override
  String examModePausedSection(int count) {
    return 'Paused for exams ($count)';
  }

  @override
  String get examModePausedBadge => 'Paused';

  @override
  String get habitCueLabel => 'When & where (cue, optional)';

  @override
  String get habitCueHint => 'After dinner, at my desk';

  @override
  String get skipWhyTitle => 'Before you skip';

  @override
  String get skipWhyDoIt => 'I\'ll do it';

  @override
  String get skipWhySkipAnyway => 'Skip anyway';

  @override
  String get moodChipLabel => 'How are you today?';

  @override
  String moodLoggedLabel(int mood, int energy) {
    return 'Mood $mood/5 · Energy $energy/5';
  }

  @override
  String get moodSheetTitle => 'Mood & energy';

  @override
  String get moodLabel => 'Mood';

  @override
  String get energyLabel => 'Energy';

  @override
  String get moodSaveButton => 'Save';

  @override
  String get moodScale1 => 'Very low';

  @override
  String get moodScale2 => 'Low';

  @override
  String get moodScale3 => 'Okay';

  @override
  String get moodScale4 => 'Good';

  @override
  String get moodScale5 => 'Great';

  @override
  String get moodInsightsTitle => 'Mood & energy';

  @override
  String moodInsightsNeedMore(int count) {
    return 'Log $count/14 days to view mood & energy summaries.';
  }

  @override
  String get moodEnergyByWeekday => 'Average energy by weekday';

  @override
  String moodHighCompletionBucket(int days, String avg) {
    return '>=80% habit days (${days}d): $avg';
  }

  @override
  String moodLowCompletionBucket(int days, String avg) {
    return '<80% habit days (${days}d): $avg';
  }

  @override
  String get moodPrivacyNote =>
      'Mood and energy logs stay strictly on-device, are included in JSON exports, and are removed by Delete all data.';

  @override
  String get authSectionTitle => 'Account & sync';

  @override
  String get authGuestNote =>
      'You are using guest mode. Sign in only if you want optional cloud sync.';

  @override
  String get authEmailOtpButton => 'Email code';

  @override
  String get authGoogleButton => 'Google';

  @override
  String get authAppleButton => 'Apple';

  @override
  String get authEmailLabel => 'Email address';

  @override
  String get authOtpCodeLabel => '6-digit code';

  @override
  String get authSendCodeButton => 'Send code';

  @override
  String get authVerifyButton => 'Verify & sign in';

  @override
  String get authSignOutButton => 'Sign out (keep local data)';

  @override
  String get authDeleteAccountButton => 'Delete account & cloud data';

  @override
  String get authDeleteConfirmTitle => 'Delete account permanently?';

  @override
  String get authDeleteConfirmBody =>
      'This permanently removes your cloud account, synced habits, and local data. Export a JSON backup first if you want a copy.';

  @override
  String get settingsWorkspaceModules => 'Workspace / Modules';

  @override
  String get settingsMinimalModeTitle => 'Minimal mode';

  @override
  String get settingsMinimalModeSubtitle =>
      'Keep Today focused on habits, focus, and streaks. Turn off to unlock optional modules.';

  @override
  String get moduleGoalsLabel => 'Goals card on Today';

  @override
  String get moduleTop3Label => 'Top 3 Priorities';

  @override
  String get moduleEveningCheckinLabel => 'Evening Check-in';

  @override
  String get moduleMoodLabel => 'Mood & Energy';

  @override
  String get moduleExamModeLabel => 'Exam Mode';

  @override
  String get minimalUnlockTitle => 'Ready for more modules?';

  @override
  String get minimalUnlockSubtitle =>
      'After Day 7, you can unlock Goals, Top 3 Priorities, Evening Check-in, Mood & Energy, and Exam Mode in Settings.';

  @override
  String get keystoneHabitTip =>
      'Starting with 3 habits triples your chance of reaching Day 21';

  @override
  String get keystoneHabitProceedNote =>
      'You can still proceed with all selected habits if you prefer.';

  @override
  String get keystoneHabitProceedButton => 'Proceed anyway';

  @override
  String get rescueBannerTitle => 'Yesterday slipped. Don\'t make it two.';

  @override
  String get rescueDoFullHabit => 'Do full habit';

  @override
  String get rescueHardDayWin => 'Hard Day win';

  @override
  String get focusStartTwoMin => 'Start 2 min';

  @override
  String get focusStartTwoMinSub =>
      'Beat starting friction with a quick 2-minute focus session.';

  @override
  String get focusKeepGoingTenMin => 'Keep going (+10 min)';

  @override
  String get focusMarkDone => 'Mark done';

  @override
  String get timeOfDayLabel => 'Time of day';

  @override
  String get bucketMorning => 'Morning';

  @override
  String get bucketAfternoon => 'Afternoon';

  @override
  String get bucketEvening => 'Evening';

  @override
  String get bucketAnytime => 'Anytime';

  @override
  String momentum21Label(int percent) {
    return '21-day momentum: $percent%';
  }

  @override
  String get lockIn21Title => '21-Day Lock-In';

  @override
  String lockIn21Progress(int done, int total) {
    return '$done/$total days';
  }

  @override
  String get weeklyResetReadyTitle => 'Weekly Reset Ready';

  @override
  String get weeklyResetReadySub =>
      'Review your week in 30 seconds and pick one small system fix.';

  @override
  String get weeklyResetProofTitle => 'Your Week in Proof';

  @override
  String get weeklyResetSeeFix => 'See one system fix';

  @override
  String get weeklyResetFixTitle => 'One System Fix';

  @override
  String get weeklyResetNoFixNeeded =>
      'No friction patterns spotted this week. Keep going as you are.';

  @override
  String get weeklyResetDismiss => 'Dismiss';

  @override
  String get identitySectionLabel => 'Identity statement';

  @override
  String get identityFieldLabel => 'I am becoming someone who...';

  @override
  String get identityFieldHint =>
      'e.g., shows up to code every day, even for 10 minutes';

  @override
  String get identityFallbackQuote =>
      'Every small rep is a vote for the person you are becoming.';

  @override
  String skipWallTitle(String habitName) {
    return 'Pause before skipping $habitName';
  }

  @override
  String get skipWallSubtitle =>
      'Pick the smallest honest option that fits today — no guilt either way.';

  @override
  String get skipWallDoTwoMin => 'Do 2 min instead';

  @override
  String get skipWallUseHardDay => 'Use Hard Day target';

  @override
  String get skipWallHardDayCapNote =>
      'Monthly Hard Day quota reached (4/4 used).';

  @override
  String get skipWallSkipForToday => 'Skip for today';

  @override
  String get updateCheckToggleTitle => 'Check for app updates';

  @override
  String get updatePrivacyNote =>
      'Only fetches consistentlyapp.vercel.app/version.json with zero user data or analytics. Your local habits stay untouched.';

  @override
  String updateAvailableTitle(String version) {
    return 'Update available: v$version';
  }

  @override
  String get updateAvailableCardSub =>
      'Tap to see what\'s new and update safely.';

  @override
  String get updateWhatsNewLabel => 'What\'s New';

  @override
  String get updateNowButton => 'Update Now';

  @override
  String get updateCancelButton => 'Cancel download';

  @override
  String get updateSkipVersionButton => 'Skip this version';

  @override
  String get updateCheckNowButton => 'Check for updates';

  @override
  String get updateUpToDateMessage => 'You are up to date.';
}
