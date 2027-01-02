import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistently'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @todayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with one habit'**
  String get todayEmptyTitle;

  /// No description provided for @todayEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any starter habit below to add it to Today.'**
  String get todayEmptySubtitle;

  /// No description provided for @todayNoScheduled.
  ///
  /// In en, this message translates to:
  /// **'No habits scheduled for today.'**
  String get todayNoScheduled;

  /// No description provided for @todayAddHabit.
  ///
  /// In en, this message translates to:
  /// **'Add habit'**
  String get todayAddHabit;

  /// No description provided for @bounceBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Bounce back — never miss twice'**
  String get bounceBackTitle;

  /// No description provided for @bounceBackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You missed your last scheduled day. One check-in today keeps the momentum.'**
  String get bounceBackSubtitle;

  /// No description provided for @actionSkipToday.
  ///
  /// In en, this message translates to:
  /// **'Skip today'**
  String get actionSkipToday;

  /// No description provided for @actionFreezeToday.
  ///
  /// In en, this message translates to:
  /// **'Freeze today'**
  String get actionFreezeToday;

  /// No description provided for @actionAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get actionAddNote;

  /// No description provided for @actionEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get actionEditNote;

  /// No description provided for @actionViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details / Edit'**
  String get actionViewDetails;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get actionArchive;

  /// No description provided for @actionUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get actionUnarchive;

  /// No description provided for @freezeLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Monthly freeze limit reached (2/2 used this month).'**
  String get freezeLimitReached;

  /// No description provided for @freezeHelper.
  ///
  /// In en, this message translates to:
  /// **'Protects your streak without adding to it.'**
  String get freezeHelper;

  /// No description provided for @statsHeatmapTitle.
  ///
  /// In en, this message translates to:
  /// **'90-day heatmap'**
  String get statsHeatmapTitle;

  /// No description provided for @statsOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get statsOverall;

  /// No description provided for @calendarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any day to view or edit habit statuses.'**
  String get calendarHint;

  /// No description provided for @calendarDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get calendarDone;

  /// No description provided for @calendarSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get calendarSkip;

  /// No description provided for @calendarFreeze.
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get calendarFreeze;

  /// No description provided for @calendarClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get calendarClear;

  /// No description provided for @calendarNoHabits.
  ///
  /// In en, this message translates to:
  /// **'No active habits yet.'**
  String get calendarNoHabits;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get settingsAccentColor;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Beta)'**
  String get languageHindi;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsWeekStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get settingsWeekStartsOn;

  /// No description provided for @weekdayMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMonday;

  /// No description provided for @weekdaySunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySunday;

  /// No description provided for @settingsMonthlyFreeze.
  ///
  /// In en, this message translates to:
  /// **'Monthly freeze allowance'**
  String get settingsMonthlyFreeze;

  /// No description provided for @settingsMonthlyFreezeSub.
  ///
  /// In en, this message translates to:
  /// **'Applies per habit each calendar month'**
  String get settingsMonthlyFreezeSub;

  /// No description provided for @settingsDefaultReminder.
  ///
  /// In en, this message translates to:
  /// **'Default reminder time'**
  String get settingsDefaultReminder;

  /// No description provided for @settingsQuickAddHotkey.
  ///
  /// In en, this message translates to:
  /// **'Quick-add hotkey'**
  String get settingsQuickAddHotkey;

  /// No description provided for @remindersUnsupportedPlatform.
  ///
  /// In en, this message translates to:
  /// **'Scheduled reminders are not supported on this platform.'**
  String get remindersUnsupportedPlatform;

  /// No description provided for @settingsArchivedHabits.
  ///
  /// In en, this message translates to:
  /// **'Archived habits'**
  String get settingsArchivedHabits;

  /// No description provided for @settingsArchivedSub.
  ///
  /// In en, this message translates to:
  /// **'View, unarchive, or inspect history'**
  String get settingsArchivedSub;

  /// No description provided for @archivedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No archived habits.'**
  String get archivedEmpty;

  /// No description provided for @settingsDataBackup.
  ///
  /// In en, this message translates to:
  /// **'Data & backup'**
  String get settingsDataBackup;

  /// No description provided for @settingsExportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON backup'**
  String get settingsExportJson;

  /// No description provided for @settingsExportJsonSub.
  ///
  /// In en, this message translates to:
  /// **'Full versioned backup (schema v9, includes mood logs)'**
  String get settingsExportJsonSub;

  /// No description provided for @settingsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get settingsExportCsv;

  /// No description provided for @settingsExportCsvSub.
  ///
  /// In en, this message translates to:
  /// **'Logs flattened with habit names'**
  String get settingsExportCsvSub;

  /// No description provided for @settingsImportJson.
  ///
  /// In en, this message translates to:
  /// **'Import JSON backup'**
  String get settingsImportJson;

  /// No description provided for @settingsImportJsonSub.
  ///
  /// In en, this message translates to:
  /// **'Validated merge or replace'**
  String get settingsImportJsonSub;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get settingsDeleteAll;

  /// No description provided for @settingsDeleteAllSub.
  ///
  /// In en, this message translates to:
  /// **'Double-confirmed permanent wipe'**
  String get settingsDeleteAllSub;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Consistently'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutSub.
  ///
  /// In en, this message translates to:
  /// **'Offline-first habit tracker · v0.1.0'**
  String get settingsAboutSub;

  /// No description provided for @habitDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit details'**
  String get habitDetailsTitle;

  /// No description provided for @habitNotFound.
  ///
  /// In en, this message translates to:
  /// **'Habit not found.'**
  String get habitNotFound;

  /// No description provided for @habitRecentHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent history'**
  String get habitRecentHistory;

  /// No description provided for @habitNoLogsYet.
  ///
  /// In en, this message translates to:
  /// **'No logs recorded yet.'**
  String get habitNoLogsYet;

  /// No description provided for @habitDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete habit?'**
  String get habitDeleteDialogTitle;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingDone.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingDone;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix your routine, one day at a time'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Fast, honest, offline-first habit tracking built for students and developers. No account needed.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick up to 3 starter habits'**
  String get onboardingHabitsTitle;

  /// No description provided for @onboardingHabitsBody.
  ///
  /// In en, this message translates to:
  /// **'You can always edit, reorder, or add more later.'**
  String get onboardingHabitsBody;

  /// No description provided for @onboardingRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay gently reminded'**
  String get onboardingRemindersTitle;

  /// No description provided for @onboardingRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Enable local reminders so you never forget your scheduled habits. Completely optional.'**
  String get onboardingRemindersBody;

  /// No description provided for @onboardingEnableReminders.
  ///
  /// In en, this message translates to:
  /// **'Enable reminders'**
  String get onboardingEnableReminders;

  /// No description provided for @onboardingRemindersEnabled.
  ///
  /// In en, this message translates to:
  /// **'Reminders enabled'**
  String get onboardingRemindersEnabled;

  /// No description provided for @onboardingRemindersDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied — you can enable it later in system settings.'**
  String get onboardingRemindersDenied;

  /// No description provided for @focusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus session'**
  String get focusTitle;

  /// No description provided for @focusFreeFocus.
  ///
  /// In en, this message translates to:
  /// **'Free focus'**
  String get focusFreeFocus;

  /// No description provided for @focusCustomMinutes.
  ///
  /// In en, this message translates to:
  /// **'Custom (5–180 min)'**
  String get focusCustomMinutes;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start focus'**
  String get focusStart;

  /// No description provided for @focusStopEarly.
  ///
  /// In en, this message translates to:
  /// **'Stop early'**
  String get focusStopEarly;

  /// No description provided for @focusDistracted.
  ///
  /// In en, this message translates to:
  /// **'I got distracted'**
  String get focusDistracted;

  /// No description provided for @focusDistractionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Distractions'**
  String get focusDistractionsLabel;

  /// No description provided for @focusCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get focusCompletedTitle;

  /// No description provided for @focusStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'Session stopped early'**
  String get focusStoppedTitle;

  /// No description provided for @focusStartBreak.
  ///
  /// In en, this message translates to:
  /// **'Start break'**
  String get focusStartBreak;

  /// No description provided for @focusSkipBreak.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get focusSkipBreak;

  /// No description provided for @focusNoPauseHint.
  ///
  /// In en, this message translates to:
  /// **'No pause — stop early if you need to step away.'**
  String get focusNoPauseHint;

  /// No description provided for @focusCreditedUnderMin.
  ///
  /// In en, this message translates to:
  /// **'Under 1 minute — saved, no habit minutes credited.'**
  String get focusCreditedUnderMin;

  /// No description provided for @focusStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus sessions'**
  String get focusStatsTitle;

  /// No description provided for @focusTodayMinutes.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get focusTodayMinutes;

  /// No description provided for @focusLast7Minutes.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get focusLast7Minutes;

  /// No description provided for @focusSessionCount.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get focusSessionCount;

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsTitle;

  /// No description provided for @goalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals yet. Add one with a deadline to track your linked habits.'**
  String get goalsEmpty;

  /// No description provided for @goalsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get goalsAdd;

  /// No description provided for @goalsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalsEdit;

  /// No description provided for @goalsFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal title'**
  String get goalsFieldTitle;

  /// No description provided for @goalsFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get goalsFieldNotes;

  /// No description provided for @goalsFieldTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get goalsFieldTargetDate;

  /// No description provided for @goalsFieldLinkedHabits.
  ///
  /// In en, this message translates to:
  /// **'Linked habits'**
  String get goalsFieldLinkedHabits;

  /// No description provided for @goalsDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} days left'**
  String goalsDaysLeft(int count);

  /// No description provided for @goalsDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get goalsDueToday;

  /// No description provided for @goalsOverdueBy.
  ///
  /// In en, this message translates to:
  /// **'Overdue by {count} days'**
  String goalsOverdueBy(int count);

  /// No description provided for @goalsConsistencyLabel.
  ///
  /// In en, this message translates to:
  /// **'30-day consistency'**
  String get goalsConsistencyLabel;

  /// No description provided for @goalsNoActiveLinks.
  ///
  /// In en, this message translates to:
  /// **'No active linked habits'**
  String get goalsNoActiveLinks;

  /// No description provided for @goalsMarkCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get goalsMarkCompleted;

  /// No description provided for @goalsMarkIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Reopen goal'**
  String get goalsMarkIncomplete;

  /// No description provided for @goalsCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get goalsCompletedBadge;

  /// No description provided for @goalsArchivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get goalsArchivedBadge;

  /// No description provided for @goalsArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get goalsArchive;

  /// No description provided for @goalsUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get goalsUnarchive;

  /// No description provided for @goalsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete goal?'**
  String get goalsDeleteTitle;

  /// No description provided for @goalsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the goal and its habit links. Your habits and logs stay intact.'**
  String get goalsDeleteBody;

  /// No description provided for @goalsShowArchived.
  ///
  /// In en, this message translates to:
  /// **'Show archived'**
  String get goalsShowArchived;

  /// No description provided for @goalsNextDeadline.
  ///
  /// In en, this message translates to:
  /// **'Next goal'**
  String get goalsNextDeadline;

  /// No description provided for @hardDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Hard day'**
  String get hardDayTitle;

  /// No description provided for @hardDayToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Hard day mode'**
  String get hardDayToggleLabel;

  /// No description provided for @hardDayUsage.
  ///
  /// In en, this message translates to:
  /// **'{used}/{max} hard days used this month'**
  String hardDayUsage(int used, int max);

  /// No description provided for @hardDayLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Monthly hard day limit reached ({used}/{max} used this month).'**
  String hardDayLimitReached(int used, int max);

  /// No description provided for @hardDayActiveBanner.
  ///
  /// In en, this message translates to:
  /// **'Hard day active — reduced targets shown for today.'**
  String get hardDayActiveBanner;

  /// No description provided for @hardDayReducedTarget.
  ///
  /// In en, this message translates to:
  /// **'Hard day target: {target}'**
  String hardDayReducedTarget(int target);

  /// No description provided for @hardDayDoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Done (hard day)'**
  String get hardDayDoneLabel;

  /// No description provided for @hardDayCompletionsStat.
  ///
  /// In en, this message translates to:
  /// **'Hard-day completions'**
  String get hardDayCompletionsStat;

  /// No description provided for @hardDayIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'What is Hard Day mode?'**
  String get hardDayIntroTitle;

  /// No description provided for @hardDayIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Some days are rough. Turning on Hard Day lowers count and timed targets for today (your custom tiny target, or 1/3 rounded up, minimum 1). Your streak stays honest and these completions are clearly labeled as hard-day completions. Max 4 per month.'**
  String get hardDayIntroBody;

  /// No description provided for @hardDayIntroGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get hardDayIntroGotIt;

  /// No description provided for @habitTinyTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Tiny target (Hard day, optional)'**
  String get habitTinyTargetLabel;

  /// No description provided for @habitTinyTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use 1/3 of target (min 1)'**
  String get habitTinyTargetHint;

  /// No description provided for @milestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestonesTitle;

  /// No description provided for @milestoneDayLabel.
  ///
  /// In en, this message translates to:
  /// **'{days}-day streak'**
  String milestoneDayLabel(int days);

  /// No description provided for @milestoneReachedOn.
  ///
  /// In en, this message translates to:
  /// **'Reached on {date}'**
  String milestoneReachedOn(String date);

  /// No description provided for @milestoneUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get milestoneUpcoming;

  /// No description provided for @milestoneRewardLabel.
  ///
  /// In en, this message translates to:
  /// **'Self-set reward (optional)'**
  String get milestoneRewardLabel;

  /// No description provided for @milestoneEditReward.
  ///
  /// In en, this message translates to:
  /// **'Edit reward'**
  String get milestoneEditReward;

  /// No description provided for @milestoneSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get milestoneSave;

  /// No description provided for @milestoneCelebrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestone reached'**
  String get milestoneCelebrationTitle;

  /// No description provided for @milestoneCelebrationButton.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get milestoneCelebrationButton;

  /// No description provided for @top3Title.
  ///
  /// In en, this message translates to:
  /// **'Daily Top 3'**
  String get top3Title;

  /// No description provided for @top3AddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a priority for today...'**
  String get top3AddHint;

  /// No description provided for @top3AddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get top3AddButton;

  /// No description provided for @top3Empty.
  ///
  /// In en, this message translates to:
  /// **'Pick up to 3 priorities for today (separate from streaks).'**
  String get top3Empty;

  /// No description provided for @top3LimitReached.
  ///
  /// In en, this message translates to:
  /// **'3/3 priorities added for today.'**
  String get top3LimitReached;

  /// No description provided for @checkinTitle.
  ///
  /// In en, this message translates to:
  /// **'Evening check-in'**
  String get checkinTitle;

  /// No description provided for @checkinPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for a 30-second evening check-in?'**
  String get checkinPromptTitle;

  /// No description provided for @checkinPromptAction.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkinPromptAction;

  /// No description provided for @checkinBlockerLabel.
  ///
  /// In en, this message translates to:
  /// **'Main blocker (optional)'**
  String get checkinBlockerLabel;

  /// No description provided for @checkinNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'One-line note (optional)'**
  String get checkinNoteLabel;

  /// No description provided for @checkinSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save check-in'**
  String get checkinSaveButton;

  /// No description provided for @checkinSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Evening check-in saved.'**
  String get checkinSavedToast;

  /// No description provided for @blockerTired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get blockerTired;

  /// No description provided for @blockerPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone / social media'**
  String get blockerPhone;

  /// No description provided for @blockerMotivation.
  ///
  /// In en, this message translates to:
  /// **'Low motivation'**
  String get blockerMotivation;

  /// No description provided for @blockerWork.
  ///
  /// In en, this message translates to:
  /// **'Too much work'**
  String get blockerWork;

  /// No description provided for @blockerUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Unexpected event'**
  String get blockerUnexpected;

  /// No description provided for @blockerOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get blockerOther;

  /// No description provided for @checkinInsightTitle.
  ///
  /// In en, this message translates to:
  /// **'Priorities & check-ins'**
  String get checkinInsightTitle;

  /// No description provided for @checkinPrioritiesRate7.
  ///
  /// In en, this message translates to:
  /// **'Top 3 (7 days)'**
  String get checkinPrioritiesRate7;

  /// No description provided for @checkinTopBlockerFormat.
  ///
  /// In en, this message translates to:
  /// **'{blocker} on {count} of {total} check-ins'**
  String checkinTopBlockerFormat(String blocker, int count, int total);

  /// No description provided for @examModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Exam mode'**
  String get examModeTitle;

  /// No description provided for @examModeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Exam name'**
  String get examModeNameLabel;

  /// No description provided for @examModeDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get examModeDefaultName;

  /// No description provided for @examModeDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exam date'**
  String get examModeDateLabel;

  /// No description provided for @examModeKeepActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep active during exams'**
  String get examModeKeepActiveLabel;

  /// No description provided for @examModeActivateButton.
  ///
  /// In en, this message translates to:
  /// **'Start exam mode'**
  String get examModeActivateButton;

  /// No description provided for @examModeEndEarlyButton.
  ///
  /// In en, this message translates to:
  /// **'End early'**
  String get examModeEndEarlyButton;

  /// No description provided for @examModeCountdown.
  ///
  /// In en, this message translates to:
  /// **'{days} days to {name}'**
  String examModeCountdown(int days, String name);

  /// No description provided for @examModeTodayBanner.
  ///
  /// In en, this message translates to:
  /// **'{name} is today'**
  String examModeTodayBanner(String name);

  /// No description provided for @examModePausedSection.
  ///
  /// In en, this message translates to:
  /// **'Paused for exams ({count})'**
  String examModePausedSection(int count);

  /// No description provided for @examModePausedBadge.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get examModePausedBadge;

  /// No description provided for @habitCueLabel.
  ///
  /// In en, this message translates to:
  /// **'When & where (cue, optional)'**
  String get habitCueLabel;

  /// No description provided for @habitCueHint.
  ///
  /// In en, this message translates to:
  /// **'After dinner, at my desk'**
  String get habitCueHint;

  /// No description provided for @skipWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you skip'**
  String get skipWhyTitle;

  /// No description provided for @skipWhyDoIt.
  ///
  /// In en, this message translates to:
  /// **'I\'ll do it'**
  String get skipWhyDoIt;

  /// No description provided for @skipWhySkipAnyway.
  ///
  /// In en, this message translates to:
  /// **'Skip anyway'**
  String get skipWhySkipAnyway;

  /// No description provided for @moodChipLabel.
  ///
  /// In en, this message translates to:
  /// **'How are you today?'**
  String get moodChipLabel;

  /// No description provided for @moodLoggedLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood {mood}/5 · Energy {energy}/5'**
  String moodLoggedLabel(int mood, int energy);

  /// No description provided for @moodSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood & energy'**
  String get moodSheetTitle;

  /// No description provided for @moodLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get moodLabel;

  /// No description provided for @energyLabel.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get energyLabel;

  /// No description provided for @moodSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get moodSaveButton;

  /// No description provided for @moodScale1.
  ///
  /// In en, this message translates to:
  /// **'Very low'**
  String get moodScale1;

  /// No description provided for @moodScale2.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get moodScale2;

  /// No description provided for @moodScale3.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get moodScale3;

  /// No description provided for @moodScale4.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get moodScale4;

  /// No description provided for @moodScale5.
  ///
  /// In en, this message translates to:
  /// **'Great'**
  String get moodScale5;

  /// No description provided for @moodInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood & energy'**
  String get moodInsightsTitle;

  /// No description provided for @moodInsightsNeedMore.
  ///
  /// In en, this message translates to:
  /// **'Log {count}/14 days to view mood & energy summaries.'**
  String moodInsightsNeedMore(int count);

  /// No description provided for @moodEnergyByWeekday.
  ///
  /// In en, this message translates to:
  /// **'Average energy by weekday'**
  String get moodEnergyByWeekday;

  /// No description provided for @moodHighCompletionBucket.
  ///
  /// In en, this message translates to:
  /// **'>=80% habit days ({days}d): {avg}'**
  String moodHighCompletionBucket(int days, String avg);

  /// No description provided for @moodLowCompletionBucket.
  ///
  /// In en, this message translates to:
  /// **'<80% habit days ({days}d): {avg}'**
  String moodLowCompletionBucket(int days, String avg);

  /// No description provided for @moodPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Mood and energy logs stay strictly on-device, are included in JSON exports, and are removed by Delete all data.'**
  String get moodPrivacyNote;

  /// No description provided for @authSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & sync'**
  String get authSectionTitle;

  /// No description provided for @authGuestNote.
  ///
  /// In en, this message translates to:
  /// **'You are using guest mode. Sign in only if you want optional cloud sync.'**
  String get authGuestNote;

  /// No description provided for @authEmailOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get authEmailOtpButton;

  /// No description provided for @authGoogleButton.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get authGoogleButton;

  /// No description provided for @authAppleButton.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get authAppleButton;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get authEmailLabel;

  /// No description provided for @authOtpCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get authOtpCodeLabel;

  /// No description provided for @authSendCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get authSendCodeButton;

  /// No description provided for @authVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify & sign in'**
  String get authVerifyButton;

  /// No description provided for @authSignOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out (keep local data)'**
  String get authSignOutButton;

  /// No description provided for @authDeleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete account & cloud data'**
  String get authDeleteAccountButton;

  /// No description provided for @authDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account permanently?'**
  String get authDeleteConfirmTitle;

  /// No description provided for @authDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your cloud account, synced habits, and local data. Export a JSON backup first if you want a copy.'**
  String get authDeleteConfirmBody;

  /// No description provided for @settingsWorkspaceModules.
  ///
  /// In en, this message translates to:
  /// **'Workspace / Modules'**
  String get settingsWorkspaceModules;

  /// No description provided for @settingsMinimalModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Minimal mode'**
  String get settingsMinimalModeTitle;

  /// No description provided for @settingsMinimalModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Today focused on habits, focus, and streaks. Turn off to unlock optional modules.'**
  String get settingsMinimalModeSubtitle;

  /// No description provided for @moduleGoalsLabel.
  ///
  /// In en, this message translates to:
  /// **'Goals card on Today'**
  String get moduleGoalsLabel;

  /// No description provided for @moduleTop3Label.
  ///
  /// In en, this message translates to:
  /// **'Top 3 Priorities'**
  String get moduleTop3Label;

  /// No description provided for @moduleEveningCheckinLabel.
  ///
  /// In en, this message translates to:
  /// **'Evening Check-in'**
  String get moduleEveningCheckinLabel;

  /// No description provided for @moduleMoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood & Energy'**
  String get moduleMoodLabel;

  /// No description provided for @moduleExamModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Exam Mode'**
  String get moduleExamModeLabel;

  /// No description provided for @minimalUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for more modules?'**
  String get minimalUnlockTitle;

  /// No description provided for @minimalUnlockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'After Day 7, you can unlock Goals, Top 3 Priorities, Evening Check-in, Mood & Energy, and Exam Mode in Settings.'**
  String get minimalUnlockSubtitle;

  /// No description provided for @keystoneHabitTip.
  ///
  /// In en, this message translates to:
  /// **'Starting with 3 habits triples your chance of reaching Day 21'**
  String get keystoneHabitTip;

  /// No description provided for @keystoneHabitProceedNote.
  ///
  /// In en, this message translates to:
  /// **'You can still proceed with all selected habits if you prefer.'**
  String get keystoneHabitProceedNote;

  /// No description provided for @keystoneHabitProceedButton.
  ///
  /// In en, this message translates to:
  /// **'Proceed anyway'**
  String get keystoneHabitProceedButton;

  /// No description provided for @rescueBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Yesterday slipped. Don\'t make it two.'**
  String get rescueBannerTitle;

  /// No description provided for @rescueDoFullHabit.
  ///
  /// In en, this message translates to:
  /// **'Do full habit'**
  String get rescueDoFullHabit;

  /// No description provided for @rescueHardDayWin.
  ///
  /// In en, this message translates to:
  /// **'Hard Day win'**
  String get rescueHardDayWin;

  /// No description provided for @focusStartTwoMin.
  ///
  /// In en, this message translates to:
  /// **'Start 2 min'**
  String get focusStartTwoMin;

  /// No description provided for @focusStartTwoMinSub.
  ///
  /// In en, this message translates to:
  /// **'Beat starting friction with a quick 2-minute focus session.'**
  String get focusStartTwoMinSub;

  /// No description provided for @focusKeepGoingTenMin.
  ///
  /// In en, this message translates to:
  /// **'Keep going (+10 min)'**
  String get focusKeepGoingTenMin;

  /// No description provided for @focusMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get focusMarkDone;

  /// No description provided for @timeOfDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get timeOfDayLabel;

  /// No description provided for @bucketMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get bucketMorning;

  /// No description provided for @bucketAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get bucketAfternoon;

  /// No description provided for @bucketEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get bucketEvening;

  /// No description provided for @bucketAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get bucketAnytime;

  /// No description provided for @momentum21Label.
  ///
  /// In en, this message translates to:
  /// **'21-day momentum: {percent}%'**
  String momentum21Label(int percent);

  /// No description provided for @lockIn21Title.
  ///
  /// In en, this message translates to:
  /// **'21-Day Lock-In'**
  String get lockIn21Title;

  /// No description provided for @lockIn21Progress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} days'**
  String lockIn21Progress(int done, int total);

  /// No description provided for @weeklyResetReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Reset Ready'**
  String get weeklyResetReadyTitle;

  /// No description provided for @weeklyResetReadySub.
  ///
  /// In en, this message translates to:
  /// **'Review your week in 30 seconds and pick one small system fix.'**
  String get weeklyResetReadySub;

  /// No description provided for @weeklyResetProofTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Week in Proof'**
  String get weeklyResetProofTitle;

  /// No description provided for @weeklyResetSeeFix.
  ///
  /// In en, this message translates to:
  /// **'See one system fix'**
  String get weeklyResetSeeFix;

  /// No description provided for @weeklyResetFixTitle.
  ///
  /// In en, this message translates to:
  /// **'One System Fix'**
  String get weeklyResetFixTitle;

  /// No description provided for @weeklyResetNoFixNeeded.
  ///
  /// In en, this message translates to:
  /// **'No friction patterns spotted this week. Keep going as you are.'**
  String get weeklyResetNoFixNeeded;

  /// No description provided for @weeklyResetDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get weeklyResetDismiss;

  /// No description provided for @identitySectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Identity statement'**
  String get identitySectionLabel;

  /// No description provided for @identityFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'I am becoming someone who...'**
  String get identityFieldLabel;

  /// No description provided for @identityFieldHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., shows up to code every day, even for 10 minutes'**
  String get identityFieldHint;

  /// No description provided for @identityFallbackQuote.
  ///
  /// In en, this message translates to:
  /// **'Every small rep is a vote for the person you are becoming.'**
  String get identityFallbackQuote;

  /// No description provided for @skipWallTitle.
  ///
  /// In en, this message translates to:
  /// **'Pause before skipping {habitName}'**
  String skipWallTitle(String habitName);

  /// No description provided for @skipWallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the smallest honest option that fits today — no guilt either way.'**
  String get skipWallSubtitle;

  /// No description provided for @skipWallDoTwoMin.
  ///
  /// In en, this message translates to:
  /// **'Do 2 min instead'**
  String get skipWallDoTwoMin;

  /// No description provided for @skipWallUseHardDay.
  ///
  /// In en, this message translates to:
  /// **'Use Hard Day target'**
  String get skipWallUseHardDay;

  /// No description provided for @skipWallHardDayCapNote.
  ///
  /// In en, this message translates to:
  /// **'Monthly Hard Day quota reached (4/4 used).'**
  String get skipWallHardDayCapNote;

  /// No description provided for @skipWallSkipForToday.
  ///
  /// In en, this message translates to:
  /// **'Skip for today'**
  String get skipWallSkipForToday;

  /// No description provided for @updateCheckToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for app updates'**
  String get updateCheckToggleTitle;

  /// No description provided for @updatePrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only fetches consistentlyapp.vercel.app/version.json with zero user data or analytics. Your local habits stay untouched.'**
  String get updatePrivacyNote;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available: v{version}'**
  String updateAvailableTitle(String version);

  /// No description provided for @updateAvailableCardSub.
  ///
  /// In en, this message translates to:
  /// **'Tap to see what\'s new and update safely.'**
  String get updateAvailableCardSub;

  /// No description provided for @updateWhatsNewLabel.
  ///
  /// In en, this message translates to:
  /// **'What\'s New'**
  String get updateWhatsNewLabel;

  /// No description provided for @updateNowButton.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNowButton;

  /// No description provided for @updateCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get updateCancelButton;

  /// No description provided for @updateSkipVersionButton.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkipVersionButton;

  /// No description provided for @updateCheckNowButton.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheckNowButton;

  /// No description provided for @updateUpToDateMessage.
  ///
  /// In en, this message translates to:
  /// **'You are up to date.'**
  String get updateUpToDateMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
