// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bolo';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get greetingNight => 'Good night';

  @override
  String tapToSpeak(String name) {
    return 'Tap $name and speak';
  }

  @override
  String get orbLabel => 'Voice input. Double tap to start or stop listening.';

  @override
  String get listening => 'Listening…';

  @override
  String get thinking => 'Understanding…';

  @override
  String get typeInstead => 'Type instead';

  @override
  String get inputHint => 'e.g. Remind me to pay rent tomorrow at 10 am';

  @override
  String get send => 'Send';

  @override
  String get micUnavailable =>
      'Speech recognition isn\'t available. You can type instead.';

  @override
  String get heardNothing => 'I didn\'t hear anything. Try again?';

  @override
  String get offlineSaved =>
      'You\'re offline. Saved to Inbox, so you can process it later.';

  @override
  String get quotaExceeded =>
      'Today\'s voice-command limit is used up. You can still add things by hand.';

  @override
  String get notUnderstood => 'I didn\'t quite get that. Pick a type below.';

  @override
  String get serverError =>
      'Bolo\'s server didn\'t answer. Nothing was saved. Try again, or fill in the card yourself.';

  @override
  String get tooLong => 'That\'s too long (max 500 characters).';

  @override
  String get notSignedIn =>
      'Not connected yet. Check the internet and try again.';

  @override
  String get heard => 'Heard';

  @override
  String get navToday => 'Today';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navMoney => 'Money';

  @override
  String get navSettings => 'Settings';

  @override
  String get intentReminder => 'Reminder';

  @override
  String get intentTask => 'Task';

  @override
  String get intentExpense => 'Expense';

  @override
  String get intentReceivable => 'They owe me';

  @override
  String get intentPayable => 'I owe them';

  @override
  String get intentSettle => 'Settled';

  @override
  String get intentSummary => 'Summary';

  @override
  String get intentUnknown => 'Choose a type';

  @override
  String get fieldTitle => 'What';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldAmount => 'Amount (৳)';

  @override
  String get fieldPerson => 'Person';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldTime => 'Time';

  @override
  String get fieldRemindBefore => 'Remind me one day before';

  @override
  String get fieldRepeat => 'Repeat';

  @override
  String get repeatNone => 'Once';

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get noDate => 'No date';

  @override
  String get pickDate => 'Pick date';

  @override
  String get pickTime => 'Pick time';

  @override
  String get save => 'Save';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get undo => 'Undo';

  @override
  String get saved => 'Saved';

  @override
  String get delete => 'Delete';

  @override
  String get financialNote =>
      'Money record: nothing is saved until you tap Confirm.';

  @override
  String get largeAmountTitle => 'Large amount';

  @override
  String largeAmountBody(String amount) {
    return '$amount: are you sure this is correct?';
  }

  @override
  String get ambiguityAmPm => 'Morning or evening? Please check the time.';

  @override
  String get ambiguityRelativeDay => 'Which day did you mean? Please check.';

  @override
  String get ambiguityRelativeWeek => 'This week or next week? Please check.';

  @override
  String get ambiguityMissingDate => 'Please pick a date.';

  @override
  String get problemMissingTitle => 'Add what this is about';

  @override
  String get problemMissingAmount => 'Enter a valid amount';

  @override
  String get problemMissingPerson => 'Enter the person\'s name';

  @override
  String get problemMissingDate => 'Pick a date and time';

  @override
  String get problemTimeInPast => 'This time has already passed';

  @override
  String get pickEntryToSettle => 'Which entry was settled?';

  @override
  String get noOpenEntries => 'No open entries for this person.';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catBills => 'Bills';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catHealth => 'Health';

  @override
  String get catEducation => 'Education';

  @override
  String get catMobile => 'Mobile recharge';

  @override
  String get catFamily => 'Family';

  @override
  String get catOther => 'Other';

  @override
  String get todayTitle => 'Today';

  @override
  String get spentToday => 'Spent today';

  @override
  String get spentMonth => 'This month';

  @override
  String get toReceive => 'To receive';

  @override
  String get toPay => 'To pay';

  @override
  String get remindersToday => 'Today\'s reminders';

  @override
  String get dueTasks => 'Due & overdue';

  @override
  String nothingToday(String name) {
    return 'Nothing for today yet. Tap $name and tell me something.';
  }

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get noTasks => 'No open tasks';

  @override
  String get noReminders => 'No upcoming reminders';

  @override
  String get addManually => 'Add';

  @override
  String get due => 'Due';

  @override
  String get overdue => 'Overdue';

  @override
  String get expensesTitle => 'This month\'s spending';

  @override
  String get ledgerTitle => 'Owed & owing';

  @override
  String get settle => 'Mark settled';

  @override
  String settleConfirm(String person, String amount) {
    return 'Mark $person · $amount as settled?';
  }

  @override
  String get noExpenses => 'No spending recorded this month';

  @override
  String get noLedger => 'No one owes anyone. Nice!';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'App language';

  @override
  String get speechLanguage => 'Speaking language';

  @override
  String get summaryTime => 'Daily summary notification';

  @override
  String get off => 'Off';

  @override
  String get account => 'Account';

  @override
  String get anonymousWarning =>
      'Your account isn\'t secured yet. If you uninstall the app, your data will be lost.';

  @override
  String get secureAccount => 'Secure with email';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password (min 6 characters)';

  @override
  String accountSecured(String email) {
    return 'Secured: $email';
  }

  @override
  String get privacy => 'Privacy';

  @override
  String get privacyBody =>
      'Bolo never records audio. The text of what you say is sent to an AI service only to understand it, and is not stored. Your records are visible only to you.';

  @override
  String get privacyBodyOnDevice =>
      'What you ask is understood on this phone, and no AI service is connected in this version. Bolo keeps no recordings. Details are below.';

  @override
  String get inbox => 'Inbox';

  @override
  String get inboxEmpty => 'Nothing waiting';

  @override
  String get process => 'Process';

  @override
  String get signInFailed =>
      'Couldn\'t connect. Turn on the internet and try again.';

  @override
  String get retry => 'Retry';

  @override
  String get summaryNotificationTitle => 'Today\'s summary';

  @override
  String summaryNotificationBody(String tasks, String spent) {
    return '$tasks tasks left · spent $spent';
  }

  @override
  String get notificationsOff =>
      'Turn on notifications so reminders can reach you.';

  @override
  String get enable => 'Enable';

  @override
  String speakExpense(String amount, String category) {
    return '$amount for $category. Shall I save it?';
  }

  @override
  String speakReminder(String when, String title) {
    return 'I\'ll remind you $when: $title. Okay?';
  }

  @override
  String speakTask(String title) {
    return 'New task: $title. Shall I save it?';
  }

  @override
  String speakReceivable(String person, String amount) {
    return '$person will give you $amount. Please confirm.';
  }

  @override
  String speakPayable(String person, String amount) {
    return 'You will give $person $amount. Please confirm.';
  }

  @override
  String speakSettle(String person) {
    return 'Which of $person\'s entries was settled?';
  }

  @override
  String get speakUnknown =>
      'Sorry, I didn\'t understand. Please choose a type.';

  @override
  String get speakSaved => 'Done, saved!';

  @override
  String get voiceReplies => 'Voice replies (Bolo talks back)';

  @override
  String get voiceUnavailable =>
      'No voice for this language is installed on this phone. Install it from Settings → Text-to-speech.';

  @override
  String get pickContact => 'Choose from contacts';

  @override
  String get addToCalendar => 'Also add to phone calendar';

  @override
  String get scanReceipt => 'Scan receipt';

  @override
  String get scanNoText =>
      'Couldn\'t read any text. Try again with better light, or enter it by hand.';

  @override
  String get scanFailed =>
      'Scanning didn\'t work on this phone. Please enter it by hand.';

  @override
  String get scanHint =>
      'Read on your phone; the photo is deleted right away. Please check the amount.';

  @override
  String get devicePowers => 'Device features';

  @override
  String get devicePowersBody =>
      'Bolo only uses what you ask for and what you allow in You → Phone access. Phone actions (flashlight, volume, alarms, battery, brightness, screenshots…) are understood on the phone itself and never sent anywhere. Calls, SMS, notifications, calendar, location and screen text are read on the phone only when you ask, and never uploaded. Calls, messages and taps in other apps always ask you first; after you confirm a WhatsApp message or SMS, Bolo presses Send if Screen control is on; otherwise you tap Send. Money transfers, passwords and OTPs are never handled. In the background Bolo only listens for its name (if hands-free is on) and, if you turn it on, notices transaction SMS; both show a notification.';

  @override
  String get updateTitle => 'Update available';

  @override
  String updateBody(String version) {
    return 'Bolo $version is ready. Your data stays safe in your account.';
  }

  @override
  String get updateMandatoryBody =>
      'This update is required to keep using Bolo.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateHowTo =>
      'The new version downloads in your browser. Open it and tap Install (allow \"Install unknown apps\" if Android asks).';

  @override
  String get updateOpenFailed => 'Couldn\'t open the download link.';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get upToDate => 'You have the latest version.';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get offlineParserNote =>
      'Understood on your phone (AI not connected). Please check the details.';

  @override
  String get nothingPlannedToday => 'No reminders or tasks today.';

  @override
  String get exactAlarmTitle => 'Ring reminders on time?';

  @override
  String get exactAlarmBody =>
      'Android may delay reminders by a few minutes. On the next screen, turn on \"Allow setting alarms and reminders\" for Bolo so they ring exactly on time.';

  @override
  String get exactAlarmOpen => 'Turn on';

  @override
  String get intentCall => 'Call';

  @override
  String get intentPlay => 'Play music';

  @override
  String get intentOpen => 'Open app';

  @override
  String speakCall(String name) {
    return 'Calling $name.';
  }

  @override
  String speakPlay(String query) {
    return 'Playing $query.';
  }

  @override
  String speakOpen(String app) {
    return 'Opening $app.';
  }

  @override
  String get wakeGreeting => 'Yes?';

  @override
  String get needUnlock => 'Please unlock your phone first.';

  @override
  String appNotFound(String app) {
    return 'I couldn\'t find an app called \"$app\".';
  }

  @override
  String get playFailed =>
      'I couldn\'t find a music app or YouTube on this phone.';

  @override
  String get callWho => 'Who should I call?';

  @override
  String get callButton => 'Call';

  @override
  String callNoMatch(String name) {
    return 'I couldn\'t find \"$name\" in your contacts.';
  }

  @override
  String get callTypeNumber => 'Or type a number';

  @override
  String get contactsPermissionNeeded =>
      'To find people by name, allow Bolo to read your contacts. Or pick one below.';

  @override
  String callConfirmQuestion(String name) {
    return 'Shall I call $name?';
  }

  @override
  String get callDialerNote =>
      'Calling isn\'t allowed, so the dialer opened with the number.';

  @override
  String get lockedHint =>
      'Your phone is locked: Bolo is only listening. Your data stays hidden until you unlock.';

  @override
  String get assistantTitle => 'Assistant';

  @override
  String get assistantName => 'Assistant\'s name';

  @override
  String get assistantNameHint =>
      'Call it by this name. English letters, e.g. Bolo, Robi, Mina.';

  @override
  String get assistantNameInvalid => 'Use 2–20 English letters.';

  @override
  String get assistantNameUnknown =>
      'The offline listener doesn\'t know this word, so it couldn\'t hear it. Try another name (e.g. Bolo, Robi, Mina, Jarvis).';

  @override
  String handsFree(String name) {
    return 'Answer when I say \"$name\"';
  }

  @override
  String handsFreeBody(String name) {
    return 'Say \"$name\" even when the screen is off or locked. Listening happens on this phone; nothing is recorded or sent.';
  }

  @override
  String get sensitivity => 'How easily it hears its name';

  @override
  String get sensLow => 'Less';

  @override
  String get sensNormal => 'Normal';

  @override
  String get sensHigh => 'More';

  @override
  String get allowLockScreen => 'Appear on the lock screen';

  @override
  String get allowButton => 'Allow';

  @override
  String get allowedLabel => 'On';

  @override
  String get handsFreeLimits =>
      'Say the call on its own, then wait for Bolo. While you use another app Bolo doesn\'t open by itself: it shows a notification, and the microphone opens only if you tap it. It stops listening during calls and while another app records. Works while the phone is on (screen off or locked is fine), not when it is switched off. Uses a little more battery and shows a permanent notification. After a restart or an update Bolo shows a notification: tap it to switch hands-free back on. For the most reliable listening, allow \"Keep running in the background\" in You → Phone access.';

  @override
  String assistantCanDo(String name) {
    return 'Try: \"$name, call Ammu\", \"torch jalao\", \"alarm at 6 am\", \"message Ammu on WhatsApp\", \"battery koto?\", \"10 minute er timer\", \"open YouTube\".';
  }

  @override
  String get micPermission =>
      'Bolo needs microphone permission. Turn it on in Settings › Apps › Bolo › Permissions.';

  @override
  String get micBusy =>
      'The microphone is busy or silent. Close other apps using the mic (or disconnect Bluetooth) and try again.';

  @override
  String get micStopped =>
      'The emergency stop is on, so the microphone stays off. Turn it back on in AI keyboard and replies.';

  @override
  String get speechLanguageUnavailable =>
      'This phone\'s speech recognizer can\'t understand this language. Install or update Google\'s speech service, or change the speech language in Settings.';

  @override
  String get speechNetwork =>
      'Speech recognition needs the internet on this phone. Check your connection, or type instead.';

  @override
  String get speechServiceError =>
      'The phone\'s speech service had a problem. Please try again.';

  @override
  String get notRecognized =>
      'I heard you but couldn\'t make out the words. Please try again.';

  @override
  String get voiceCheck => 'Voice check';

  @override
  String get voiceCheckHint =>
      'If voice input doesn\'t work on this phone, run this and send the report to the Bolo team. It has no recordings or personal data.';

  @override
  String get voiceCheckRun => 'Run voice check';

  @override
  String get voiceCheckCopy => 'Copy report';

  @override
  String get voiceCheckCopied => 'Report copied';

  @override
  String get guestLocalOnly =>
      'Your data is saved only on this phone. If you uninstall the app or clear its data, it can\'t be recovered. Backup and sync with an account are coming in a later update.';

  @override
  String get migrationRunning => 'Moving your data onto this phone…';

  @override
  String migrationDone(String count) {
    return 'Your data is on this phone: $count items moved.';
  }

  @override
  String get migrationCacheOnly =>
      'Some items will finish moving when you\'re online.';

  @override
  String get migrationFailed =>
      'Couldn\'t finish moving your earlier data. Bolo will try again; nothing was deleted.';

  @override
  String get dbOpenFailed =>
      'Bolo couldn\'t open its data on this phone. Nothing was deleted. Please close the app and open it again.';

  @override
  String get accountUnavailableTitle => 'Bolo couldn\'t check your account';

  @override
  String get accountUnavailableBody =>
      'Nothing was deleted. If you have an account, try again before adding anything new. If you use Bolo without an account, you can continue.';

  @override
  String get accountUnavailableRetry => 'Try again';

  @override
  String get accountUnavailableTrying => 'Trying…';

  @override
  String get accountUnavailableContinue => 'Continue without an account';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get contactWhich => 'Which contact?';

  @override
  String contactNoMatch(String name) {
    return 'I couldn\'t find \"$name\". Pick a contact or type it below.';
  }

  @override
  String get typeEmail => 'Or type an email address';

  @override
  String get skipEmailAddress => 'Continue without an address';

  @override
  String rememberChoice(String alias) {
    return 'Remember: \"$alias\" means this contact';
  }

  @override
  String get emailDraftTitle => 'Email draft';

  @override
  String get emailDraftNote =>
      'Bolo wrote this draft on your phone (no AI). Check it: it opens in your email app, and nothing is sent until you tap Send there.';

  @override
  String get emailTo => 'To';

  @override
  String get emailSubject => 'Subject';

  @override
  String get emailBody => 'Message';

  @override
  String get openInEmailApp => 'Open in email app';

  @override
  String get sayYesOrNo => 'Listening… say yes or no';

  @override
  String get memoryTitle => 'Memory';

  @override
  String get memoryEmpty =>
      'Nothing remembered yet. Say \"when I say Mom, I mean…\" to teach Bolo who someone is.';

  @override
  String get memoryHint =>
      'Stored only on this phone. Bolo uses it to find the right contact.';

  @override
  String get memoryForget => 'Forget';

  @override
  String get memoryClear => 'Forget everything';

  @override
  String get defaultAssistantTitle => 'Default assistant';

  @override
  String get defaultAssistantOn =>
      'Bolo is this phone\'s assistant: long-press Home (or use the assistant gesture) to open it.';

  @override
  String get defaultAssistantOff =>
      'Make Bolo open when you long-press Home or use the assistant gesture.';

  @override
  String get defaultAssistantSet => 'Set up';

  @override
  String speechLanguageChip(String language) {
    return 'Speaking: $language';
  }

  @override
  String get speechLanguageChipHint =>
      'The language Bolo listens for. Tap to switch. The app\'s language is separate (top right).';

  @override
  String get speechLanguageHelp =>
      'The language you speak to Bolo. It can differ from the app language: for example an English app while you speak Bangla.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get editTranscript => 'Correct what I heard';

  @override
  String get correctByVoice => 'Correct by voice';

  @override
  String get correctionNotUnderstood =>
      'I couldn\'t catch the change. You can edit it on the card.';

  @override
  String get intentLedger => 'Who owes whom?';

  @override
  String get problemMissingDirection => 'Choose who owes whom.';

  @override
  String get whoOwesPrompt =>
      'I couldn\'t tell who owes whom, so I didn\'t guess. Please choose below.';

  @override
  String speakWhoOwes(String person, String amount) {
    return '$amount with $person: who owes whom? Please choose on the card.';
  }

  @override
  String ledgerTheyOweYou(String person) {
    return '$person owes you';
  }

  @override
  String ledgerYouOweThem(String person) {
    return 'You owe $person';
  }

  @override
  String get moneySome => 'some money';

  @override
  String get languageOnboardingTitle => 'Choose your languages';

  @override
  String get languageOnboardingBody =>
      'The app and the language you speak to Bolo can be different, for example English menus while you speak Bangla. You can change both later in Settings.';

  @override
  String get onboardingWelcome => 'Welcome to Bolo';

  @override
  String get onboardingPrivacy =>
      'Without an account, your records stay only on this phone. Bolo never records audio.';

  @override
  String get languageOnboardingContinue => 'Continue';

  @override
  String get profileTitle => 'You and Bolo';

  @override
  String get profileHint =>
      'Kept only on this phone. Bolo uses your name when it greets you.';

  @override
  String get profileName => 'Your name';

  @override
  String get profileNameNone =>
      'Not set. Say “my name is …” or tap to write it.';

  @override
  String get profileNameEdit => 'What should Bolo call you?';

  @override
  String get profileNameInvalid => 'Use 1–3 words of letters (at most 30).';

  @override
  String get profileCity => 'Weather city';

  @override
  String get onlineAnswers => 'Online answers';

  @override
  String get onlineAnswersHint =>
      'Weather from Open-Meteo (only the city is sent) and short answers from Wikipedia (only the question\'s topic is sent). Nothing else leaves the phone. Off: Bolo asks before going online.';

  @override
  String get navHome => 'Home';

  @override
  String get navPlan => 'Plan';

  @override
  String get navFinance => 'Finance';

  @override
  String get navExplore => 'Explore';

  @override
  String get navYou => 'You';

  @override
  String get statusAvailable => 'Available';

  @override
  String get statusBeta => 'Beta';

  @override
  String get statusComingSoon => 'Coming soon';

  @override
  String get statusRequiresSetup => 'Needs setup';

  @override
  String get statusUnavailable => 'Not available';

  @override
  String get statusExplainAvailable => 'This works today.';

  @override
  String get statusExplainBeta =>
      'This works, but it is still experimental. Check the result before you rely on it.';

  @override
  String get statusExplainComingSoon =>
      'This is planned and doesn\'t work yet. Nothing has been set up for it, and nothing about you is sent anywhere because of it.';

  @override
  String get statusExplainRequiresSetup =>
      'This works after you turn something on.';

  @override
  String get statusExplainUnavailable =>
      'This isn\'t available on this phone or in this version of Bolo.';

  @override
  String get setupOnlineAnswers =>
      'Turn on Online answers in You → You and Bolo. Only the city or the question\'s topic is sent, never your records, contacts or history.';

  @override
  String get featureOpen => 'Open';

  @override
  String get featureOpenSettings => 'Open settings';

  @override
  String get featureAskBolo => 'Ask Bolo';

  @override
  String get featureTrySaying => 'Try saying';

  @override
  String get featurePermissionsTitle => 'Permissions it will use';

  @override
  String get featurePermissionsNote =>
      'Bolo asks for these only when you first use the feature, never just because it\'s listed here.';

  @override
  String get permMicrophone => 'Microphone';

  @override
  String get permNotifications => 'Notifications';

  @override
  String get permContacts => 'Contacts';

  @override
  String get permCamera => 'Camera';

  @override
  String get permCalendar => 'Calendar';

  @override
  String get permFiles => 'Files';

  @override
  String get groupPlan => 'Plan';

  @override
  String get groupFinance => 'Finance';

  @override
  String get groupKnowledge => 'Knowledge and documents';

  @override
  String get groupCommunication => 'Communication';

  @override
  String get groupEveryday => 'Everyday help';

  @override
  String get groupLearning => 'Learning and growth';

  @override
  String get groupBusiness => 'Work and business';

  @override
  String get groupYou => 'You';

  @override
  String get comingToBolo => 'Coming to Bolo';

  @override
  String get exploreIntro =>
      'What Bolo can do today, and what\'s on the way. Items marked Coming soon don\'t work yet.';

  @override
  String get homeTryAsking => 'Try asking';

  @override
  String get homeSuggestToday => 'What\'s my plan for today?';

  @override
  String get homeSuggestSpent => 'How much did I spend this month?';

  @override
  String get homeSuggestExpense => 'Rickshaw fare 50 taka';

  @override
  String get homeSuggestRemind => 'Remind me to call Karim tomorrow at 10 am';

  @override
  String get homeExploreLink => 'See everything Bolo can do';

  @override
  String get featureTasksName => 'Tasks';

  @override
  String get featureTasksDesc =>
      'Add tasks by voice or by hand, with due dates, and tick them off.';

  @override
  String get featureRemindersName => 'Reminders';

  @override
  String get featureRemindersDesc =>
      'One-time, daily or weekly reminders that ring on this phone, even offline.';

  @override
  String get featureUpcomingName => 'Upcoming';

  @override
  String get featureUpcomingDesc =>
      'Your open reminders and tasks, including what\'s overdue.';

  @override
  String get featureDailyPlannerName => 'Daily planner';

  @override
  String get featureDailyPlannerDesc =>
      'Today at a glance: what\'s overdue, what rings or is due today in time order, and tasks for any time. Built only from your own reminders and tasks. You can also say \"Plan my day\".';

  @override
  String get featureCalendarName => 'Calendar';

  @override
  String get featureCalendarDesc =>
      'See your reminders and tasks on a calendar. For now, a reminder card can also add it to your phone\'s calendar.';

  @override
  String get featureNotesName => 'Notes';

  @override
  String get featureNotesDesc =>
      'Write quick notes, pin the important ones and search them, or say \"Take a note: …\" and check it before it\'s saved. Kept only on this phone.';

  @override
  String get featureRoutinesName => 'Routines';

  @override
  String get featureRoutinesDesc =>
      'A set of steps you repeat, like a morning routine.';

  @override
  String get featureHabitsName => 'Habits';

  @override
  String get featureHabitsDesc =>
      'Track the habits you want to build, day by day.';

  @override
  String get featureGoalsName => 'Goals';

  @override
  String get featureGoalsDesc =>
      'Set personal goals and break them into steps.';

  @override
  String get featureCompletedName => 'Completed';

  @override
  String get featureCompletedDesc =>
      'The tasks and reminders you\'ve finished, newest first. A finished task can be moved back.';

  @override
  String get featureExpensesName => 'Expenses';

  @override
  String get featureExpensesDesc =>
      'Say or type what you spent. Bolo shows a card and saves it only when you confirm.';

  @override
  String get featureDebtsName => 'Debts and dues';

  @override
  String get featureDebtsDesc =>
      'Who owes you and whom you owe. Bolo never guesses the direction: when it\'s unclear, you choose.';

  @override
  String get featureFinanceOverviewName => 'Overview';

  @override
  String get featureFinanceOverviewDesc =>
      'This month\'s spending and your dues, from your own records.';

  @override
  String get featureSpendingCategoriesName => 'Spending categories';

  @override
  String get featureSpendingCategoriesDesc =>
      'This month\'s spending, by category.';

  @override
  String get featureIncomeName => 'Income';

  @override
  String get featureIncomeDesc =>
      'Record the money you receive: salary, sales, freelance work, gifts. Saved only after you confirm, and kept on this phone.';

  @override
  String get featureRepaymentsName => 'Repayments';

  @override
  String get featureRepaymentsDesc =>
      'Record part of a debt being paid back. What is still owed goes down, and each payment is kept in the entry\'s history.';

  @override
  String get featureBudgetsName => 'Budgets';

  @override
  String get featureBudgetsDesc =>
      'Set a monthly limit for a category or for all spending, and see how this month is going. Bolo warns when you\'re close to or over the limit; it never blocks spending.';

  @override
  String get featureSavingsGoalsName => 'Savings goals';

  @override
  String get featureSavingsGoalsDesc =>
      'Save towards something: set a target, put money in or take it out (each one confirmed), and follow your progress. Bolo only keeps track; it doesn\'t move money.';

  @override
  String get featureMonthlyReportsName => 'Monthly reports';

  @override
  String get featureMonthlyReportsDesc =>
      'Each month\'s income, spending by category, what is left over and repayments, worked out on this phone from your own records.';

  @override
  String get featureFinanceInsightsName => 'Insights';

  @override
  String get featureFinanceInsightsDesc =>
      'Patterns in your spending, worked out on this phone.';

  @override
  String get featureKnowledgeBaseName => 'Notes and knowledge';

  @override
  String get featureKnowledgeBaseDesc =>
      'Keep what you learn organised in one place.';

  @override
  String get featureDocumentStorageName => 'Documents';

  @override
  String get featureDocumentStorageDesc => 'Keep important documents in Bolo.';

  @override
  String get featureDocumentSummariesName => 'Document summaries';

  @override
  String get featureDocumentSummariesDesc =>
      'Short summaries of long documents. This needs an AI service, which isn\'t connected.';

  @override
  String get featureDocumentQaName => 'Ask your documents';

  @override
  String get featureDocumentQaDesc =>
      'Answers to your questions from a document you choose.';

  @override
  String get featurePdfAssistantName => 'PDF help';

  @override
  String get featurePdfAssistantDesc => 'Read, search and understand PDFs.';

  @override
  String get featureFileOrganizationName => 'File organisation';

  @override
  String get featureFileOrganizationDesc =>
      'Sort your files and find them again.';

  @override
  String get featureReadingListsName => 'Reading lists';

  @override
  String get featureReadingListsDesc => 'Save things to read later.';

  @override
  String get featureEmailAssistName => 'Email drafts';

  @override
  String get featureEmailAssistDesc =>
      'Bolo writes a simple first draft on the phone. You check and edit it before it opens in your email app.';

  @override
  String get featureEmailAssistExample =>
      'Write an email to my teacher about tomorrow\'s class';

  @override
  String get featureMessageDraftingName => 'Messages';

  @override
  String get featureMessageDraftingDesc =>
      'Say a message for someone. Bolo opens WhatsApp or SMS with it, and you send it.';

  @override
  String get featureMessageDraftingExample => 'Message Karim I\'m on my way';

  @override
  String get featureContactShortcutsName => 'Calls and contacts';

  @override
  String get featureContactShortcutsDesc =>
      'Call people by name, and teach Bolo who \"Mom\" is.';

  @override
  String get featureContactShortcutsExample => 'Call mom';

  @override
  String get featureMeetingPrepName => 'Meeting preparation';

  @override
  String get featureMeetingPrepDesc => 'An agenda and notes before a meeting.';

  @override
  String get featureCommunicationOrganizerName => 'Communication hub';

  @override
  String get featureCommunicationOrganizerDesc =>
      'Keep track of who you need to reply to.';

  @override
  String get featureCalculationsName => 'Calculations';

  @override
  String get featureCalculationsDesc =>
      'Quick sums by voice, worked out on the phone.';

  @override
  String get featureCalculationsExample => 'What is 250 times 12?';

  @override
  String get featureWebResearchName => 'Web search';

  @override
  String get featureWebResearchDesc =>
      'Bolo asks you first, then opens the search in your browser.';

  @override
  String get featureWebResearchExample => 'Search for Dhaka metro timings';

  @override
  String get featureGeneralQuestionsName => 'Quick answers';

  @override
  String get featureGeneralQuestionsDesc =>
      '\"Who is…\" and \"what is…\" answers from Wikipedia. Open conversation needs an AI assistant, which isn\'t connected.';

  @override
  String get featureGeneralQuestionsExample => 'Who is Rabindranath Tagore?';

  @override
  String get featureWeatherName => 'Weather';

  @override
  String get featureWeatherDesc =>
      'Today\'s and tomorrow\'s weather for your city, from Open-Meteo.';

  @override
  String get featureWeatherExample => 'Will it rain tomorrow?';

  @override
  String get featureTranslationName => 'Translation';

  @override
  String get featureTranslationDesc => 'Translate between Bangla and English.';

  @override
  String get featureConversionsName => 'Time and unit conversions';

  @override
  String get featureConversionsDesc =>
      'Convert time zones, lengths, weights and more.';

  @override
  String get featureLocalDiscoveryName => 'Nearby places';

  @override
  String get featureLocalDiscoveryDesc =>
      'Find shops, pharmacies and services near you.';

  @override
  String get featureTravelPlanningName => 'Travel planning';

  @override
  String get featureTravelPlanningDesc =>
      'Plan trips, routes and what to pack.';

  @override
  String get featureShoppingResearchName => 'Shopping research';

  @override
  String get featureShoppingResearchDesc =>
      'Compare products and prices before you buy.';

  @override
  String get featureStudyPlannerName => 'Study planner';

  @override
  String get featureStudyPlannerDesc => 'Plan your study time before exams.';

  @override
  String get featureLearningGoalsName => 'Learning goals';

  @override
  String get featureLearningGoalsDesc =>
      'Choose what you want to learn and track it.';

  @override
  String get featureExplanationsName => 'Explanations';

  @override
  String get featureExplanationsDesc =>
      'Topics explained simply, step by step.';

  @override
  String get featureLanguagePracticeName => 'Language practice';

  @override
  String get featureLanguagePracticeDesc =>
      'Practise speaking English or Bangla with Bolo.';

  @override
  String get featureReadingProgressName => 'Reading progress';

  @override
  String get featureReadingProgressDesc =>
      'Keep track of the books you\'re reading.';

  @override
  String get featurePersonalGrowthName => 'Personal development';

  @override
  String get featurePersonalGrowthDesc =>
      'Small steps towards the person you want to be.';

  @override
  String get featureBusinessOrganizerName => 'Business organiser';

  @override
  String get featureBusinessOrganizerDesc =>
      'Keep your work and business details in order.';

  @override
  String get featureMeetingNotesName => 'Meeting notes';

  @override
  String get featureMeetingNotesDesc =>
      'Notes and action points from your meetings.';

  @override
  String get featureProfessionalWritingName => 'Professional writing';

  @override
  String get featureProfessionalWritingDesc =>
      'Letters, applications and reports.';

  @override
  String get featureProjectPlanningName => 'Project planning';

  @override
  String get featureProjectPlanningDesc =>
      'Break projects into milestones and tasks.';

  @override
  String get featureWorkTasksName => 'Work tasks';

  @override
  String get featureWorkTasksDesc =>
      'Keep work tasks apart from personal ones.';

  @override
  String get featureSmallBusinessName => 'Small-business help';

  @override
  String get featureSmallBusinessDesc =>
      'Sales, stock and customer dues for small shops.';

  @override
  String get featureProfileName => 'Profile';

  @override
  String get featureProfileDesc =>
      'Your name and weather city, saved on this phone.';

  @override
  String get featureLanguagesName => 'App language';

  @override
  String get featureLanguagesDesc => 'Bangla or English for the whole app.';

  @override
  String get featureSpeakingName => 'Speaking and voice';

  @override
  String get featureSpeakingDesc =>
      'The language you speak in, and whether Bolo answers aloud.';

  @override
  String get featurePersonalizationName => 'Assistant name and hands-free';

  @override
  String get featurePersonalizationDesc =>
      'Rename the assistant, and wake it by saying its name.';

  @override
  String get featureMemoryName => 'Memory';

  @override
  String get featureMemoryDesc =>
      'What you taught Bolo, like who \"Mom\" is. Kept on this phone; delete it any time. Long-term AI memory is not built.';

  @override
  String get featureNotificationsName => 'Notifications';

  @override
  String get featureNotificationsDesc =>
      'Reminder alarms and the daily summary time.';

  @override
  String get featureSecurityPrivacyName => 'Privacy and security';

  @override
  String get featureSecurityPrivacyDesc =>
      'What stays on the phone, and what Bolo does on a locked screen.';

  @override
  String get featureAccountName => 'Account';

  @override
  String get featureAccountDesc =>
      'As a guest, your records live only on this phone.';

  @override
  String get featureAboutName => 'About Bolo';

  @override
  String get featureAboutDesc => 'Version and updates.';

  @override
  String get featurePersonalityName => 'Assistant style';

  @override
  String get featurePersonalityDesc =>
      'Choose how Bolo talks: brief or detailed, formal or casual.';

  @override
  String get featureConnectedServicesName => 'Connected services';

  @override
  String get featureConnectedServicesDesc =>
      'Link services like email or a calendar, only with your permission. Nothing is connected today.';

  @override
  String get featurePlansName => 'Plans';

  @override
  String get featurePlansDesc =>
      'Bolo is free to use. Plans and pricing haven\'t been decided.';

  @override
  String get featureDataManagementName => 'Your data';

  @override
  String get featureDataManagementDesc =>
      'Export or delete all your records in one step.';

  @override
  String get featureHelpName => 'Help and support';

  @override
  String get featureHelpDesc =>
      'Guides and a way to contact the team. For now, ask Bolo \"What can you do?\"';

  @override
  String get plannerToday => 'Today';

  @override
  String get plannerAnytime => 'Any time';

  @override
  String get plannerEmpty =>
      'Nothing planned for today. Add a task or a reminder, or just tell Bolo.';

  @override
  String get plannerHighPriority => 'High priority';

  @override
  String get notesNew => 'New note';

  @override
  String get notesEdit => 'Edit note';

  @override
  String get notesHint => 'Write your note…';

  @override
  String get notesEmpty => 'No notes yet. Tap + to write one.';

  @override
  String get notesSearch => 'Search notes';

  @override
  String get notesNoMatch => 'No notes match.';

  @override
  String get notesPin => 'Pin to top';

  @override
  String get notesUnpin => 'Unpin';

  @override
  String get notesPinned => 'Pinned';

  @override
  String get notesDeleteConfirm => 'Delete this note?';

  @override
  String get notesDeleted => 'Note deleted';

  @override
  String get notesLocalOnly =>
      'Notes are kept only on this phone. They are not backed up or synced.';

  @override
  String get notesDiscardTitle => 'Discard your changes?';

  @override
  String get notesDiscard => 'Discard';

  @override
  String get notesKeepEditing => 'Keep editing';

  @override
  String get completedTasks => 'Finished tasks';

  @override
  String get completedReminders => 'Done reminders';

  @override
  String get completedEmpty =>
      'Nothing finished yet. Tasks and reminders you tick appear here.';

  @override
  String get completedRestore => 'Mark as not done';

  @override
  String get completedRestored => 'Moved back to your tasks';

  @override
  String get completedShowingLatest => 'Showing the latest 100.';

  @override
  String plannerTomorrow(String count) {
    return 'Tomorrow: $count planned';
  }

  @override
  String completedOn(String date) {
    return 'Finished $date';
  }

  @override
  String get intentIncome => 'Income';

  @override
  String get problemOverpayment =>
      'That\'s more than is still owed on this entry.';

  @override
  String get incSalary => 'Salary';

  @override
  String get incBusiness => 'Business / sales';

  @override
  String get incFreelance => 'Freelance';

  @override
  String get incGift => 'Gift';

  @override
  String get incOther => 'Other';

  @override
  String get repaymentAmountLabel =>
      'Amount paid back (leave empty for all of it)';

  @override
  String get incomeThisMonth => 'Income this month';

  @override
  String get incomeEmpty => 'No income recorded this month.';

  @override
  String get addIncome => 'Add income';

  @override
  String get recordPayment => 'Record a payment';

  @override
  String get paymentHistory => 'Payments';

  @override
  String get paymentHistoryEmpty => 'No payments recorded yet.';

  @override
  String get paymentSettled => 'settled';

  @override
  String get financeLocalNote =>
      'Income and payment history are kept on this phone only.';

  @override
  String get reportIncome => 'Income';

  @override
  String get reportSpent => 'Spent';

  @override
  String get reportNet => 'Income minus spending';

  @override
  String get reportByCategory => 'Spending by category';

  @override
  String get reportIncomeBySource => 'Income by source';

  @override
  String get reportRepaidToYou => 'Paid back to you';

  @override
  String get reportYouRepaid => 'You paid back';

  @override
  String get reportBiggest => 'Biggest expense';

  @override
  String get reportEmpty => 'Nothing recorded in this month.';

  @override
  String get reportMonth => 'Month';

  @override
  String speakIncome(String amount, String category) {
    return '$amount received ($category). Shall I save it?';
  }

  @override
  String speakRepayment(String person, String amount) {
    return '$amount paid back on $person\'s entry. Which one?';
  }

  @override
  String partialRepaymentNote(String paid, String remaining) {
    return 'This records a part-payment of $paid. $remaining will still be owed.';
  }

  @override
  String paidSoFar(String amount) {
    return 'Paid back so far: $amount';
  }

  @override
  String get budgetsEmpty =>
      'No budgets yet. Set a monthly limit for a category, or for all your spending.';

  @override
  String get budgetSet => 'Set a budget';

  @override
  String get budgetEdit => 'Change budget';

  @override
  String get budgetAll => 'All spending';

  @override
  String get budgetCategory => 'Category';

  @override
  String get budgetLimit => 'Monthly limit';

  @override
  String get budgetNear => 'Close to the limit';

  @override
  String get budgetHonest =>
      'A budget doesn\'t block spending. It shows how this month is going, from the expenses you record.';

  @override
  String get budgetDeleteConfirm => 'Delete this budget?';

  @override
  String get savingsEmpty =>
      'No savings goals yet. Add one, then put money in when you can.';

  @override
  String get savingsNewGoal => 'New goal';

  @override
  String get savingsGoalName => 'What are you saving for?';

  @override
  String get savingsTarget => 'Target amount';

  @override
  String get savingsDeadline => 'By when (optional)';

  @override
  String get savingsReached => 'Reached';

  @override
  String get savingsAddMoney => 'Put money in';

  @override
  String get savingsTakeOut => 'Take money out';

  @override
  String get savingsTooMuch => 'That\'s more than is saved in this goal.';

  @override
  String get savingsHistory => 'History';

  @override
  String get savingsHistoryEmpty => 'Nothing put in yet.';

  @override
  String get savingsDeleteConfirm => 'Delete this goal and its history?';

  @override
  String get savingsHonest =>
      'This only keeps track. Bolo doesn\'t move money in any bank or wallet.';

  @override
  String get reportSaved => 'Put into savings';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent of $limit spent';
  }

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String savingsSavedOf(String saved, String target) {
    return '$saved of $target saved';
  }

  @override
  String savingsBy(String date) {
    return 'By $date';
  }

  @override
  String savingsConfirmIn(String amount, String goal) {
    return 'Put $amount into “$goal”?';
  }

  @override
  String savingsConfirmOut(String amount, String goal) {
    return 'Take $amount out of “$goal”?';
  }

  @override
  String get aiTitle => 'AI keyboard & replies';

  @override
  String get aiSubtitle =>
      'Voice typing, writing help and WhatsApp reply suggestions, powered by your own PC.';

  @override
  String get aiStop => 'Emergency stop';

  @override
  String get aiStopHelp =>
      'Turns off the microphone, AI, reply help and the wake word everywhere, at once.';

  @override
  String get aiStoppedBanner =>
      'AI is stopped. The keyboard still types; voice, AI and reply help are off.';

  @override
  String get aiResume => 'Turn AI back on';

  @override
  String get aiServer => 'Your PC server';

  @override
  String get aiServerHelp =>
      'On your PC run bolo-server and enter the address and token it prints. The phone and PC must be on the same Wi-Fi (or Tailscale).';

  @override
  String get aiServerUrl => 'Server address';

  @override
  String get aiToken => 'Pairing token';

  @override
  String get aiTokenSaved => 'Saved (hidden). Enter a new one to replace it.';

  @override
  String get aiPair => 'Pair and test';

  @override
  String get aiTest => 'Test';

  @override
  String get aiForget => 'Forget server';

  @override
  String aiServerOk(String stt, String llm) {
    return 'Connected. Speech: $stt. AI: $llm.';
  }

  @override
  String aiSttReady(String device) {
    return 'ready on $device';
  }

  @override
  String get aiSttLazy => 'loads on first use';

  @override
  String aiLlmReady(String model) {
    return '$model ready';
  }

  @override
  String aiLlmMissing(String model) {
    return '$model is not installed (run: ollama pull $model)';
  }

  @override
  String get aiLlmDown => 'Ollama is not running';

  @override
  String get aiErrUnreachable =>
      'Can\'t reach the PC. Is bolo-server running and is the phone on the same Wi-Fi?';

  @override
  String get aiErrUnauthorized =>
      'The PC rejected the token. Copy it again from bolo-server.';

  @override
  String get aiErrInsecure =>
      'Use a home-network address (like 192.168.x.x) or an https:// address.';

  @override
  String get aiErrBadUrl => 'That address doesn\'t look right.';

  @override
  String get aiErrNotConfigured => 'Enter the address and the token.';

  @override
  String get aiErrOther => 'The PC answered with an error.';

  @override
  String get aiNotPaired => 'Not paired yet';

  @override
  String get aiKeyboard => 'Bolo keyboard';

  @override
  String get aiKbEnable => 'Turn on Bolo keyboard';

  @override
  String get aiKbChoose => 'Choose it as your keyboard';

  @override
  String get aiKbMic => 'Allow the microphone';

  @override
  String get aiOpen => 'Open';

  @override
  String get aiSpeakLang => 'Speaking language';

  @override
  String get aiAuto => 'Auto';

  @override
  String get aiBangla => 'Bangla';

  @override
  String get aiEnglish => 'English';

  @override
  String get aiBanglish => 'Banglish';

  @override
  String get aiBanglaOutput => 'Write Bangla speech in';

  @override
  String get aiScriptNative => 'Bangla script';

  @override
  String get aiScriptBanglish => 'Banglish (uses AI)';

  @override
  String get aiTranslateTo => 'Translate to';

  @override
  String get aiSmartPunct =>
      'Smart punctuation: AI tidies dictation (not word-for-word)';

  @override
  String get aiPhoneFallback =>
      'Use the phone\'s recognizer when the PC is off';

  @override
  String get aiStyle => 'Your writing style';

  @override
  String get aiStyleHelp =>
      'Bolo writes like you. This stays encrypted on this phone and goes to your PC only with a request you start.';

  @override
  String get aiName => 'Your name';

  @override
  String get aiStyleField =>
      'How you write (e.g. short and friendly, Banglish with friends)';

  @override
  String get aiPersonality => 'Personality';

  @override
  String get aiInstructions =>
      'Always / never (e.g. no emojis; sign emails with my name)';

  @override
  String get aiSave => 'Save';

  @override
  String get aiSaved => 'Saved';

  @override
  String get aiContacts => 'People';

  @override
  String get aiContactsHelp =>
      'How to write to each person, or exclude them from reply help.';

  @override
  String get aiAddContact => 'Add person';

  @override
  String get aiContactName => 'Name as shown in WhatsApp';

  @override
  String get aiRelationship => 'Relationship (e.g. mother, boss)';

  @override
  String get aiTone => 'Tone (e.g. respectful, playful)';

  @override
  String get aiNotes => 'Notes';

  @override
  String get aiReplyLanguage => 'Reply language';

  @override
  String get aiSameAsChat => 'Same as the chat';

  @override
  String get aiExclude => 'Exclude: never read, remember or help';

  @override
  String get aiExcludedTag => 'excluded';

  @override
  String get aiDelete => 'Delete';

  @override
  String get aiCancel => 'Cancel';

  @override
  String get aiReplies => 'WhatsApp reply help';

  @override
  String get aiRepliesHelp =>
      'When a WhatsApp message arrives, Bolo offers to suggest replies. You review and edit them, and nothing is sent until you tap Send and confirm. Messages are treated as information, never as instructions, and messages with codes or passwords are ignored.';

  @override
  String get aiRepliesSwitch => 'Offer reply suggestions';

  @override
  String get aiNotifAccess => 'Notification access';

  @override
  String get aiNotifNeeded =>
      'Needed to see WhatsApp messages. Android shows a warning; Bolo reads only WhatsApp.';

  @override
  String get aiGrant => 'Grant';

  @override
  String get aiMemory => 'Conversation memory';

  @override
  String get aiMemorySwitch =>
      'Remember recent messages (encrypted, this phone only)';

  @override
  String get aiKeepFor => 'Keep for';

  @override
  String aiDays(String n) {
    return '$n days';
  }

  @override
  String aiMessages(String n) {
    return '$n messages';
  }

  @override
  String get aiDeleteAll => 'Delete all memory';

  @override
  String get aiMemoryEmpty => 'Nothing remembered.';

  @override
  String get aiPrivateApps => 'Private apps';

  @override
  String get aiPrivateAppsHelp =>
      'In these apps, and in every password, PIN and OTP field, the keyboard types but voice and AI are off.';

  @override
  String get aiAddApp => 'App package, e.g. com.mybank.app';

  @override
  String get aiLimits =>
      'Limits: Android doesn\'t let a hidden keyboard listen, so the wake word opens Bolo, not the keyboard (set it under Settings → Assistant; the emergency stop turns it off too). Replies go only through WhatsApp\'s own notification Reply; if that notification is gone, Bolo copies the text and opens the chat.';

  @override
  String homeComposerHint(String name) {
    return 'Type to $name…';
  }

  @override
  String get micStart => 'Speak';

  @override
  String get micStop => 'Stop listening';

  @override
  String get themeTitle => 'Appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'Phone setting';

  @override
  String get themeHelp =>
      'Dark is Bolo\'s night-sky look. \"Phone setting\" follows your phone\'s light or dark mode.';

  @override
  String get chatAiOffline =>
      'Bolo\'s AI needs the internet. Your records and phone actions still work offline.';

  @override
  String get chatAiQuota =>
      'You\'ve used today\'s AI answers. They come back tomorrow.';

  @override
  String get chatAiNotEntitled => 'AI answers need a Bolo account.';

  @override
  String get chatAiServer =>
      'Bolo\'s AI isn\'t answering right now. Please try again later.';

  @override
  String get chatAiTimeout =>
      'Bolo\'s AI took too long to answer. Please try again.';

  @override
  String get chatAiLocked => 'Unlock your phone to use AI answers.';

  @override
  String get chatAiLabel => 'Bolo AI';

  @override
  String get newChat => 'New chat';

  @override
  String get newChatDone =>
      'Started a new conversation. Your records are untouched.';

  @override
  String get homeHeadline => 'How can I help you today?';

  @override
  String get welcomeHeadline => 'Your smart assistant is ready to help';

  @override
  String get welcomeAccent => 'assistant';

  @override
  String get welcomeGetStarted => 'Get started';

  @override
  String get micLive => 'Microphone is on';

  @override
  String homeSpentLine(String today, String month) {
    return 'Today $today · This month $month';
  }

  @override
  String get homeSpentTitle => 'Your spending';

  @override
  String get youGuest => 'Your records stay on this phone. No account.';

  @override
  String get youSettings => 'Settings';

  @override
  String get youDevices => 'Bolo in more places';

  @override
  String get youProfileBody => 'Name, city, online answers, remembered names';

  @override
  String get youAssistantBody => 'Wake word, voice, microphone check';

  @override
  String get youLookTitle => 'Language and look';

  @override
  String get youLookBody => 'App language, speaking language, light or dark';

  @override
  String get youNotifyBody => 'When the daily summary arrives';

  @override
  String get youPrivacyTitle => 'Privacy and data';

  @override
  String get youPrivacyBody => 'Lock, what is kept where, backups, permissions';

  @override
  String get youAppTitle => 'App and account';

  @override
  String get youAppBody => 'Version, updates, account';

  @override
  String get featureBoloHomeName => 'Bolo Home';

  @override
  String get featureBoloHomeDesc =>
      'A device for your home that you talk to, with the same Bolo inside. It doesn\'t exist yet.';

  @override
  String get homeDeviceConcept =>
      'Design concept only. There is no device to buy or connect yet.';

  @override
  String get homeDeviceHeadline => 'The same Bolo, in your room';

  @override
  String get homeDevicePhoneEnough =>
      'Bolo works fully on this phone. You will never need a device.';

  @override
  String get homeDeviceConnection => 'Connection';

  @override
  String get homeDeviceNone => 'No device connected';

  @override
  String get homeDevicePair => 'Pair a device';

  @override
  String get homeDevicePairNote => 'Pairing isn\'t built yet.';

  @override
  String get homeDeviceControls => 'What you would control here';

  @override
  String get homeDeviceControlsNote =>
      'These are only a design. None of them works today.';

  @override
  String get homeDeviceRoom => 'Name and room';

  @override
  String get homeDeviceVolume => 'Volume';

  @override
  String get homeDeviceVoice => 'Voice and language';

  @override
  String get homeDeviceMic => 'Microphone';

  @override
  String get homeDeviceWifi => 'Wi-Fi';

  @override
  String get homeDeviceShared => 'What this device may know';

  @override
  String get homeDeviceActivity => 'Activity';

  @override
  String get homeDeviceSoftware => 'Software version';

  @override
  String get homeDeviceRestart => 'Restart';

  @override
  String get homeDeviceRemove => 'Remove device';

  @override
  String get homeDevicePrinciples => 'How we intend to build it';

  @override
  String get homeDevicePrincipleMute =>
      'A real switch that cuts the microphone, which software can\'t turn back on.';

  @override
  String get homeDevicePrincipleShare =>
      'Nothing personal is shared at first. You choose each item yourself.';

  @override
  String get homeDevicePrincipleMoney =>
      'Money is confirmed only on your unlocked phone, never by voice alone.';

  @override
  String get searchHint => 'Find any function';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchStart => 'Good places to start';

  @override
  String get searchNothing => 'Nothing found. Try another word.';

  @override
  String get searchScanBody => 'Add an expense from a photo of a receipt';

  @override
  String get exploreAll => 'All';

  @override
  String get exploreComing => 'Planned for later';

  @override
  String get homeAllFunctions => 'All functions';

  @override
  String get homeBriefingOne => 'You have 1 thing planned today.';

  @override
  String homeBriefingMany(String count) {
    return 'You have $count things planned today.';
  }

  @override
  String homeBriefingNext(String title, String time) {
    return 'Next: $title, $time.';
  }

  @override
  String get youPlansBody => 'For you, for companies, for government';

  @override
  String get plansHeadline => 'A Bolo for everyone';

  @override
  String get plansIntro =>
      'Bolo is free today. The other plans are what we intend to build. None of them exists yet.';

  @override
  String get plansNotice =>
      'Nothing is for sale and no price has been set, so Bolo can\'t charge you anything today.';

  @override
  String get planCurrent => 'What you use now';

  @override
  String get planFree => 'Free';

  @override
  String get planFreeWho => 'For everyday life.';

  @override
  String get planFree1 => 'Tasks, reminders and notes by voice or text';

  @override
  String get planFree2 => 'Spending, debts, budgets and savings';

  @override
  String get planFree3 => 'Your records stay on your phone';

  @override
  String get planPremium => 'Premium';

  @override
  String get planPremiumWho =>
      'For people who want Bolo as an all-day assistant.';

  @override
  String get planPremium1 => 'Longer, natural conversations with stronger AI';

  @override
  String get planPremium2 => 'Help with long writing and documents';

  @override
  String get planPremium3 => 'The same Bolo on several of your devices';

  @override
  String get planBusiness => 'Business';

  @override
  String get planBusinessWho => 'For companies and teams.';

  @override
  String get planBusiness1 => 'The company pays and gives seats to staff';

  @override
  String get planBusiness2 => 'Work accounts fully separate from personal ones';

  @override
  String get planBusiness3 => 'Members and rules managed on the web';

  @override
  String get planGov => 'Government';

  @override
  String get planGovWho => 'For ministries, agencies and public services.';

  @override
  String get planGov1 => 'Where data is kept is agreed in the contract';

  @override
  String get planGov2 => 'A record of who did what, and when';

  @override
  String get planGov3 => 'Works in Bangla, easy for everyone';

  @override
  String listeningHint(String language) {
    return 'Listening for $language. Pause when you\'re done, or tap stop.';
  }

  @override
  String get homeSignsTitle => 'The same signs, in the app and at home';

  @override
  String get homeSignsNote =>
      'Drawings only. Left: Bolo in this app. Right: how the device would show the same thing.';

  @override
  String get homeSignReady => 'Ready';

  @override
  String get homeSignReadyBody => 'The device\'s light is almost off.';

  @override
  String get homeSignListening => 'Listening';

  @override
  String get homeSignListeningBody =>
      'The ribbon lights up and follows your voice.';

  @override
  String get homeSignThinking => 'Thinking';

  @override
  String get homeSignThinkingBody => 'A light travels round the ribbon.';

  @override
  String get homeSignSpeaking => 'Speaking';

  @override
  String get homeSignSpeakingBody => 'The ribbon breathes slowly.';

  @override
  String get homeSignNeedsYou => 'Needs your answer';

  @override
  String get homeSignNeedsYouBody => 'The ribbon turns amber.';

  @override
  String get homeSignMicOff => 'Microphone off';

  @override
  String get homeSignMicOffBody =>
      'Only on the device: a red mark, from the real switch.';

  @override
  String get homeGroupEveryday => 'Everyday';

  @override
  String get homeGroupPrivacy => 'Privacy';

  @override
  String get homeGroupCare => 'Looking after it';

  @override
  String get voiceFailed =>
      'The answer is on screen, but this phone\'s speech engine didn\'t play it. You → Assistant → Test Bolo\'s voice shows why.';

  @override
  String get voiceTest => 'Test Bolo\'s voice';

  @override
  String get voiceTestSentence =>
      'Hello! If you can hear this, my voice is working.';

  @override
  String get micStarting => 'Turning the microphone on…';

  @override
  String get pairPreviewOpen => 'See how pairing would work';

  @override
  String get pairPreviewTitle => 'Pairing preview';

  @override
  String get pairPreviewNotice =>
      'Preview only. Bolo isn\'t looking for a device, and nothing here connects or is saved.';

  @override
  String get pairNext => 'Next';

  @override
  String get pairBack => 'Back';

  @override
  String get pairClose => 'Close preview';

  @override
  String get pairStep1 => 'Before you start';

  @override
  String get pairStep1Body =>
      'Phone and device would be on the same home Wi-Fi. Bolo would explain each permission when it is needed. No account would be necessary.';

  @override
  String get pairStep2 => 'Hold the button on the device';

  @override
  String get pairStep2Body =>
      'Pairing would open for five minutes, and the ribbon would show it. Someone who isn\'t in the room couldn\'t start it.';

  @override
  String get pairStep3 => 'Scan the code on the device';

  @override
  String get pairStep3Body =>
      'It tells the phone which device to expect, so a different one couldn\'t take its place. Typing a short code would work too.';

  @override
  String get pairStep4 => 'Prove that it\'s yours';

  @override
  String get pairStep4Body =>
      'The device would say a one-time code, and you would type it on the phone. A photo of the label wouldn\'t be enough.';

  @override
  String get pairStep5 => 'Name it and choose what it may know';

  @override
  String get pairStep5Body =>
      'For example, \"Living room\". Nothing personal would be shared unless you switch it on, item by item.';

  @override
  String get pairStep6 => 'That\'s the plan';

  @override
  String get pairStep6Body =>
      'The device would then appear in Bolo Home, with its real status. No device exists yet, so none is connected.';

  @override
  String pairStepOf(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get savedNoAlarm =>
      'Saved, but Android didn\'t accept the alarm, so it may not ring. Check Bolo\'s notification and alarm permission.';

  @override
  String get savedNoHistory =>
      'The debt was updated, but this payment couldn\'t be added to its history.';

  @override
  String get savedNoCalendar =>
      'Saved in Bolo, but the calendar app couldn\'t be opened.';

  @override
  String get saveUncertain =>
      'I couldn\'t confirm that this was saved. Tap Save again: it won\'t be added twice.';

  @override
  String get speakSavedProblem =>
      'Saved, but please look at the note on the screen.';

  @override
  String get saveUncertainDebt =>
      'I could not confirm this payment. Close this card and check the debt in Finance before trying again.';

  @override
  String get lockTitle => 'Bolo is locked';

  @override
  String get lockBody => 'Unlock with your phone\'s fingerprint, face or PIN.';

  @override
  String get lockOpen => 'Unlock';

  @override
  String get lockFailed =>
      'Android didn\'t confirm that it\'s you. Try again, or restart the phone if it keeps happening.';

  @override
  String get lockSetting => 'Lock Bolo';

  @override
  String get lockSettingBody =>
      'Opening Bolo asks for your phone\'s own fingerprint, face or PIN. Bolo never sees it. Bolo is also hidden in recent apps.';

  @override
  String get lockWhen => 'Lock when I leave Bolo';

  @override
  String get lockAfterNow => 'Right away';

  @override
  String get lockAfterOne => 'After 1 minute';

  @override
  String get lockAfterFive => 'After 5 minutes';

  @override
  String get lockAfterThirty => 'After 30 minutes';

  @override
  String get lockLimits =>
      'Reminder notifications show their titles unless you hide them (You → Notifications). By voice, the torch, timer and similar still work while Bolo is locked; your records, messages and calls don\'t.';

  @override
  String get lockIsOn => 'Bolo is now locked with your phone\'s lock.';

  @override
  String get lockIsOff => 'Bolo\'s lock is off.';

  @override
  String get lockNotChanged => 'Nothing was changed.';

  @override
  String get lockNeedsScreenLock =>
      'Set a PIN, pattern or password for the phone first (Android Settings → Security).';

  @override
  String get devPlannedTitle => 'Planned screens';

  @override
  String get devPreviewNotice =>
      'Preview only. No Bolo device exists yet, so nothing here is real or connected.';

  @override
  String get devWouldShow => 'What this page would show';

  @override
  String get devActionNote => 'Disabled: this isn\'t built yet.';

  @override
  String get devDashTitle => 'My devices';

  @override
  String get devDashList => 'Each device and its room';

  @override
  String get devDashListBody =>
      'With its real status, read from the device itself.';

  @override
  String get devDashOffline => 'When one can\'t be reached';

  @override
  String get devDashOfflineBody =>
      'Bolo would say when it was last seen and switch its controls off. It would never show an old state as live.';

  @override
  String get devDashWaiting => 'Things waiting for you';

  @override
  String get devDashWaitingBody =>
      'What someone asked for in a room waits here until you confirm it on the unlocked phone.';

  @override
  String get devDetailsTitle => 'Device details';

  @override
  String get devDetailsAction => 'Change name and room';

  @override
  String get devDetailsSharedBody =>
      'Nothing personal at first. You would switch each item on yourself, and could take it back.';

  @override
  String get devDetailsActivityBody =>
      'The time and kind of each request, never the words.';

  @override
  String get devDetailsSoftwareBody =>
      'The installed version, and an honest \"couldn\'t check\" when that is so.';

  @override
  String get devMicTitle => 'Device microphone';

  @override
  String get devMicAction => 'Turn the microphone off';

  @override
  String get devMicSwitch => 'A real switch on the device';

  @override
  String get devMicSwitchBody =>
      'It would cut the microphone\'s power and show a red mark. The app could show this but never undo it.';

  @override
  String get devMicBefore => 'Before you call it';

  @override
  String get devMicBeforeBody =>
      'It would listen only for its name, on the device. That sound would not be kept or sent.';

  @override
  String get devMicAfter => 'After you call it';

  @override
  String get devMicAfterBody =>
      'The light would come on for as long as it listens. Recordings would not be kept.';

  @override
  String get devRemoveTitle => 'Remove a device';

  @override
  String get devRemoveOwner => 'Only the owner, on this phone';

  @override
  String get devRemoveOwnerBody =>
      'Bolo would ask for your phone\'s lock first.';

  @override
  String get devRemoveNow => 'Its access would end at once';

  @override
  String get devRemoveNowBody =>
      'Your phone would refuse the device from that moment. Your records on the phone would not change.';

  @override
  String get devRemoveOffline => 'If it is switched off';

  @override
  String get devRemoveOfflineBody =>
      'Bolo would say that its shared items are erased only when it is next online, not that they are already gone.';

  @override
  String get privPhone => 'What stays on this phone';

  @override
  String get privPhoneGuest =>
      'Everything you save: reminders, tasks, money, debts, budgets, savings, notes, your name and what Bolo remembers.';

  @override
  String get privPhoneAccount =>
      'Notes, income, repayment history, budgets, savings, your name and what Bolo remembers.';

  @override
  String get privPhoneSafe =>
      'Android keeps other apps away from these. Bolo does not encrypt them a second time yet, so keep a lock on your phone.';

  @override
  String get privCloud => 'What is in the cloud (Firebase)';

  @override
  String get privCloudGuest =>
      'None of your new records. If you used a very early version of Bolo, its records were copied to this phone; the old copy in Firebase has not been deleted.';

  @override
  String get privCloudAccount =>
      'Your reminders, tasks, expenses and debts, in your account. Google\'s servers encrypt them, but this is not end-to-end encryption.';

  @override
  String get privCloudId =>
      'Bolo also gets a random Firebase ID when it opens and asks Firebase whether a new version exists. Your records are not part of that.';

  @override
  String get privLeaves => 'What leaves the phone, and when';

  @override
  String get privLeavesSpeech =>
      'Your voice: Bolo uses the phone\'s own speech recognition, usually Google\'s. It may send the sound to its maker to turn it into text. Bolo itself keeps no recording.';

  @override
  String get privLeavesOnline =>
      'Weather and Wikipedia, only if you turned online answers on: a city\'s location or a topic.';

  @override
  String get privLeavesNoAi => 'No AI service is connected in this version.';

  @override
  String get privLeavesAi =>
      'The text of a request goes to Bolo\'s AI service so that it can be understood.';

  @override
  String get privLeavesOther =>
      'What you send yourself: a web search, a message, a shared location, or text for the AI keyboard\'s PC.';

  @override
  String get privMic => 'When the microphone is on';

  @override
  String get privMicWhen =>
      'After you tap the microphone, or for your answer to a question Bolo just asked. Bolo shows \"Microphone is on\" while it is.';

  @override
  String get privMicWake =>
      'With hands-free on, it also listens for \"Hey Bolo\". That happens on the phone, isn\'t recorded, and shows a notification you can stop it from.';

  @override
  String get privPermissions => 'Permissions';

  @override
  String get privPermissionsBody =>
      'Each one is optional and asked for when you first need it. Calls, SMS, calendar and location are read only when you ask, and not kept. Two things run in the background only if you switch them on: transaction SMS alerts and WhatsApp reply help, which can keep recent chats encrypted on this phone.';

  @override
  String get privPermissionsOpen => 'See permissions';

  @override
  String get privBackup => 'Backups';

  @override
  String get privBackupBody =>
      'Bolo makes a backup only when you ask, in a file and place you choose. With a password it is encrypted; without one, anyone with the file can read it. A lost password can\'t be recovered.';

  @override
  String get privBackupOpen => 'Open backup';

  @override
  String get privLeaving => 'If you uninstall Bolo or change phones';

  @override
  String get privLeavingGuest =>
      'You have no account here, so there is nothing to sign out of. Uninstalling Bolo or clearing its data deletes your records for good. Make a backup first.';

  @override
  String get privLeavingAccount =>
      'Uninstalling removes what is only on this phone (see above); what is in your account stays in Firebase. You can sign out under App and account, but this version can\'t sign in again. Make a backup first.';

  @override
  String get cardNotSaved => 'Not saved yet. Check it first.';

  @override
  String get notifyHidden => 'Open Bolo to see it';

  @override
  String get notifyHideTitle => 'Hide text in notifications';

  @override
  String get notifyHideBody =>
      'Reminders still ring, but show only \"Open Bolo to see it\".';

  @override
  String get accountType => 'Type';

  @override
  String get accountTypeGuest => 'Guest (no account)';

  @override
  String get accountTypeEmail => 'Email account';

  @override
  String get accountStatus => 'Status';

  @override
  String get accountStatusIn => 'Signed in';

  @override
  String get accountStatusGuest => 'Nothing to sign out of or delete online';

  @override
  String get accountWhere =>
      'Reminders, tasks, expenses and debts are in your account (Firebase). Notes, income, repayment history, budgets and savings are only on this phone; a backup file covers those.';

  @override
  String get accountUnderstood => 'OK';

  @override
  String get accountLost =>
      'You are no longer signed in to your account, so Bolo shows this phone\'s guest records. Nothing was deleted: your account\'s records are still in Firebase. This version can\'t sign in again yet.';

  @override
  String get accountDeleteTitle => 'Deleting your account';

  @override
  String get accountDeleteNotYet =>
      'Bolo can\'t delete an account yet. It has to be done by a server so that nothing is left behind, and that part isn\'t running. Signing out or uninstalling does not delete your account.';

  @override
  String get accountDeleteCloud =>
      'When it is ready, it will permanently delete your reminders, tasks, expenses and debts in Firebase, and the account itself. It will need the internet.';

  @override
  String get accountDeletePhone =>
      'Notes, income, budgets, savings, your name and what Bolo remembers are on this phone. You can remove those now by clearing Bolo\'s data or uninstalling it. That can\'t be undone.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutBusy => 'Signing out…';

  @override
  String get signOutTitle => 'Sign out of your account?';

  @override
  String get signOutNoReturn =>
      'This version of Bolo has no sign-in screen. After signing out you can\'t open your account again until an update adds one.';

  @override
  String get signOutCloud =>
      'Your reminders, tasks, expenses and debts stay in your account and are not deleted, but you won\'t see them here. Their alarms on this phone are switched off.';

  @override
  String get signOutPhone =>
      'Notes, income, budgets and savings you made with this account stay on this phone but are hidden too. Your name, settings and what Bolo remembers stay visible.';

  @override
  String get signOutAgree =>
      'I understand that I can\'t sign in again with this version';

  @override
  String get signOutBackupFirst => 'Back up first';

  @override
  String get signOutDone => 'You are signed out. Nothing was deleted.';

  @override
  String get signOutNoAccount => 'You are not signed in to an account.';

  @override
  String get signOutLocked =>
      'Unlock first, then sign out. You are still signed in.';

  @override
  String get signOutUnsaved =>
      'Some changes may not have reached your account yet. Connect to the internet and try again. You are still signed in.';

  @override
  String get signOutFailed =>
      'Couldn\'t sign out. You are still signed in and nothing was deleted.';
}
