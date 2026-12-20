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
  String get bounceBackTitle => 'Bounce back — never miss twice';

  @override
  String get bounceBackSubtitle =>
      'You missed your last scheduled day. One check-in today keeps the momentum.';

  @override
  String get statsHeatmapTitle => '90-day heatmap';

  @override
  String get calendarHint => 'Tap any day to view or edit habit statuses.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'Hindi (हिन्दी)';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsArchivedHabits => 'Archived habits';

  @override
  String get settingsDataBackup => 'Data & backup';

  @override
  String get settingsAboutTitle => 'About Consistently';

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
}
