import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Bolo'**
  String get appTitle;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get greetingNight;

  /// No description provided for @tapToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Tap {name} and speak'**
  String tapToSpeak(String name);

  /// No description provided for @orbLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice input. Double tap to start or stop listening.'**
  String get orbLabel;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get listening;

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Understanding…'**
  String get thinking;

  /// No description provided for @typeInstead.
  ///
  /// In en, this message translates to:
  /// **'Type instead'**
  String get typeInstead;

  /// No description provided for @inputHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Remind me to pay rent tomorrow at 10 am'**
  String get inputHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @micUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition isn\'t available. You can type instead.'**
  String get micUnavailable;

  /// No description provided for @heardNothing.
  ///
  /// In en, this message translates to:
  /// **'I didn\'t hear anything. Try again?'**
  String get heardNothing;

  /// No description provided for @offlineSaved.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Saved to Inbox, so you can process it later.'**
  String get offlineSaved;

  /// No description provided for @quotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Today\'s voice-command limit is used up. You can still add things by hand.'**
  String get quotaExceeded;

  /// No description provided for @notUnderstood.
  ///
  /// In en, this message translates to:
  /// **'I didn\'t quite get that. Pick a type below.'**
  String get notUnderstood;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get serverError;

  /// No description provided for @tooLong.
  ///
  /// In en, this message translates to:
  /// **'That\'s too long (max 500 characters).'**
  String get tooLong;

  /// No description provided for @notSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not connected yet. Check the internet and try again.'**
  String get notSignedIn;

  /// No description provided for @heard.
  ///
  /// In en, this message translates to:
  /// **'Heard'**
  String get heard;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get navMoney;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @intentReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get intentReminder;

  /// No description provided for @intentTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get intentTask;

  /// No description provided for @intentExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get intentExpense;

  /// No description provided for @intentReceivable.
  ///
  /// In en, this message translates to:
  /// **'They owe me'**
  String get intentReceivable;

  /// No description provided for @intentPayable.
  ///
  /// In en, this message translates to:
  /// **'I owe them'**
  String get intentPayable;

  /// No description provided for @intentSettle.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get intentSettle;

  /// No description provided for @intentSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get intentSummary;

  /// No description provided for @intentUnknown.
  ///
  /// In en, this message translates to:
  /// **'Choose a type'**
  String get intentUnknown;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get fieldTitle;

  /// No description provided for @fieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fieldNote;

  /// No description provided for @fieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (৳)'**
  String get fieldAmount;

  /// No description provided for @fieldPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get fieldPerson;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get fieldTime;

  /// No description provided for @fieldRemindBefore.
  ///
  /// In en, this message translates to:
  /// **'Remind me one day before'**
  String get fieldRemindBefore;

  /// No description provided for @fieldRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get fieldRepeat;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatNone;

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get repeatWeekly;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDate;

  /// No description provided for @pickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick time'**
  String get pickTime;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @financialNote.
  ///
  /// In en, this message translates to:
  /// **'Money record: nothing is saved until you tap Confirm.'**
  String get financialNote;

  /// No description provided for @largeAmountTitle.
  ///
  /// In en, this message translates to:
  /// **'Large amount'**
  String get largeAmountTitle;

  /// No description provided for @largeAmountBody.
  ///
  /// In en, this message translates to:
  /// **'{amount}: are you sure this is correct?'**
  String largeAmountBody(String amount);

  /// No description provided for @ambiguityAmPm.
  ///
  /// In en, this message translates to:
  /// **'Morning or evening? Please check the time.'**
  String get ambiguityAmPm;

  /// No description provided for @ambiguityRelativeDay.
  ///
  /// In en, this message translates to:
  /// **'Which day did you mean? Please check.'**
  String get ambiguityRelativeDay;

  /// No description provided for @ambiguityRelativeWeek.
  ///
  /// In en, this message translates to:
  /// **'This week or next week? Please check.'**
  String get ambiguityRelativeWeek;

  /// No description provided for @ambiguityMissingDate.
  ///
  /// In en, this message translates to:
  /// **'Please pick a date.'**
  String get ambiguityMissingDate;

  /// No description provided for @problemMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add what this is about'**
  String get problemMissingTitle;

  /// No description provided for @problemMissingAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get problemMissingAmount;

  /// No description provided for @problemMissingPerson.
  ///
  /// In en, this message translates to:
  /// **'Enter the person\'s name'**
  String get problemMissingPerson;

  /// No description provided for @problemMissingDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date and time'**
  String get problemMissingDate;

  /// No description provided for @problemTimeInPast.
  ///
  /// In en, this message translates to:
  /// **'This time has already passed'**
  String get problemTimeInPast;

  /// No description provided for @pickEntryToSettle.
  ///
  /// In en, this message translates to:
  /// **'Which entry was settled?'**
  String get pickEntryToSettle;

  /// No description provided for @noOpenEntries.
  ///
  /// In en, this message translates to:
  /// **'No open entries for this person.'**
  String get noOpenEntries;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get catBills;

  /// No description provided for @catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// No description provided for @catHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catHealth;

  /// No description provided for @catEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get catEducation;

  /// No description provided for @catMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile recharge'**
  String get catMobile;

  /// No description provided for @catFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get catFamily;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// No description provided for @spentToday.
  ///
  /// In en, this message translates to:
  /// **'Spent today'**
  String get spentToday;

  /// No description provided for @spentMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get spentMonth;

  /// No description provided for @toReceive.
  ///
  /// In en, this message translates to:
  /// **'To receive'**
  String get toReceive;

  /// No description provided for @toPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get toPay;

  /// No description provided for @remindersToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s reminders'**
  String get remindersToday;

  /// No description provided for @dueTasks.
  ///
  /// In en, this message translates to:
  /// **'Due & overdue'**
  String get dueTasks;

  /// No description provided for @nothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing for today yet. Tap {name} and tell me something.'**
  String nothingToday(String name);

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTitle;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No open tasks'**
  String get noTasks;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminders'**
  String get noReminders;

  /// No description provided for @addManually.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addManually;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @expensesTitle.
  ///
  /// In en, this message translates to:
  /// **'This month\'s spending'**
  String get expensesTitle;

  /// No description provided for @ledgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Owed & owing'**
  String get ledgerTitle;

  /// No description provided for @settle.
  ///
  /// In en, this message translates to:
  /// **'Mark settled'**
  String get settle;

  /// No description provided for @settleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark {person} · {amount} as settled?'**
  String settleConfirm(String person, String amount);

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No spending recorded this month'**
  String get noExpenses;

  /// No description provided for @noLedger.
  ///
  /// In en, this message translates to:
  /// **'No one owes anyone. Nice!'**
  String get noLedger;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get language;

  /// No description provided for @speechLanguage.
  ///
  /// In en, this message translates to:
  /// **'Speaking language'**
  String get speechLanguage;

  /// No description provided for @summaryTime.
  ///
  /// In en, this message translates to:
  /// **'Daily summary notification'**
  String get summaryTime;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @anonymousWarning.
  ///
  /// In en, this message translates to:
  /// **'Your account isn\'t secured yet. If you uninstall the app, your data will be lost.'**
  String get anonymousWarning;

  /// No description provided for @secureAccount.
  ///
  /// In en, this message translates to:
  /// **'Secure with email'**
  String get secureAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password (min 6 characters)'**
  String get password;

  /// No description provided for @accountSecured.
  ///
  /// In en, this message translates to:
  /// **'Secured: {email}'**
  String accountSecured(String email);

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo never records audio. The text of what you say is sent to an AI service only to understand it, and is not stored. Your records are visible only to you.'**
  String get privacyBody;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inbox;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting'**
  String get inboxEmpty;

  /// No description provided for @process.
  ///
  /// In en, this message translates to:
  /// **'Process'**
  String get process;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Turn on the internet and try again.'**
  String get signInFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @summaryNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s summary'**
  String get summaryNotificationTitle;

  /// No description provided for @summaryNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{tasks} tasks left · spent {spent}'**
  String summaryNotificationBody(String tasks, String spent);

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications so reminders can reach you.'**
  String get notificationsOff;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @speakExpense.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {category}. Shall I save it?'**
  String speakExpense(String amount, String category);

  /// No description provided for @speakReminder.
  ///
  /// In en, this message translates to:
  /// **'I\'ll remind you {when}: {title}. Okay?'**
  String speakReminder(String when, String title);

  /// No description provided for @speakTask.
  ///
  /// In en, this message translates to:
  /// **'New task: {title}. Shall I save it?'**
  String speakTask(String title);

  /// No description provided for @speakReceivable.
  ///
  /// In en, this message translates to:
  /// **'{person} will give you {amount}. Please confirm.'**
  String speakReceivable(String person, String amount);

  /// No description provided for @speakPayable.
  ///
  /// In en, this message translates to:
  /// **'You will give {person} {amount}. Please confirm.'**
  String speakPayable(String person, String amount);

  /// No description provided for @speakSettle.
  ///
  /// In en, this message translates to:
  /// **'Which of {person}\'s entries was settled?'**
  String speakSettle(String person);

  /// No description provided for @speakUnknown.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I didn\'t understand. Please choose a type.'**
  String get speakUnknown;

  /// No description provided for @speakSaved.
  ///
  /// In en, this message translates to:
  /// **'Done, saved!'**
  String get speakSaved;

  /// No description provided for @voiceReplies.
  ///
  /// In en, this message translates to:
  /// **'Voice replies (Bolo talks back)'**
  String get voiceReplies;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No voice for this language is installed on this phone. Install it from Settings → Text-to-speech.'**
  String get voiceUnavailable;

  /// No description provided for @pickContact.
  ///
  /// In en, this message translates to:
  /// **'Choose from contacts'**
  String get pickContact;

  /// No description provided for @addToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Also add to phone calendar'**
  String get addToCalendar;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get scanReceipt;

  /// No description provided for @scanNoText.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read any text. Try again with better light, or enter it by hand.'**
  String get scanNoText;

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scanning didn\'t work on this phone. Please enter it by hand.'**
  String get scanFailed;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Read on your phone; the photo is deleted right away. Please check the amount.'**
  String get scanHint;

  /// No description provided for @devicePowers.
  ///
  /// In en, this message translates to:
  /// **'Device features'**
  String get devicePowers;

  /// No description provided for @devicePowersBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo only uses what you ask for. Phone actions (flashlight, volume, alarms, timers, battery, directions…) are understood on the phone itself and never sent anywhere. Contacts are searched on the phone; calls, SMS, WhatsApp and email always ask you first, and messages are only prepared: you tap Send in that app. Money transfers, passwords and OTPs are never handled. The only background access is the optional \"Bolo\" listener, which runs on the phone and shows a notification while it is on.'**
  String get devicePowersBody;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateTitle;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo {version} is ready. Your data stays safe in your account.'**
  String updateBody(String version);

  /// No description provided for @updateMandatoryBody.
  ///
  /// In en, this message translates to:
  /// **'This update is required to keep using Bolo.'**
  String get updateMandatoryBody;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateHowTo.
  ///
  /// In en, this message translates to:
  /// **'The new version downloads in your browser. Open it and tap Install (allow \"Install unknown apps\" if Android asks).'**
  String get updateHowTo;

  /// No description provided for @updateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the download link.'**
  String get updateOpenFailed;

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version.'**
  String get upToDate;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @offlineParserNote.
  ///
  /// In en, this message translates to:
  /// **'Understood on your phone (AI not connected). Please check the details.'**
  String get offlineParserNote;

  /// No description provided for @nothingPlannedToday.
  ///
  /// In en, this message translates to:
  /// **'No reminders or tasks today.'**
  String get nothingPlannedToday;

  /// No description provided for @exactAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Ring reminders on time?'**
  String get exactAlarmTitle;

  /// No description provided for @exactAlarmBody.
  ///
  /// In en, this message translates to:
  /// **'Android may delay reminders by a few minutes. On the next screen, turn on \"Allow setting alarms and reminders\" for Bolo so they ring exactly on time.'**
  String get exactAlarmBody;

  /// No description provided for @exactAlarmOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get exactAlarmOpen;

  /// No description provided for @intentCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get intentCall;

  /// No description provided for @intentPlay.
  ///
  /// In en, this message translates to:
  /// **'Play music'**
  String get intentPlay;

  /// No description provided for @intentOpen.
  ///
  /// In en, this message translates to:
  /// **'Open app'**
  String get intentOpen;

  /// No description provided for @speakCall.
  ///
  /// In en, this message translates to:
  /// **'Calling {name}.'**
  String speakCall(String name);

  /// No description provided for @speakPlay.
  ///
  /// In en, this message translates to:
  /// **'Playing {query}.'**
  String speakPlay(String query);

  /// No description provided for @speakOpen.
  ///
  /// In en, this message translates to:
  /// **'Opening {app}.'**
  String speakOpen(String app);

  /// No description provided for @wakeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Yes? What can I do for you?'**
  String get wakeGreeting;

  /// No description provided for @needUnlock.
  ///
  /// In en, this message translates to:
  /// **'Please unlock your phone first.'**
  String get needUnlock;

  /// No description provided for @appNotFound.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t find an app called \"{app}\".'**
  String appNotFound(String app);

  /// No description provided for @playFailed.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t find a music app or YouTube on this phone.'**
  String get playFailed;

  /// No description provided for @callWho.
  ///
  /// In en, this message translates to:
  /// **'Who should I call?'**
  String get callWho;

  /// No description provided for @callButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callButton;

  /// No description provided for @callNoMatch.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t find \"{name}\" in your contacts.'**
  String callNoMatch(String name);

  /// No description provided for @callTypeNumber.
  ///
  /// In en, this message translates to:
  /// **'Or type a number'**
  String get callTypeNumber;

  /// No description provided for @contactsPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'To find people by name, allow Bolo to read your contacts. Or pick one below.'**
  String get contactsPermissionNeeded;

  /// No description provided for @callConfirmQuestion.
  ///
  /// In en, this message translates to:
  /// **'Shall I call {name}?'**
  String callConfirmQuestion(String name);

  /// No description provided for @callDialerNote.
  ///
  /// In en, this message translates to:
  /// **'Calling isn\'t allowed, so the dialer opened with the number.'**
  String get callDialerNote;

  /// No description provided for @lockedHint.
  ///
  /// In en, this message translates to:
  /// **'Your phone is locked: Bolo is only listening. Your data stays hidden until you unlock.'**
  String get lockedHint;

  /// No description provided for @assistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantTitle;

  /// No description provided for @assistantName.
  ///
  /// In en, this message translates to:
  /// **'Assistant\'s name'**
  String get assistantName;

  /// No description provided for @assistantNameHint.
  ///
  /// In en, this message translates to:
  /// **'Call it by this name. English letters, e.g. Bolo, Robi, Mina.'**
  String get assistantNameHint;

  /// No description provided for @assistantNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 2–20 English letters.'**
  String get assistantNameInvalid;

  /// No description provided for @assistantNameUnknown.
  ///
  /// In en, this message translates to:
  /// **'The offline listener doesn\'t know this word, so it couldn\'t hear it. Try another name (e.g. Bolo, Robi, Mina, Jarvis).'**
  String get assistantNameUnknown;

  /// No description provided for @handsFree.
  ///
  /// In en, this message translates to:
  /// **'Answer when I say \"{name}\"'**
  String handsFree(String name);

  /// No description provided for @handsFreeBody.
  ///
  /// In en, this message translates to:
  /// **'Say \"{name}\" even when the screen is off or locked. Listening happens on this phone; nothing is recorded or sent.'**
  String handsFreeBody(String name);

  /// No description provided for @sensitivity.
  ///
  /// In en, this message translates to:
  /// **'How easily it hears its name'**
  String get sensitivity;

  /// No description provided for @sensLow.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get sensLow;

  /// No description provided for @sensNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get sensNormal;

  /// No description provided for @sensHigh.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get sensHigh;

  /// No description provided for @allowLockScreen.
  ///
  /// In en, this message translates to:
  /// **'Appear on the lock screen'**
  String get allowLockScreen;

  /// No description provided for @allowOverApps.
  ///
  /// In en, this message translates to:
  /// **'Appear over other apps'**
  String get allowOverApps;

  /// No description provided for @allowButton.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allowButton;

  /// No description provided for @allowedLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get allowedLabel;

  /// No description provided for @handsFreeLimits.
  ///
  /// In en, this message translates to:
  /// **'Works while the phone is on (screen off or locked is fine), not when it is switched off. Uses a little more battery and shows a permanent notification. After restarting the phone, open Bolo once.'**
  String get handsFreeLimits;

  /// No description provided for @assistantCanDo.
  ///
  /// In en, this message translates to:
  /// **'Try: \"{name}, call Ammu\", \"torch jalao\", \"alarm at 6 am\", \"message Ammu on WhatsApp\", \"battery koto?\", \"10 minute er timer\", \"open YouTube\".'**
  String assistantCanDo(String name);

  /// No description provided for @micPermission.
  ///
  /// In en, this message translates to:
  /// **'Bolo needs microphone permission. Turn it on in Settings › Apps › Bolo › Permissions.'**
  String get micPermission;

  /// No description provided for @micBusy.
  ///
  /// In en, this message translates to:
  /// **'The microphone is busy or silent. Close other apps using the mic (or disconnect Bluetooth) and try again.'**
  String get micBusy;

  /// No description provided for @speechLanguageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s speech recognizer can\'t understand this language. Install or update Google\'s speech service, or change the speech language in Settings.'**
  String get speechLanguageUnavailable;

  /// No description provided for @speechNetwork.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition needs the internet on this phone. Check your connection, or type instead.'**
  String get speechNetwork;

  /// No description provided for @speechServiceError.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s speech service had a problem. Please try again.'**
  String get speechServiceError;

  /// No description provided for @notRecognized.
  ///
  /// In en, this message translates to:
  /// **'I heard you but couldn\'t make out the words. Please try again.'**
  String get notRecognized;

  /// No description provided for @voiceCheck.
  ///
  /// In en, this message translates to:
  /// **'Voice check'**
  String get voiceCheck;

  /// No description provided for @voiceCheckHint.
  ///
  /// In en, this message translates to:
  /// **'If voice input doesn\'t work on this phone, run this and send the report to the Bolo team. It has no recordings or personal data.'**
  String get voiceCheckHint;

  /// No description provided for @voiceCheckRun.
  ///
  /// In en, this message translates to:
  /// **'Run voice check'**
  String get voiceCheckRun;

  /// No description provided for @voiceCheckCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get voiceCheckCopy;

  /// No description provided for @voiceCheckCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied'**
  String get voiceCheckCopied;

  /// No description provided for @guestLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Your data is saved only on this phone. If you uninstall the app or clear its data, it can\'t be recovered. Backup and sync with an account are coming in a later update.'**
  String get guestLocalOnly;

  /// No description provided for @migrationRunning.
  ///
  /// In en, this message translates to:
  /// **'Moving your data onto this phone…'**
  String get migrationRunning;

  /// No description provided for @migrationDone.
  ///
  /// In en, this message translates to:
  /// **'Your data is on this phone: {count} items moved.'**
  String migrationDone(String count);

  /// No description provided for @migrationCacheOnly.
  ///
  /// In en, this message translates to:
  /// **'Some items will finish moving when you\'re online.'**
  String get migrationCacheOnly;

  /// No description provided for @migrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish moving your earlier data. Bolo will try again; nothing was deleted.'**
  String get migrationFailed;

  /// No description provided for @dbOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Bolo couldn\'t open its data on this phone. Nothing was deleted. Please close the app and open it again.'**
  String get dbOpenFailed;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @contactWhich.
  ///
  /// In en, this message translates to:
  /// **'Which contact?'**
  String get contactWhich;

  /// No description provided for @contactNoMatch.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t find \"{name}\". Pick a contact or type it below.'**
  String contactNoMatch(String name);

  /// No description provided for @typeEmail.
  ///
  /// In en, this message translates to:
  /// **'Or type an email address'**
  String get typeEmail;

  /// No description provided for @skipEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Continue without an address'**
  String get skipEmailAddress;

  /// No description provided for @rememberChoice.
  ///
  /// In en, this message translates to:
  /// **'Remember: \"{alias}\" means this contact'**
  String rememberChoice(String alias);

  /// No description provided for @emailDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Email draft'**
  String get emailDraftTitle;

  /// No description provided for @emailDraftNote.
  ///
  /// In en, this message translates to:
  /// **'Bolo wrote this draft on your phone (no AI). Check it: it opens in your email app, and nothing is sent until you tap Send there.'**
  String get emailDraftNote;

  /// No description provided for @emailTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get emailTo;

  /// No description provided for @emailSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get emailSubject;

  /// No description provided for @emailBody.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get emailBody;

  /// No description provided for @openInEmailApp.
  ///
  /// In en, this message translates to:
  /// **'Open in email app'**
  String get openInEmailApp;

  /// No description provided for @sayYesOrNo.
  ///
  /// In en, this message translates to:
  /// **'Listening… say yes or no'**
  String get sayYesOrNo;

  /// No description provided for @memoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memoryTitle;

  /// No description provided for @memoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing remembered yet. Say \"when I say Mom, I mean…\" to teach Bolo who someone is.'**
  String get memoryEmpty;

  /// No description provided for @memoryHint.
  ///
  /// In en, this message translates to:
  /// **'Stored only on this phone. Bolo uses it to find the right contact.'**
  String get memoryHint;

  /// No description provided for @memoryForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get memoryForget;

  /// No description provided for @memoryClear.
  ///
  /// In en, this message translates to:
  /// **'Forget everything'**
  String get memoryClear;

  /// No description provided for @defaultAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Default assistant'**
  String get defaultAssistantTitle;

  /// No description provided for @defaultAssistantOn.
  ///
  /// In en, this message translates to:
  /// **'Bolo is this phone\'s assistant: long-press Home (or use the assistant gesture) to open it.'**
  String get defaultAssistantOn;

  /// No description provided for @defaultAssistantOff.
  ///
  /// In en, this message translates to:
  /// **'Make Bolo open when you long-press Home or use the assistant gesture.'**
  String get defaultAssistantOff;

  /// No description provided for @defaultAssistantSet.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get defaultAssistantSet;

  /// No description provided for @speechLanguageChip.
  ///
  /// In en, this message translates to:
  /// **'Speaking: {language}'**
  String speechLanguageChip(String language);

  /// No description provided for @speechLanguageChipHint.
  ///
  /// In en, this message translates to:
  /// **'The language Bolo listens for. Tap to switch. The app\'s language is separate (top right).'**
  String get speechLanguageChipHint;

  /// No description provided for @speechLanguageHelp.
  ///
  /// In en, this message translates to:
  /// **'The language you speak to Bolo. It can differ from the app language: for example an English app while you speak Bangla.'**
  String get speechLanguageHelp;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @editTranscript.
  ///
  /// In en, this message translates to:
  /// **'Correct what I heard'**
  String get editTranscript;

  /// No description provided for @correctByVoice.
  ///
  /// In en, this message translates to:
  /// **'Correct by voice'**
  String get correctByVoice;

  /// No description provided for @correctionNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t catch the change. You can edit it on the card.'**
  String get correctionNotUnderstood;

  /// No description provided for @intentLedger.
  ///
  /// In en, this message translates to:
  /// **'Who owes whom?'**
  String get intentLedger;

  /// No description provided for @problemMissingDirection.
  ///
  /// In en, this message translates to:
  /// **'Choose who owes whom.'**
  String get problemMissingDirection;

  /// No description provided for @whoOwesPrompt.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t tell who owes whom, so I didn\'t guess. Please choose below.'**
  String get whoOwesPrompt;

  /// No description provided for @speakWhoOwes.
  ///
  /// In en, this message translates to:
  /// **'{amount} with {person}: who owes whom? Please choose on the card.'**
  String speakWhoOwes(String person, String amount);

  /// No description provided for @ledgerTheyOweYou.
  ///
  /// In en, this message translates to:
  /// **'{person} owes you'**
  String ledgerTheyOweYou(String person);

  /// No description provided for @ledgerYouOweThem.
  ///
  /// In en, this message translates to:
  /// **'You owe {person}'**
  String ledgerYouOweThem(String person);

  /// No description provided for @partialRepaymentUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This is less than the entry. Bolo can\'t record part-payments yet, and settling would mark the whole entry as paid, so it can\'t be saved here. Settle it when it is fully repaid.'**
  String get partialRepaymentUnsupported;

  /// No description provided for @moneySome.
  ///
  /// In en, this message translates to:
  /// **'some money'**
  String get moneySome;

  /// No description provided for @languageOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your languages'**
  String get languageOnboardingTitle;

  /// No description provided for @languageOnboardingBody.
  ///
  /// In en, this message translates to:
  /// **'The app and the language you speak to Bolo can be different, for example English menus while you speak Bangla. You can change both later in Settings.'**
  String get languageOnboardingBody;

  /// No description provided for @languageOnboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get languageOnboardingContinue;

  /// No description provided for @aiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI keyboard & replies'**
  String get aiTitle;

  /// No description provided for @aiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Voice typing, writing help and WhatsApp reply suggestions, powered by your own PC.'**
  String get aiSubtitle;

  /// No description provided for @aiStop.
  ///
  /// In en, this message translates to:
  /// **'Emergency stop'**
  String get aiStop;

  /// No description provided for @aiStopHelp.
  ///
  /// In en, this message translates to:
  /// **'Turns off the microphone, AI, reply help and the wake word everywhere, at once.'**
  String get aiStopHelp;

  /// No description provided for @aiStoppedBanner.
  ///
  /// In en, this message translates to:
  /// **'AI is stopped. The keyboard still types; voice, AI and reply help are off.'**
  String get aiStoppedBanner;

  /// No description provided for @aiResume.
  ///
  /// In en, this message translates to:
  /// **'Turn AI back on'**
  String get aiResume;

  /// No description provided for @aiServer.
  ///
  /// In en, this message translates to:
  /// **'Your PC server'**
  String get aiServer;

  /// No description provided for @aiServerHelp.
  ///
  /// In en, this message translates to:
  /// **'On your PC run bolo-server and enter the address and token it prints. The phone and PC must be on the same Wi-Fi (or Tailscale).'**
  String get aiServerHelp;

  /// No description provided for @aiServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get aiServerUrl;

  /// No description provided for @aiToken.
  ///
  /// In en, this message translates to:
  /// **'Pairing token'**
  String get aiToken;

  /// No description provided for @aiTokenSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved (hidden). Enter a new one to replace it.'**
  String get aiTokenSaved;

  /// No description provided for @aiPair.
  ///
  /// In en, this message translates to:
  /// **'Pair and test'**
  String get aiPair;

  /// No description provided for @aiTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get aiTest;

  /// No description provided for @aiForget.
  ///
  /// In en, this message translates to:
  /// **'Forget server'**
  String get aiForget;

  /// No description provided for @aiServerOk.
  ///
  /// In en, this message translates to:
  /// **'Connected. Speech: {stt}. AI: {llm}.'**
  String aiServerOk(String stt, String llm);

  /// No description provided for @aiSttReady.
  ///
  /// In en, this message translates to:
  /// **'ready on {device}'**
  String aiSttReady(String device);

  /// No description provided for @aiSttLazy.
  ///
  /// In en, this message translates to:
  /// **'loads on first use'**
  String get aiSttLazy;

  /// No description provided for @aiLlmReady.
  ///
  /// In en, this message translates to:
  /// **'{model} ready'**
  String aiLlmReady(String model);

  /// No description provided for @aiLlmMissing.
  ///
  /// In en, this message translates to:
  /// **'{model} is not installed (run: ollama pull {model})'**
  String aiLlmMissing(String model);

  /// No description provided for @aiLlmDown.
  ///
  /// In en, this message translates to:
  /// **'Ollama is not running'**
  String get aiLlmDown;

  /// No description provided for @aiErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the PC. Is bolo-server running and is the phone on the same Wi-Fi?'**
  String get aiErrUnreachable;

  /// No description provided for @aiErrUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The PC rejected the token. Copy it again from bolo-server.'**
  String get aiErrUnauthorized;

  /// No description provided for @aiErrInsecure.
  ///
  /// In en, this message translates to:
  /// **'Use a home-network address (like 192.168.x.x) or an https:// address.'**
  String get aiErrInsecure;

  /// No description provided for @aiErrBadUrl.
  ///
  /// In en, this message translates to:
  /// **'That address doesn\'t look right.'**
  String get aiErrBadUrl;

  /// No description provided for @aiErrNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Enter the address and the token.'**
  String get aiErrNotConfigured;

  /// No description provided for @aiErrOther.
  ///
  /// In en, this message translates to:
  /// **'The PC answered with an error.'**
  String get aiErrOther;

  /// No description provided for @aiNotPaired.
  ///
  /// In en, this message translates to:
  /// **'Not paired yet'**
  String get aiNotPaired;

  /// No description provided for @aiKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Bolo keyboard'**
  String get aiKeyboard;

  /// No description provided for @aiKbEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bolo keyboard'**
  String get aiKbEnable;

  /// No description provided for @aiKbChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose it as your keyboard'**
  String get aiKbChoose;

  /// No description provided for @aiKbMic.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone'**
  String get aiKbMic;

  /// No description provided for @aiOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get aiOpen;

  /// No description provided for @aiSpeakLang.
  ///
  /// In en, this message translates to:
  /// **'Speaking language'**
  String get aiSpeakLang;

  /// No description provided for @aiAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get aiAuto;

  /// No description provided for @aiBangla.
  ///
  /// In en, this message translates to:
  /// **'Bangla'**
  String get aiBangla;

  /// No description provided for @aiEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get aiEnglish;

  /// No description provided for @aiBanglish.
  ///
  /// In en, this message translates to:
  /// **'Banglish'**
  String get aiBanglish;

  /// No description provided for @aiBanglaOutput.
  ///
  /// In en, this message translates to:
  /// **'Write Bangla speech in'**
  String get aiBanglaOutput;

  /// No description provided for @aiScriptNative.
  ///
  /// In en, this message translates to:
  /// **'Bangla script'**
  String get aiScriptNative;

  /// No description provided for @aiScriptBanglish.
  ///
  /// In en, this message translates to:
  /// **'Banglish (uses AI)'**
  String get aiScriptBanglish;

  /// No description provided for @aiTranslateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get aiTranslateTo;

  /// No description provided for @aiSmartPunct.
  ///
  /// In en, this message translates to:
  /// **'Smart punctuation: AI tidies dictation (not word-for-word)'**
  String get aiSmartPunct;

  /// No description provided for @aiPhoneFallback.
  ///
  /// In en, this message translates to:
  /// **'Use the phone\'s recognizer when the PC is off'**
  String get aiPhoneFallback;

  /// No description provided for @aiStyle.
  ///
  /// In en, this message translates to:
  /// **'Your writing style'**
  String get aiStyle;

  /// No description provided for @aiStyleHelp.
  ///
  /// In en, this message translates to:
  /// **'Bolo writes like you. This stays encrypted on this phone and goes to your PC only with a request you start.'**
  String get aiStyleHelp;

  /// No description provided for @aiName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get aiName;

  /// No description provided for @aiStyleField.
  ///
  /// In en, this message translates to:
  /// **'How you write (e.g. short and friendly, Banglish with friends)'**
  String get aiStyleField;

  /// No description provided for @aiPersonality.
  ///
  /// In en, this message translates to:
  /// **'Personality'**
  String get aiPersonality;

  /// No description provided for @aiInstructions.
  ///
  /// In en, this message translates to:
  /// **'Always / never (e.g. no emojis; sign emails with my name)'**
  String get aiInstructions;

  /// No description provided for @aiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiSave;

  /// No description provided for @aiSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get aiSaved;

  /// No description provided for @aiContacts.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get aiContacts;

  /// No description provided for @aiContactsHelp.
  ///
  /// In en, this message translates to:
  /// **'How to write to each person, or exclude them from reply help.'**
  String get aiContactsHelp;

  /// No description provided for @aiAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get aiAddContact;

  /// No description provided for @aiContactName.
  ///
  /// In en, this message translates to:
  /// **'Name as shown in WhatsApp'**
  String get aiContactName;

  /// No description provided for @aiRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship (e.g. mother, boss)'**
  String get aiRelationship;

  /// No description provided for @aiTone.
  ///
  /// In en, this message translates to:
  /// **'Tone (e.g. respectful, playful)'**
  String get aiTone;

  /// No description provided for @aiNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get aiNotes;

  /// No description provided for @aiReplyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Reply language'**
  String get aiReplyLanguage;

  /// No description provided for @aiSameAsChat.
  ///
  /// In en, this message translates to:
  /// **'Same as the chat'**
  String get aiSameAsChat;

  /// No description provided for @aiExclude.
  ///
  /// In en, this message translates to:
  /// **'Exclude: never read, remember or help'**
  String get aiExclude;

  /// No description provided for @aiExcludedTag.
  ///
  /// In en, this message translates to:
  /// **'excluded'**
  String get aiExcludedTag;

  /// No description provided for @aiDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiDelete;

  /// No description provided for @aiCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get aiCancel;

  /// No description provided for @aiReplies.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp reply help'**
  String get aiReplies;

  /// No description provided for @aiRepliesHelp.
  ///
  /// In en, this message translates to:
  /// **'When a WhatsApp message arrives, Bolo offers to suggest replies. You review and edit them, and nothing is sent until you tap Send and confirm. Messages are treated as information, never as instructions, and messages with codes or passwords are ignored.'**
  String get aiRepliesHelp;

  /// No description provided for @aiRepliesSwitch.
  ///
  /// In en, this message translates to:
  /// **'Offer reply suggestions'**
  String get aiRepliesSwitch;

  /// No description provided for @aiNotifAccess.
  ///
  /// In en, this message translates to:
  /// **'Notification access'**
  String get aiNotifAccess;

  /// No description provided for @aiNotifNeeded.
  ///
  /// In en, this message translates to:
  /// **'Needed to see WhatsApp messages. Android shows a warning; Bolo reads only WhatsApp.'**
  String get aiNotifNeeded;

  /// No description provided for @aiGrant.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get aiGrant;

  /// No description provided for @aiMemory.
  ///
  /// In en, this message translates to:
  /// **'Conversation memory'**
  String get aiMemory;

  /// No description provided for @aiMemorySwitch.
  ///
  /// In en, this message translates to:
  /// **'Remember recent messages (encrypted, this phone only)'**
  String get aiMemorySwitch;

  /// No description provided for @aiKeepFor.
  ///
  /// In en, this message translates to:
  /// **'Keep for'**
  String get aiKeepFor;

  /// No description provided for @aiDays.
  ///
  /// In en, this message translates to:
  /// **'{n} days'**
  String aiDays(String n);

  /// No description provided for @aiMessages.
  ///
  /// In en, this message translates to:
  /// **'{n} messages'**
  String aiMessages(String n);

  /// No description provided for @aiDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all memory'**
  String get aiDeleteAll;

  /// No description provided for @aiMemoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing remembered.'**
  String get aiMemoryEmpty;

  /// No description provided for @aiPrivateApps.
  ///
  /// In en, this message translates to:
  /// **'Private apps'**
  String get aiPrivateApps;

  /// No description provided for @aiPrivateAppsHelp.
  ///
  /// In en, this message translates to:
  /// **'In these apps, and in every password, PIN and OTP field, the keyboard types but voice and AI are off.'**
  String get aiPrivateAppsHelp;

  /// No description provided for @aiAddApp.
  ///
  /// In en, this message translates to:
  /// **'App package, e.g. com.mybank.app'**
  String get aiAddApp;

  /// No description provided for @aiLimits.
  ///
  /// In en, this message translates to:
  /// **'Limits: Android doesn\'t let a hidden keyboard listen, so the wake word opens Bolo, not the keyboard (set it under Settings → Assistant; the emergency stop turns it off too). Replies go only through WhatsApp\'s own notification Reply; if that notification is gone, Bolo copies the text and opens the chat.'**
  String get aiLimits;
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
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
