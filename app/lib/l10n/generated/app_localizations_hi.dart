// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'कंसिस्टेंटली';

  @override
  String get navToday => 'आज';

  @override
  String get navStats => 'आँकड़े';

  @override
  String get navCalendar => 'कैलेंडर';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get todayEmptyTitle => 'एक आदत से शुरू करें';

  @override
  String get todayEmptySubtitle =>
      'आज में जोड़ने के लिए नीचे किसी भी शुरुआती आदत पर टैप करें।';

  @override
  String get todayNoScheduled => 'आज के लिए कोई आदत निर्धारित नहीं है।';

  @override
  String get todayAddHabit => 'आदत जोड़ें';

  @override
  String get bounceBackTitle => 'वापस लौटें — लगातार दो दिन न चूकें';

  @override
  String get bounceBackSubtitle =>
      'आपने पिछला निर्धारित दिन छोड़ दिया था। आज एक चेक-इन गति बनाए रखेगा।';

  @override
  String get actionSkipToday => 'आज छोड़ें';

  @override
  String get actionFreezeToday => 'आज फ़्रीज़ करें';

  @override
  String get actionAddNote => 'नोट जोड़ें';

  @override
  String get actionEditNote => 'नोट संपादित करें';

  @override
  String get actionViewDetails => 'विवरण देखें / संपादित करें';

  @override
  String get actionCancel => 'रद्द करें';

  @override
  String get actionSave => 'सहेजें';

  @override
  String get actionDelete => 'हटाएँ';

  @override
  String get actionArchive => 'संग्रहीत करें';

  @override
  String get actionUnarchive => 'संग्रह से निकालें';

  @override
  String get freezeLimitReached =>
      'मासिक फ़्रीज़ सीमा पूरी हो गई (इस महीने 2/2 उपयोग)।';

  @override
  String get freezeHelper => 'आपकी स्ट्रीक को बिना जोड़े सुरक्षित रखता है।';

  @override
  String get statsHeatmapTitle => '90-दिन हीटमैप';

  @override
  String get statsOverall => 'कुल मिलाकर';

  @override
  String get calendarHint =>
      'आदतों की स्थिति देखने या बदलने के लिए किसी भी दिन पर टैप करें।';

  @override
  String get calendarDone => 'पूर्ण';

  @override
  String get calendarSkip => 'छोड़ें';

  @override
  String get calendarFreeze => 'फ़्रीज़';

  @override
  String get calendarClear => 'साफ़ करें';

  @override
  String get calendarNoHabits => 'अभी कोई सक्रिय आदत नहीं है।';

  @override
  String get settingsAppearance => 'दिखावट';

  @override
  String get settingsAccentColor => 'एक्सेन्ट रंग';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get languageEnglish => 'अंग्रेज़ी (English)';

  @override
  String get languageHindi => 'हिन्दी (Beta)';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get settingsWeekStartsOn => 'सप्ताह शुरू होता है';

  @override
  String get weekdayMonday => 'सोमवार';

  @override
  String get weekdaySunday => 'रविवार';

  @override
  String get settingsMonthlyFreeze => 'मासिक फ़्रीज़ सीमा';

  @override
  String get settingsMonthlyFreezeSub => 'प्रत्येक कैलेंडर माह प्रति आदत लागू';

  @override
  String get settingsDefaultReminder => 'डिफ़ॉल्ट रिमाइंडर समय';

  @override
  String get settingsQuickAddHotkey => 'त्वरित-जोड़ें शॉर्टकट';

  @override
  String get remindersUnsupportedPlatform =>
      'इस प्लेटफ़ॉर्म पर शेड्यूल किए गए रिमाइंडर समर्थित नहीं हैं।';

  @override
  String get settingsArchivedHabits => 'संग्रहीत आदतें';

  @override
  String get settingsArchivedSub => 'देखें, बाहर निकालें या इतिहास जाँचें';

  @override
  String get archivedEmpty => 'कोई संग्रहीत आदत नहीं है।';

  @override
  String get settingsDataBackup => 'डेटा और बैकअप';

  @override
  String get settingsExportJson => 'JSON बैकअप निर्यात करें';

  @override
  String get settingsExportJsonSub =>
      'पूर्ण संस्करणयुक्त बैकअप (स्कीमा v9, मूड लॉग सहित)';

  @override
  String get settingsExportCsv => 'CSV निर्यात करें';

  @override
  String get settingsExportCsvSub => 'आदतों के नाम सहित लॉग्स';

  @override
  String get settingsImportJson => 'JSON बैकअप आयात करें';

  @override
  String get settingsImportJsonSub => 'सत्यापित मर्ज या रिप्लेस';

  @override
  String get settingsDeleteAll => 'सारा डेटा हटाएँ';

  @override
  String get settingsDeleteAllSub => 'दोहरी पुष्टि के साथ स्थायी विलोपन';

  @override
  String get settingsAboutTitle => 'कंसिस्टेंटली के बारे में';

  @override
  String get settingsAboutSub => 'ऑफ़लाइन-प्रथम आदत ट्रैकर · v0.1.0';

  @override
  String get habitDetailsTitle => 'आदत विवरण';

  @override
  String get habitNotFound => 'आदत नहीं मिली।';

  @override
  String get habitRecentHistory => 'हाल का इतिहास';

  @override
  String get habitNoLogsYet => 'अभी कोई लॉग दर्ज नहीं है।';

  @override
  String get habitDeleteDialogTitle => 'आदत हटाएँ?';

  @override
  String get onboardingSkip => 'छोड़ें';

  @override
  String get onboardingNext => 'आगे';

  @override
  String get onboardingDone => 'शुरू करें';

  @override
  String get onboardingWelcomeTitle =>
      'अपनी दिनचर्या सुधारें, एक दिन में एक कदम';

  @override
  String get onboardingWelcomeBody =>
      'छात्रों और डेवलपर्स के लिए तेज़, ईमानदार और ऑफ़लाइन आदत ट्रैकर। किसी खाते की ज़रूरत नहीं।';

  @override
  String get onboardingHabitsTitle => 'अधिकतम 3 शुरुआती आदतें चुनें';

  @override
  String get onboardingHabitsBody =>
      'आप बाद में इन्हें कभी भी बदल, क्रम बदल या नई जोड़ सकते हैं।';

  @override
  String get onboardingRemindersTitle => 'हल्के रिमाइंडर पाएं';

  @override
  String get onboardingRemindersBody =>
      'निर्धारित आदतों को याद रखने के लिए स्थानीय रिमाइंडर चालू करें। यह पूरी तरह वैकल्पिक है।';

  @override
  String get onboardingEnableReminders => 'रिमाइंडर चालू करें';

  @override
  String get onboardingRemindersEnabled => 'रिमाइंडर चालू हो गए';

  @override
  String get onboardingRemindersDenied =>
      'अनुमति नहीं मिली — आप बाद में सिस्टम सेटिंग्स से चालू कर सकते हैं।';

  @override
  String get focusTitle => 'फ़ोकस सत्र';

  @override
  String get focusFreeFocus => 'फ़्री फ़ोकस';

  @override
  String get focusCustomMinutes => 'कस्टम (5–180 मिनट)';

  @override
  String get focusStart => 'फ़ोकस शुरू करें';

  @override
  String get focusStopEarly => 'जल्दी रोकें';

  @override
  String get focusDistracted => 'मेरा ध्यान भटका';

  @override
  String get focusDistractionsLabel => 'ध्यान भटकाव';

  @override
  String get focusCompletedTitle => 'सत्र पूरा हुआ';

  @override
  String get focusStoppedTitle => 'सत्र जल्दी रोका गया';

  @override
  String get focusStartBreak => 'ब्रेक शुरू करें';

  @override
  String get focusSkipBreak => 'हो गया';

  @override
  String get focusNoPauseHint => 'पॉज़ नहीं है — ज़रूरत हो तो जल्दी रोकें।';

  @override
  String get focusCreditedUnderMin =>
      '1 मिनट से कम — सहेजा गया, कोई मिनट नहीं जोड़ा गया।';

  @override
  String get focusStatsTitle => 'फ़ोकस सत्र';

  @override
  String get focusTodayMinutes => 'आज';

  @override
  String get focusLast7Minutes => 'पिछले 7 दिन';

  @override
  String get focusSessionCount => 'सत्र';

  @override
  String get goalsTitle => 'लक्ष्य';

  @override
  String get goalsEmpty =>
      'अभी कोई लक्ष्य नहीं है। जुड़ी हुई आदतों को ट्रैक करने के लिए समय-सीमा के साथ एक लक्ष्य जोड़ें।';

  @override
  String get goalsAdd => 'लक्ष्य जोड़ें';

  @override
  String get goalsEdit => 'लक्ष्य संपादित करें';

  @override
  String get goalsFieldTitle => 'लक्ष्य का नाम';

  @override
  String get goalsFieldNotes => 'नोट्स (वैकल्पिक)';

  @override
  String get goalsFieldTargetDate => 'लक्ष्य तिथि';

  @override
  String get goalsFieldLinkedHabits => 'जुड़ी हुई आदतें';

  @override
  String goalsDaysLeft(int count) {
    return '$count दिन शेष';
  }

  @override
  String get goalsDueToday => 'आज अंतिम दिन';

  @override
  String goalsOverdueBy(int count) {
    return '$count दिन विलंबित';
  }

  @override
  String get goalsConsistencyLabel => '30-दिन की निरंतरता';

  @override
  String get goalsNoActiveLinks => 'कोई सक्रिय जुड़ी आदत नहीं';

  @override
  String get goalsMarkCompleted => 'पूर्ण चिह्नित करें';

  @override
  String get goalsMarkIncomplete => 'लक्ष्य पुनः खोलें';

  @override
  String get goalsCompletedBadge => 'पूर्ण';

  @override
  String get goalsArchivedBadge => 'संग्रहीत';

  @override
  String get goalsArchive => 'संग्रहित करें';

  @override
  String get goalsUnarchive => 'पुनर्स्थापित करें';

  @override
  String get goalsDeleteTitle => 'लक्ष्य हटाएँ?';

  @override
  String get goalsDeleteBody =>
      'यह लक्ष्य और इसके आदत लिंक हटा देगा। आपकी आदतें और लॉग सुरक्षित रहेंगे।';

  @override
  String get goalsShowArchived => 'संग्रहीत दिखाएँ';

  @override
  String get goalsNextDeadline => 'अगला लक्ष्य';

  @override
  String get hardDayTitle => 'कठिन दिन';

  @override
  String get hardDayToggleLabel => 'कठिन दिन मोड';

  @override
  String hardDayUsage(int used, int max) {
    return 'इस महीने $used/$max कठिन दिन उपयोग किए गए';
  }

  @override
  String hardDayLimitReached(int used, int max) {
    return 'मासिक कठिन दिन सीमा पूरी हो गई ($used/$max उपयोग किए गए)।';
  }

  @override
  String get hardDayActiveBanner =>
      'कठिन दिन सक्रिय — आज के लिए कम लक्ष्य दिखाए गए हैं।';

  @override
  String hardDayReducedTarget(int target) {
    return 'कठिन दिन लक्ष्य: $target';
  }

  @override
  String get hardDayDoneLabel => 'पूर्ण (कठिन दिन)';

  @override
  String get hardDayCompletionsStat => 'कठिन दिन पूर्णताएँ';

  @override
  String get hardDayIntroTitle => 'कठिन दिन मोड क्या है?';

  @override
  String get hardDayIntroBody =>
      'कुछ दिन मुश्किल होते हैं। कठिन दिन चालू करने से आज के लिए संख्या और समय वाले लक्ष्य कम हो जाते हैं (आपका कस्टम छोटा लक्ष्य, या 1/3 ऊपर की ओर पूर्णांकित, न्यूनतम 1)। आपकी स्ट्रीक ईमानदार रहती है और ये पूर्णताएँ स्पष्ट रूप से कठिन-दिन के रूप में चिह्नित होती हैं। प्रति माह अधिकतम 4।';

  @override
  String get hardDayIntroGotIt => 'समझ गया';

  @override
  String get habitTinyTargetLabel => 'छोटा लक्ष्य (कठिन दिन, वैकल्पिक)';

  @override
  String get habitTinyTargetHint =>
      'लक्ष्य का 1/3 (न्यूनतम 1) उपयोग करने के लिए खाली छोड़ें';

  @override
  String get milestonesTitle => 'मील के पत्थर';

  @override
  String milestoneDayLabel(int days) {
    return '$days-दिन की स्ट्रीक';
  }

  @override
  String milestoneReachedOn(String date) {
    return '$date को पूर्ण';
  }

  @override
  String get milestoneUpcoming => 'आगामी';

  @override
  String get milestoneRewardLabel => 'स्व-निर्धारित इनाम (वैकल्पिक)';

  @override
  String get milestoneEditReward => 'इनाम संपादित करें';

  @override
  String get milestoneSave => 'सहेजें';

  @override
  String get milestoneCelebrationTitle => 'मील का पत्थर हासिल';

  @override
  String get milestoneCelebrationButton => 'आगे बढ़ते रहें';

  @override
  String get top3Title => 'आज की शीर्ष 3 प्राथमिकताएँ';

  @override
  String get top3AddHint => 'आज की प्राथमिकता जोड़ें...';

  @override
  String get top3AddButton => 'जोड़ें';

  @override
  String get top3Empty =>
      'आज के लिए अधिकतम 3 प्राथमिकताएँ चुनें (स्ट्रीक से अलग)।';

  @override
  String get top3LimitReached => 'आज की 3/3 प्राथमिकताएँ जोड़ी जा चुकी हैं।';

  @override
  String get checkinTitle => 'शाम की समीक्षा';

  @override
  String get checkinPromptTitle => '30 सेकंड की शाम की समीक्षा करें?';

  @override
  String get checkinPromptAction => 'समीक्षा करें';

  @override
  String get checkinBlockerLabel => 'मुख्य बाधा (वैकल्पिक)';

  @override
  String get checkinNoteLabel => 'एक-लाइन नोट (वैकल्पिक)';

  @override
  String get checkinSaveButton => 'समीक्षा सहेजें';

  @override
  String get checkinSavedToast => 'शाम की समीक्षा सहेजी गई।';

  @override
  String get blockerTired => 'थकान';

  @override
  String get blockerPhone => 'फ़ोन / सोशल मीडिया';

  @override
  String get blockerMotivation => 'कम प्रेरणा';

  @override
  String get blockerWork => 'ज़्यादा काम';

  @override
  String get blockerUnexpected => 'अप्रत्याशित घटना';

  @override
  String get blockerOther => 'अन्य';

  @override
  String get checkinInsightTitle => 'प्राथमिकताएँ और समीक्षा';

  @override
  String get checkinPrioritiesRate7 => 'शीर्ष 3 (7 दिन)';

  @override
  String checkinTopBlockerFormat(String blocker, int count, int total) {
    return '$total में से $count समीक्षाओं में $blocker';
  }

  @override
  String get examModeTitle => 'परीक्षा मोड';

  @override
  String get examModeNameLabel => 'परीक्षा का नाम';

  @override
  String get examModeDefaultName => 'परीक्षा';

  @override
  String get examModeDateLabel => 'परीक्षा तिथि';

  @override
  String get examModeKeepActiveLabel => 'परीक्षा के दौरान सक्रिय रखें';

  @override
  String get examModeActivateButton => 'परीक्षा मोड शुरू करें';

  @override
  String get examModeEndEarlyButton => 'जल्दी समाप्त करें';

  @override
  String examModeCountdown(int days, String name) {
    return '$name में $days दिन शेष';
  }

  @override
  String examModeTodayBanner(String name) {
    return 'आज $name है';
  }

  @override
  String examModePausedSection(int count) {
    return 'परीक्षा के लिए विराम ($count)';
  }

  @override
  String get examModePausedBadge => 'विराम';

  @override
  String get habitCueLabel => 'कब और कहाँ (संकेत, वैकल्पिक)';

  @override
  String get habitCueHint => 'रात के खाने के बाद, मेरी मेज़ पर';

  @override
  String get skipWhyTitle => 'छोड़ने से पहले';

  @override
  String get skipWhyDoIt => 'मैं इसे करूँगा';

  @override
  String get skipWhySkipAnyway => 'फिर भी छोड़ें';

  @override
  String get moodChipLabel => 'आज आप कैसा महसूस कर रहे हैं?';

  @override
  String moodLoggedLabel(int mood, int energy) {
    return 'मूड $mood/5 · ऊर्जा $energy/5';
  }

  @override
  String get moodSheetTitle => 'मूड और ऊर्जा';

  @override
  String get moodLabel => 'मूड';

  @override
  String get energyLabel => 'ऊर्जा';

  @override
  String get moodSaveButton => 'सहेजें';

  @override
  String get moodScale1 => 'बहुत कम';

  @override
  String get moodScale2 => 'कम';

  @override
  String get moodScale3 => 'ठीक';

  @override
  String get moodScale4 => 'अच्छा';

  @override
  String get moodScale5 => 'बहुत अच्छा';

  @override
  String get moodInsightsTitle => 'मूड और ऊर्जा';

  @override
  String moodInsightsNeedMore(int count) {
    return 'सारांश देखने के लिए $count/14 दिन दर्ज करें।';
  }

  @override
  String get moodEnergyByWeekday => 'सप्ताह के दिन अनुसार औसत ऊर्जा';

  @override
  String moodHighCompletionBucket(int days, String avg) {
    return '>=80% आदत दिन ($days दिन): $avg';
  }

  @override
  String moodLowCompletionBucket(int days, String avg) {
    return '<80% आदत दिन ($days दिन): $avg';
  }

  @override
  String get moodPrivacyNote =>
      'मूड और ऊर्जा लॉग केवल डिवाइस पर रहते हैं, JSON निर्यात में शामिल होते हैं, और सारा डेटा हटाने पर मिट जाते हैं।';

  @override
  String get authSectionTitle => 'खाता और सिंक';

  @override
  String get authGuestNote =>
      'आप गेस्ट मोड का उपयोग कर रहे हैं। केवल वैकल्पिक क्लाउड सिंक के लिए साइन इन करें।';

  @override
  String get authEmailOtpButton => 'ईमेल कोड';

  @override
  String get authGoogleButton => 'Google';

  @override
  String get authAppleButton => 'Apple';

  @override
  String get authEmailLabel => 'ईमेल पता';

  @override
  String get authOtpCodeLabel => '6-अंकों का कोड';

  @override
  String get authSendCodeButton => 'कोड भेजें';

  @override
  String get authVerifyButton => 'सत्यापित करें और साइन इन करें';

  @override
  String get authSignOutButton => 'साइन आउट (स्थानीय डेटा रखें)';

  @override
  String get authDeleteAccountButton => 'खाता और क्लाउड डेटा हटाएँ';

  @override
  String get authDeleteConfirmTitle => 'क्या खाता स्थायी रूप से हटाएँ?';

  @override
  String get authDeleteConfirmBody =>
      'यह आपका क्लाउड खाता, सिंक की गई आदतें और स्थानीय डेटा स्थायी रूप से हटा देगा। कॉपी चाहिए तो पहले JSON बैकअप निर्यात करें।';

  @override
  String get settingsWorkspaceModules => 'वर्कस्पेस / मॉड्यूल';

  @override
  String get settingsMinimalModeTitle => 'मिनिमल मोड';

  @override
  String get settingsMinimalModeSubtitle =>
      'टुडे को केवल आदतों, फोकस और स्ट्रीक तक सीमित रखें। अतिरिक्त मॉड्यूल खोलने के लिए बंद करें।';

  @override
  String get moduleGoalsLabel => 'टुडे पर लक्ष्य कार्ड';

  @override
  String get moduleTop3Label => 'शीर्ष 3 प्राथमिकताएँ';

  @override
  String get moduleEveningCheckinLabel => 'शाम का चेक-इन';

  @override
  String get moduleMoodLabel => 'मूड और ऊर्जा';

  @override
  String get moduleExamModeLabel => 'परीक्षा मोड';

  @override
  String get minimalUnlockTitle => 'क्या अधिक मॉड्यूल के लिए तैयार हैं?';

  @override
  String get minimalUnlockSubtitle =>
      'दिन 7 के बाद, आप सेटिंग्स में लक्ष्य, शीर्ष 3 प्राथमिकताएँ, शाम का चेक-इन, मूड और ऊर्जा और परीक्षा मोड खोल सकते हैं।';

  @override
  String get keystoneHabitTip =>
      '3 आदतों से शुरुआत करने पर दिन 21 तक पहुँचने की संभावना तीन गुना बढ़ जाती है';

  @override
  String get keystoneHabitProceedNote =>
      'यदि आप चाहें तो चुनी गई सभी आदतों के साथ आगे बढ़ सकते हैं।';

  @override
  String get keystoneHabitProceedButton => 'फिर भी आगे बढ़ें';

  @override
  String get rescueBannerTitle => 'कल चूक गए। इसे लगातार दो न बनाएं।';

  @override
  String get rescueDoFullHabit => 'पूरी आदत करें';

  @override
  String get rescueHardDayWin => 'कठिन दिन जीत';

  @override
  String get focusStartTwoMin => '2 मिनट शुरू करें';

  @override
  String get focusStartTwoMinSub =>
      'त्वरित 2-मिनट के फोकस सत्र से शुरुआत की झिझक दूर करें।';

  @override
  String get focusKeepGoingTenMin => 'जारी रखें (+10 मिनट)';

  @override
  String get focusMarkDone => 'पूर्ण चिह्नित करें';

  @override
  String get timeOfDayLabel => 'दिन का समय';

  @override
  String get bucketMorning => 'सुबह';

  @override
  String get bucketAfternoon => 'दोपहर';

  @override
  String get bucketEvening => 'शाम';

  @override
  String get bucketAnytime => 'कभी भी';

  @override
  String momentum21Label(int percent) {
    return '21-दिन की गति: $percent%';
  }

  @override
  String get lockIn21Title => '21-दिन लॉक-इन';

  @override
  String lockIn21Progress(int done, int total) {
    return '$done/$total दिन';
  }

  @override
  String get weeklyResetReadyTitle => 'साप्ताहिक रीसेट तैयार';

  @override
  String get weeklyResetReadySub =>
      '30 सेकंड में अपने सप्ताह की समीक्षा करें और एक छोटा सुधार चुनें।';

  @override
  String get weeklyResetProofTitle => 'आपके सप्ताह का प्रमाण';

  @override
  String get weeklyResetSeeFix => 'एक सिस्टम सुधार देखें';

  @override
  String get weeklyResetFixTitle => 'एक सिस्टम सुधार';

  @override
  String get weeklyResetNoFixNeeded =>
      'इस सप्ताह कोई बाधा पैटर्न नहीं दिखा। ऐसे ही जारी रखें।';

  @override
  String get weeklyResetDismiss => 'बंद करें';

  @override
  String get identitySectionLabel => 'पहचान कथन';

  @override
  String get identityFieldLabel => 'मैं ऐसा व्यक्ति बन रहा हूँ जो...';

  @override
  String get identityFieldHint =>
      'जैसे, हर दिन कोडिंग के लिए बैठता है, चाहे 10 मिनट ही क्यों न हो';

  @override
  String get identityFallbackQuote =>
      'हर छोटा प्रयास उस व्यक्ति के लिए एक वोट है जो आप बन रहे हैं।';

  @override
  String skipWallTitle(String habitName) {
    return '$habitName छोड़ने से पहले रुकें';
  }

  @override
  String get skipWallSubtitle =>
      'आज के लिए सबसे छोटा ईमानदार विकल्प चुनें — कोई अपराधबोध नहीं।';

  @override
  String get skipWallDoTwoMin => 'इसके बजाय 2 मिनट करें';

  @override
  String get skipWallUseHardDay => 'कठिन दिन लक्ष्य चुनें';

  @override
  String get skipWallHardDayCapNote =>
      'इस महीने का कठिन दिन कोटा पूरा (4/4 उपयोग)।';

  @override
  String get skipWallSkipForToday => 'आज के लिए छोड़ें';

  @override
  String get updateCheckToggleTitle => 'ऐप अपडेट जांचें';

  @override
  String get updatePrivacyNote =>
      'केवल consistentlyapp.vercel.app/version.json लाता है — कोई उपयोगकर्ता डेटा या एनालिटिक्स नहीं। आपकी स्थानीय आदतें सुरक्षित रहती हैं।';

  @override
  String updateAvailableTitle(String version) {
    return 'अपडेट उपलब्ध: v$version';
  }

  @override
  String get updateAvailableCardSub =>
      'क्या नया है देखने और सुरक्षित रूप से अपडेट करने के लिए टैप करें।';

  @override
  String get updateWhatsNewLabel => 'क्या नया है';

  @override
  String get updateNowButton => 'अभी अपडेट करें';

  @override
  String get updateCancelButton => 'डाउनलोड रद्द करें';

  @override
  String get updateSkipVersionButton => 'यह संस्करण छोड़ें';

  @override
  String get updateCheckNowButton => 'अपडेट जांचें';

  @override
  String get updateUpToDateMessage => 'आप नवीनतम संस्करण पर हैं।';
}
