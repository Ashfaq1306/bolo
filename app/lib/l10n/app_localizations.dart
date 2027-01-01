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
  /// **'Bolo\'s server didn\'t answer. Nothing was saved. Try again, or fill in the card yourself.'**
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

  /// No description provided for @privacyBodyOnDevice.
  ///
  /// In en, this message translates to:
  /// **'What you ask is understood on this phone, and no AI service is connected in this version. Bolo keeps no recordings. Details are below.'**
  String get privacyBodyOnDevice;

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
  /// **'Bolo only uses what you ask for and what you allow in You → Phone access. Phone actions (flashlight, volume, alarms, battery, brightness, screenshots…) are understood on the phone itself and never sent anywhere. Calls, SMS, notifications, calendar, location and screen text are read on the phone only when you ask, and never uploaded. Calls, messages and taps in other apps always ask you first; after you confirm a WhatsApp message or SMS, Bolo presses Send if Screen control is on; otherwise you tap Send. Money transfers, passwords and OTPs are never handled. In the background Bolo only listens for its name (if hands-free is on) and, if you turn it on, notices transaction SMS; both show a notification.'**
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
  /// **'Yes?'**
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
  /// **'Say the call on its own, then wait for Bolo. While you use another app Bolo doesn\'t open by itself: it shows a notification, and the microphone opens only if you tap it. It stops listening during calls and while another app records. Works while the phone is on (screen off or locked is fine), not when it is switched off. Uses a little more battery and shows a permanent notification. After a restart or an update Bolo shows a notification: tap it to switch hands-free back on. For the most reliable listening, allow \"Keep running in the background\" in You → Phone access.'**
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

  /// No description provided for @micStopped.
  ///
  /// In en, this message translates to:
  /// **'The emergency stop is on, so the microphone stays off. Turn it back on in AI keyboard and replies.'**
  String get micStopped;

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

  /// No description provided for @accountUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Bolo couldn\'t check your account'**
  String get accountUnavailableTitle;

  /// No description provided for @accountUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted. If you have an account, try again before adding anything new. If you use Bolo without an account, you can continue.'**
  String get accountUnavailableBody;

  /// No description provided for @accountUnavailableRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get accountUnavailableRetry;

  /// No description provided for @accountUnavailableTrying.
  ///
  /// In en, this message translates to:
  /// **'Trying…'**
  String get accountUnavailableTrying;

  /// No description provided for @accountUnavailableContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue without an account'**
  String get accountUnavailableContinue;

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

  /// No description provided for @onboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Bolo'**
  String get onboardingWelcome;

  /// First-run privacy line. Guests only: registered accounts may sync; keep "without an account".
  ///
  /// In en, this message translates to:
  /// **'Without an account, your records stay only on this phone. Bolo never records audio.'**
  String get onboardingPrivacy;

  /// No description provided for @languageOnboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get languageOnboardingContinue;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'You and Bolo'**
  String get profileTitle;

  /// No description provided for @profileHint.
  ///
  /// In en, this message translates to:
  /// **'Kept only on this phone. Bolo uses your name when it greets you.'**
  String get profileHint;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profileName;

  /// No description provided for @profileNameNone.
  ///
  /// In en, this message translates to:
  /// **'Not set. Say “my name is …” or tap to write it.'**
  String get profileNameNone;

  /// No description provided for @profileNameEdit.
  ///
  /// In en, this message translates to:
  /// **'What should Bolo call you?'**
  String get profileNameEdit;

  /// No description provided for @profileNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 1–3 words of letters (at most 30).'**
  String get profileNameInvalid;

  /// No description provided for @profileCity.
  ///
  /// In en, this message translates to:
  /// **'Weather city'**
  String get profileCity;

  /// No description provided for @onlineAnswers.
  ///
  /// In en, this message translates to:
  /// **'Online answers'**
  String get onlineAnswers;

  /// No description provided for @onlineAnswersHint.
  ///
  /// In en, this message translates to:
  /// **'Weather from Open-Meteo (only the city is sent) and short answers from Wikipedia (only the question\'s topic is sent). Nothing else leaves the phone. Off: Bolo asks before going online.'**
  String get onlineAnswersHint;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get navFinance;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get navYou;

  /// No description provided for @statusAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get statusAvailable;

  /// No description provided for @statusBeta.
  ///
  /// In en, this message translates to:
  /// **'Beta'**
  String get statusBeta;

  /// No description provided for @statusComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get statusComingSoon;

  /// No description provided for @statusRequiresSetup.
  ///
  /// In en, this message translates to:
  /// **'Needs setup'**
  String get statusRequiresSetup;

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get statusUnavailable;

  /// No description provided for @statusExplainAvailable.
  ///
  /// In en, this message translates to:
  /// **'This works today.'**
  String get statusExplainAvailable;

  /// No description provided for @statusExplainBeta.
  ///
  /// In en, this message translates to:
  /// **'This works, but it is still experimental. Check the result before you rely on it.'**
  String get statusExplainBeta;

  /// No description provided for @statusExplainComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This is planned and doesn\'t work yet. Nothing has been set up for it, and nothing about you is sent anywhere because of it.'**
  String get statusExplainComingSoon;

  /// No description provided for @statusExplainRequiresSetup.
  ///
  /// In en, this message translates to:
  /// **'This works after you turn something on.'**
  String get statusExplainRequiresSetup;

  /// No description provided for @statusExplainUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t available on this phone or in this version of Bolo.'**
  String get statusExplainUnavailable;

  /// No description provided for @setupOnlineAnswers.
  ///
  /// In en, this message translates to:
  /// **'Turn on Online answers in You → You and Bolo. Only the city or the question\'s topic is sent, never your records, contacts or history.'**
  String get setupOnlineAnswers;

  /// No description provided for @featureOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get featureOpen;

  /// No description provided for @featureOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get featureOpenSettings;

  /// No description provided for @featureAskBolo.
  ///
  /// In en, this message translates to:
  /// **'Ask Bolo'**
  String get featureAskBolo;

  /// No description provided for @featureTrySaying.
  ///
  /// In en, this message translates to:
  /// **'Try saying'**
  String get featureTrySaying;

  /// No description provided for @featurePermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions it will use'**
  String get featurePermissionsTitle;

  /// No description provided for @featurePermissionsNote.
  ///
  /// In en, this message translates to:
  /// **'Bolo asks for these only when you first use the feature, never just because it\'s listed here.'**
  String get featurePermissionsNote;

  /// No description provided for @permMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get permMicrophone;

  /// No description provided for @permNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotifications;

  /// No description provided for @permContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get permContacts;

  /// No description provided for @permCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get permCamera;

  /// No description provided for @permCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get permCalendar;

  /// No description provided for @permFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get permFiles;

  /// No description provided for @groupPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get groupPlan;

  /// No description provided for @groupFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get groupFinance;

  /// No description provided for @groupKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge and documents'**
  String get groupKnowledge;

  /// No description provided for @groupCommunication.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get groupCommunication;

  /// No description provided for @groupEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday help'**
  String get groupEveryday;

  /// No description provided for @groupLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning and growth'**
  String get groupLearning;

  /// No description provided for @groupBusiness.
  ///
  /// In en, this message translates to:
  /// **'Work and business'**
  String get groupBusiness;

  /// No description provided for @groupYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get groupYou;

  /// No description provided for @comingToBolo.
  ///
  /// In en, this message translates to:
  /// **'Coming to Bolo'**
  String get comingToBolo;

  /// No description provided for @exploreIntro.
  ///
  /// In en, this message translates to:
  /// **'What Bolo can do today, and what\'s on the way. Items marked Coming soon don\'t work yet.'**
  String get exploreIntro;

  /// No description provided for @homeTryAsking.
  ///
  /// In en, this message translates to:
  /// **'Try asking'**
  String get homeTryAsking;

  /// No description provided for @homeSuggestToday.
  ///
  /// In en, this message translates to:
  /// **'What\'s my plan for today?'**
  String get homeSuggestToday;

  /// No description provided for @homeSuggestSpent.
  ///
  /// In en, this message translates to:
  /// **'How much did I spend this month?'**
  String get homeSuggestSpent;

  /// No description provided for @homeSuggestExpense.
  ///
  /// In en, this message translates to:
  /// **'Rickshaw fare 50 taka'**
  String get homeSuggestExpense;

  /// No description provided for @homeSuggestRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me to call Karim tomorrow at 10 am'**
  String get homeSuggestRemind;

  /// No description provided for @homeExploreLink.
  ///
  /// In en, this message translates to:
  /// **'See everything Bolo can do'**
  String get homeExploreLink;

  /// No description provided for @featureTasksName.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get featureTasksName;

  /// No description provided for @featureTasksDesc.
  ///
  /// In en, this message translates to:
  /// **'Add tasks by voice or by hand, with due dates, and tick them off.'**
  String get featureTasksDesc;

  /// No description provided for @featureRemindersName.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get featureRemindersName;

  /// No description provided for @featureRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'One-time, daily or weekly reminders that ring on this phone, even offline.'**
  String get featureRemindersDesc;

  /// No description provided for @featureUpcomingName.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get featureUpcomingName;

  /// No description provided for @featureUpcomingDesc.
  ///
  /// In en, this message translates to:
  /// **'Your open reminders and tasks, including what\'s overdue.'**
  String get featureUpcomingDesc;

  /// No description provided for @featureDailyPlannerName.
  ///
  /// In en, this message translates to:
  /// **'Daily planner'**
  String get featureDailyPlannerName;

  /// No description provided for @featureDailyPlannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Today at a glance: what\'s overdue, what rings or is due today in time order, and tasks for any time. Built only from your own reminders and tasks. You can also say \"Plan my day\".'**
  String get featureDailyPlannerDesc;

  /// No description provided for @featureCalendarName.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get featureCalendarName;

  /// No description provided for @featureCalendarDesc.
  ///
  /// In en, this message translates to:
  /// **'See your reminders and tasks on a calendar. For now, a reminder card can also add it to your phone\'s calendar.'**
  String get featureCalendarDesc;

  /// No description provided for @featureNotesName.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get featureNotesName;

  /// No description provided for @featureNotesDesc.
  ///
  /// In en, this message translates to:
  /// **'Write quick notes, pin the important ones and search them, or say \"Take a note: …\" and check it before it\'s saved. Kept only on this phone.'**
  String get featureNotesDesc;

  /// No description provided for @featureRoutinesName.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get featureRoutinesName;

  /// No description provided for @featureRoutinesDesc.
  ///
  /// In en, this message translates to:
  /// **'A set of steps you repeat, like a morning routine.'**
  String get featureRoutinesDesc;

  /// No description provided for @featureHabitsName.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get featureHabitsName;

  /// No description provided for @featureHabitsDesc.
  ///
  /// In en, this message translates to:
  /// **'Track the habits you want to build, day by day.'**
  String get featureHabitsDesc;

  /// No description provided for @featureGoalsName.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get featureGoalsName;

  /// No description provided for @featureGoalsDesc.
  ///
  /// In en, this message translates to:
  /// **'Set personal goals and break them into steps.'**
  String get featureGoalsDesc;

  /// No description provided for @featureCompletedName.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get featureCompletedName;

  /// No description provided for @featureCompletedDesc.
  ///
  /// In en, this message translates to:
  /// **'The tasks and reminders you\'ve finished, newest first. A finished task can be moved back.'**
  String get featureCompletedDesc;

  /// No description provided for @featureExpensesName.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get featureExpensesName;

  /// No description provided for @featureExpensesDesc.
  ///
  /// In en, this message translates to:
  /// **'Say or type what you spent. Bolo shows a card and saves it only when you confirm.'**
  String get featureExpensesDesc;

  /// No description provided for @featureDebtsName.
  ///
  /// In en, this message translates to:
  /// **'Debts and dues'**
  String get featureDebtsName;

  /// No description provided for @featureDebtsDesc.
  ///
  /// In en, this message translates to:
  /// **'Who owes you and whom you owe. Bolo never guesses the direction: when it\'s unclear, you choose.'**
  String get featureDebtsDesc;

  /// No description provided for @featureFinanceOverviewName.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get featureFinanceOverviewName;

  /// No description provided for @featureFinanceOverviewDesc.
  ///
  /// In en, this message translates to:
  /// **'This month\'s spending and your dues, from your own records.'**
  String get featureFinanceOverviewDesc;

  /// No description provided for @featureSpendingCategoriesName.
  ///
  /// In en, this message translates to:
  /// **'Spending categories'**
  String get featureSpendingCategoriesName;

  /// No description provided for @featureSpendingCategoriesDesc.
  ///
  /// In en, this message translates to:
  /// **'This month\'s spending, by category.'**
  String get featureSpendingCategoriesDesc;

  /// No description provided for @featureIncomeName.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get featureIncomeName;

  /// No description provided for @featureIncomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Record the money you receive: salary, sales, freelance work, gifts. Saved only after you confirm, and kept on this phone.'**
  String get featureIncomeDesc;

  /// No description provided for @featureRepaymentsName.
  ///
  /// In en, this message translates to:
  /// **'Repayments'**
  String get featureRepaymentsName;

  /// No description provided for @featureRepaymentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Record part of a debt being paid back. What is still owed goes down, and each payment is kept in the entry\'s history.'**
  String get featureRepaymentsDesc;

  /// No description provided for @featureBudgetsName.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get featureBudgetsName;

  /// No description provided for @featureBudgetsDesc.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly limit for a category or for all spending, and see how this month is going. Bolo warns when you\'re close to or over the limit; it never blocks spending.'**
  String get featureBudgetsDesc;

  /// No description provided for @featureSavingsGoalsName.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get featureSavingsGoalsName;

  /// No description provided for @featureSavingsGoalsDesc.
  ///
  /// In en, this message translates to:
  /// **'Save towards something: set a target, put money in or take it out (each one confirmed), and follow your progress. Bolo only keeps track; it doesn\'t move money.'**
  String get featureSavingsGoalsDesc;

  /// No description provided for @featureMonthlyReportsName.
  ///
  /// In en, this message translates to:
  /// **'Monthly reports'**
  String get featureMonthlyReportsName;

  /// No description provided for @featureMonthlyReportsDesc.
  ///
  /// In en, this message translates to:
  /// **'Each month\'s income, spending by category, what is left over and repayments, worked out on this phone from your own records.'**
  String get featureMonthlyReportsDesc;

  /// No description provided for @featureFinanceInsightsName.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get featureFinanceInsightsName;

  /// No description provided for @featureFinanceInsightsDesc.
  ///
  /// In en, this message translates to:
  /// **'Patterns in your spending, worked out on this phone.'**
  String get featureFinanceInsightsDesc;

  /// No description provided for @featureKnowledgeBaseName.
  ///
  /// In en, this message translates to:
  /// **'Notes and knowledge'**
  String get featureKnowledgeBaseName;

  /// No description provided for @featureKnowledgeBaseDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep what you learn organised in one place.'**
  String get featureKnowledgeBaseDesc;

  /// No description provided for @featureDocumentStorageName.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get featureDocumentStorageName;

  /// No description provided for @featureDocumentStorageDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep important documents in Bolo.'**
  String get featureDocumentStorageDesc;

  /// No description provided for @featureDocumentSummariesName.
  ///
  /// In en, this message translates to:
  /// **'Document summaries'**
  String get featureDocumentSummariesName;

  /// No description provided for @featureDocumentSummariesDesc.
  ///
  /// In en, this message translates to:
  /// **'Short summaries of long documents. This needs an AI service, which isn\'t connected.'**
  String get featureDocumentSummariesDesc;

  /// No description provided for @featureDocumentQaName.
  ///
  /// In en, this message translates to:
  /// **'Ask your documents'**
  String get featureDocumentQaName;

  /// No description provided for @featureDocumentQaDesc.
  ///
  /// In en, this message translates to:
  /// **'Answers to your questions from a document you choose.'**
  String get featureDocumentQaDesc;

  /// No description provided for @featurePdfAssistantName.
  ///
  /// In en, this message translates to:
  /// **'PDF help'**
  String get featurePdfAssistantName;

  /// No description provided for @featurePdfAssistantDesc.
  ///
  /// In en, this message translates to:
  /// **'Read, search and understand PDFs.'**
  String get featurePdfAssistantDesc;

  /// No description provided for @featureFileOrganizationName.
  ///
  /// In en, this message translates to:
  /// **'File organisation'**
  String get featureFileOrganizationName;

  /// No description provided for @featureFileOrganizationDesc.
  ///
  /// In en, this message translates to:
  /// **'Sort your files and find them again.'**
  String get featureFileOrganizationDesc;

  /// No description provided for @featureReadingListsName.
  ///
  /// In en, this message translates to:
  /// **'Reading lists'**
  String get featureReadingListsName;

  /// No description provided for @featureReadingListsDesc.
  ///
  /// In en, this message translates to:
  /// **'Save things to read later.'**
  String get featureReadingListsDesc;

  /// No description provided for @featureEmailAssistName.
  ///
  /// In en, this message translates to:
  /// **'Email drafts'**
  String get featureEmailAssistName;

  /// No description provided for @featureEmailAssistDesc.
  ///
  /// In en, this message translates to:
  /// **'Bolo writes a simple first draft on the phone. You check and edit it before it opens in your email app.'**
  String get featureEmailAssistDesc;

  /// No description provided for @featureEmailAssistExample.
  ///
  /// In en, this message translates to:
  /// **'Write an email to my teacher about tomorrow\'s class'**
  String get featureEmailAssistExample;

  /// No description provided for @featureMessageDraftingName.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get featureMessageDraftingName;

  /// No description provided for @featureMessageDraftingDesc.
  ///
  /// In en, this message translates to:
  /// **'Say a message for someone. Bolo opens WhatsApp or SMS with it, and you send it.'**
  String get featureMessageDraftingDesc;

  /// No description provided for @featureMessageDraftingExample.
  ///
  /// In en, this message translates to:
  /// **'Message Karim I\'m on my way'**
  String get featureMessageDraftingExample;

  /// No description provided for @featureContactShortcutsName.
  ///
  /// In en, this message translates to:
  /// **'Calls and contacts'**
  String get featureContactShortcutsName;

  /// No description provided for @featureContactShortcutsDesc.
  ///
  /// In en, this message translates to:
  /// **'Call people by name, and teach Bolo who \"Mom\" is.'**
  String get featureContactShortcutsDesc;

  /// No description provided for @featureContactShortcutsExample.
  ///
  /// In en, this message translates to:
  /// **'Call mom'**
  String get featureContactShortcutsExample;

  /// No description provided for @featureMeetingPrepName.
  ///
  /// In en, this message translates to:
  /// **'Meeting preparation'**
  String get featureMeetingPrepName;

  /// No description provided for @featureMeetingPrepDesc.
  ///
  /// In en, this message translates to:
  /// **'An agenda and notes before a meeting.'**
  String get featureMeetingPrepDesc;

  /// No description provided for @featureCommunicationOrganizerName.
  ///
  /// In en, this message translates to:
  /// **'Communication hub'**
  String get featureCommunicationOrganizerName;

  /// No description provided for @featureCommunicationOrganizerDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep track of who you need to reply to.'**
  String get featureCommunicationOrganizerDesc;

  /// No description provided for @featureCalculationsName.
  ///
  /// In en, this message translates to:
  /// **'Calculations'**
  String get featureCalculationsName;

  /// No description provided for @featureCalculationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Quick sums by voice, worked out on the phone.'**
  String get featureCalculationsDesc;

  /// No description provided for @featureCalculationsExample.
  ///
  /// In en, this message translates to:
  /// **'What is 250 times 12?'**
  String get featureCalculationsExample;

  /// No description provided for @featureWebResearchName.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get featureWebResearchName;

  /// No description provided for @featureWebResearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Bolo asks you first, then opens the search in your browser.'**
  String get featureWebResearchDesc;

  /// No description provided for @featureWebResearchExample.
  ///
  /// In en, this message translates to:
  /// **'Search for Dhaka metro timings'**
  String get featureWebResearchExample;

  /// No description provided for @featureGeneralQuestionsName.
  ///
  /// In en, this message translates to:
  /// **'Quick answers'**
  String get featureGeneralQuestionsName;

  /// No description provided for @featureGeneralQuestionsDesc.
  ///
  /// In en, this message translates to:
  /// **'\"Who is…\" and \"what is…\" answers from Wikipedia. Open conversation needs an AI assistant, which isn\'t connected.'**
  String get featureGeneralQuestionsDesc;

  /// No description provided for @featureGeneralQuestionsExample.
  ///
  /// In en, this message translates to:
  /// **'Who is Rabindranath Tagore?'**
  String get featureGeneralQuestionsExample;

  /// No description provided for @featureWeatherName.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get featureWeatherName;

  /// No description provided for @featureWeatherDesc.
  ///
  /// In en, this message translates to:
  /// **'Today\'s and tomorrow\'s weather for your city, from Open-Meteo.'**
  String get featureWeatherDesc;

  /// No description provided for @featureWeatherExample.
  ///
  /// In en, this message translates to:
  /// **'Will it rain tomorrow?'**
  String get featureWeatherExample;

  /// No description provided for @featureTranslationName.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get featureTranslationName;

  /// No description provided for @featureTranslationDesc.
  ///
  /// In en, this message translates to:
  /// **'Translate between Bangla and English.'**
  String get featureTranslationDesc;

  /// No description provided for @featureConversionsName.
  ///
  /// In en, this message translates to:
  /// **'Time and unit conversions'**
  String get featureConversionsName;

  /// No description provided for @featureConversionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Convert time zones, lengths, weights and more.'**
  String get featureConversionsDesc;

  /// No description provided for @featureLocalDiscoveryName.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get featureLocalDiscoveryName;

  /// No description provided for @featureLocalDiscoveryDesc.
  ///
  /// In en, this message translates to:
  /// **'Find shops, pharmacies and services near you.'**
  String get featureLocalDiscoveryDesc;

  /// No description provided for @featureTravelPlanningName.
  ///
  /// In en, this message translates to:
  /// **'Travel planning'**
  String get featureTravelPlanningName;

  /// No description provided for @featureTravelPlanningDesc.
  ///
  /// In en, this message translates to:
  /// **'Plan trips, routes and what to pack.'**
  String get featureTravelPlanningDesc;

  /// No description provided for @featureShoppingResearchName.
  ///
  /// In en, this message translates to:
  /// **'Shopping research'**
  String get featureShoppingResearchName;

  /// No description provided for @featureShoppingResearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Compare products and prices before you buy.'**
  String get featureShoppingResearchDesc;

  /// No description provided for @featureStudyPlannerName.
  ///
  /// In en, this message translates to:
  /// **'Study planner'**
  String get featureStudyPlannerName;

  /// No description provided for @featureStudyPlannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Plan your study time before exams.'**
  String get featureStudyPlannerDesc;

  /// No description provided for @featureLearningGoalsName.
  ///
  /// In en, this message translates to:
  /// **'Learning goals'**
  String get featureLearningGoalsName;

  /// No description provided for @featureLearningGoalsDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose what you want to learn and track it.'**
  String get featureLearningGoalsDesc;

  /// No description provided for @featureExplanationsName.
  ///
  /// In en, this message translates to:
  /// **'Explanations'**
  String get featureExplanationsName;

  /// No description provided for @featureExplanationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Topics explained simply, step by step.'**
  String get featureExplanationsDesc;

  /// No description provided for @featureLanguagePracticeName.
  ///
  /// In en, this message translates to:
  /// **'Language practice'**
  String get featureLanguagePracticeName;

  /// No description provided for @featureLanguagePracticeDesc.
  ///
  /// In en, this message translates to:
  /// **'Practise speaking English or Bangla with Bolo.'**
  String get featureLanguagePracticeDesc;

  /// No description provided for @featureReadingProgressName.
  ///
  /// In en, this message translates to:
  /// **'Reading progress'**
  String get featureReadingProgressName;

  /// No description provided for @featureReadingProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep track of the books you\'re reading.'**
  String get featureReadingProgressDesc;

  /// No description provided for @featurePersonalGrowthName.
  ///
  /// In en, this message translates to:
  /// **'Personal development'**
  String get featurePersonalGrowthName;

  /// No description provided for @featurePersonalGrowthDesc.
  ///
  /// In en, this message translates to:
  /// **'Small steps towards the person you want to be.'**
  String get featurePersonalGrowthDesc;

  /// No description provided for @featureBusinessOrganizerName.
  ///
  /// In en, this message translates to:
  /// **'Business organiser'**
  String get featureBusinessOrganizerName;

  /// No description provided for @featureBusinessOrganizerDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep your work and business details in order.'**
  String get featureBusinessOrganizerDesc;

  /// No description provided for @featureMeetingNotesName.
  ///
  /// In en, this message translates to:
  /// **'Meeting notes'**
  String get featureMeetingNotesName;

  /// No description provided for @featureMeetingNotesDesc.
  ///
  /// In en, this message translates to:
  /// **'Notes and action points from your meetings.'**
  String get featureMeetingNotesDesc;

  /// No description provided for @featureProfessionalWritingName.
  ///
  /// In en, this message translates to:
  /// **'Professional writing'**
  String get featureProfessionalWritingName;

  /// No description provided for @featureProfessionalWritingDesc.
  ///
  /// In en, this message translates to:
  /// **'Letters, applications and reports.'**
  String get featureProfessionalWritingDesc;

  /// No description provided for @featureProjectPlanningName.
  ///
  /// In en, this message translates to:
  /// **'Project planning'**
  String get featureProjectPlanningName;

  /// No description provided for @featureProjectPlanningDesc.
  ///
  /// In en, this message translates to:
  /// **'Break projects into milestones and tasks.'**
  String get featureProjectPlanningDesc;

  /// No description provided for @featureWorkTasksName.
  ///
  /// In en, this message translates to:
  /// **'Work tasks'**
  String get featureWorkTasksName;

  /// No description provided for @featureWorkTasksDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep work tasks apart from personal ones.'**
  String get featureWorkTasksDesc;

  /// No description provided for @featureSmallBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Small-business help'**
  String get featureSmallBusinessName;

  /// No description provided for @featureSmallBusinessDesc.
  ///
  /// In en, this message translates to:
  /// **'Sales, stock and customer dues for small shops.'**
  String get featureSmallBusinessDesc;

  /// No description provided for @featureProfileName.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get featureProfileName;

  /// No description provided for @featureProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Your name and weather city, saved on this phone.'**
  String get featureProfileDesc;

  /// No description provided for @featureLanguagesName.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get featureLanguagesName;

  /// No description provided for @featureLanguagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Bangla or English for the whole app.'**
  String get featureLanguagesDesc;

  /// No description provided for @featureSpeakingName.
  ///
  /// In en, this message translates to:
  /// **'Speaking and voice'**
  String get featureSpeakingName;

  /// No description provided for @featureSpeakingDesc.
  ///
  /// In en, this message translates to:
  /// **'The language you speak in, and whether Bolo answers aloud.'**
  String get featureSpeakingDesc;

  /// No description provided for @featurePersonalizationName.
  ///
  /// In en, this message translates to:
  /// **'Assistant name and hands-free'**
  String get featurePersonalizationName;

  /// No description provided for @featurePersonalizationDesc.
  ///
  /// In en, this message translates to:
  /// **'Rename the assistant, and wake it by saying its name.'**
  String get featurePersonalizationDesc;

  /// No description provided for @featureMemoryName.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get featureMemoryName;

  /// No description provided for @featureMemoryDesc.
  ///
  /// In en, this message translates to:
  /// **'What you taught Bolo, like who \"Mom\" is. Kept on this phone; delete it any time. Long-term AI memory is not built.'**
  String get featureMemoryDesc;

  /// No description provided for @featureNotificationsName.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get featureNotificationsName;

  /// No description provided for @featureNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Reminder alarms and the daily summary time.'**
  String get featureNotificationsDesc;

  /// No description provided for @featureSecurityPrivacyName.
  ///
  /// In en, this message translates to:
  /// **'Privacy and security'**
  String get featureSecurityPrivacyName;

  /// No description provided for @featureSecurityPrivacyDesc.
  ///
  /// In en, this message translates to:
  /// **'What stays on the phone, and what Bolo does on a locked screen.'**
  String get featureSecurityPrivacyDesc;

  /// No description provided for @featureAccountName.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get featureAccountName;

  /// No description provided for @featureAccountDesc.
  ///
  /// In en, this message translates to:
  /// **'As a guest, your records live only on this phone.'**
  String get featureAccountDesc;

  /// No description provided for @featureAboutName.
  ///
  /// In en, this message translates to:
  /// **'About Bolo'**
  String get featureAboutName;

  /// No description provided for @featureAboutDesc.
  ///
  /// In en, this message translates to:
  /// **'Version and updates.'**
  String get featureAboutDesc;

  /// No description provided for @featurePersonalityName.
  ///
  /// In en, this message translates to:
  /// **'Assistant style'**
  String get featurePersonalityName;

  /// No description provided for @featurePersonalityDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose how Bolo talks: brief or detailed, formal or casual.'**
  String get featurePersonalityDesc;

  /// No description provided for @featureConnectedServicesName.
  ///
  /// In en, this message translates to:
  /// **'Connected services'**
  String get featureConnectedServicesName;

  /// No description provided for @featureConnectedServicesDesc.
  ///
  /// In en, this message translates to:
  /// **'Link services like email or a calendar, only with your permission. Nothing is connected today.'**
  String get featureConnectedServicesDesc;

  /// No description provided for @featurePlansName.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get featurePlansName;

  /// No description provided for @featurePlansDesc.
  ///
  /// In en, this message translates to:
  /// **'Bolo is free to use. Plans and pricing haven\'t been decided.'**
  String get featurePlansDesc;

  /// No description provided for @featureDataManagementName.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get featureDataManagementName;

  /// No description provided for @featureDataManagementDesc.
  ///
  /// In en, this message translates to:
  /// **'Export or delete all your records in one step.'**
  String get featureDataManagementDesc;

  /// No description provided for @featureHelpName.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get featureHelpName;

  /// No description provided for @featureHelpDesc.
  ///
  /// In en, this message translates to:
  /// **'Guides and a way to contact the team. For now, ask Bolo \"What can you do?\"'**
  String get featureHelpDesc;

  /// No description provided for @plannerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get plannerToday;

  /// No description provided for @plannerAnytime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get plannerAnytime;

  /// No description provided for @plannerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for today. Add a task or a reminder, or just tell Bolo.'**
  String get plannerEmpty;

  /// No description provided for @plannerHighPriority.
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get plannerHighPriority;

  /// No description provided for @notesNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNew;

  /// No description provided for @notesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get notesEdit;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Write your note…'**
  String get notesHint;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Tap + to write one.'**
  String get notesEmpty;

  /// No description provided for @notesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearch;

  /// No description provided for @notesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No notes match.'**
  String get notesNoMatch;

  /// No description provided for @notesPin.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get notesPin;

  /// No description provided for @notesUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesUnpin;

  /// No description provided for @notesPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPinned;

  /// No description provided for @notesDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this note?'**
  String get notesDeleteConfirm;

  /// No description provided for @notesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get notesDeleted;

  /// No description provided for @notesLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Notes are kept only on this phone. They are not backed up or synced.'**
  String get notesLocalOnly;

  /// No description provided for @notesDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get notesDiscardTitle;

  /// No description provided for @notesDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get notesDiscard;

  /// No description provided for @notesKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get notesKeepEditing;

  /// No description provided for @completedTasks.
  ///
  /// In en, this message translates to:
  /// **'Finished tasks'**
  String get completedTasks;

  /// No description provided for @completedReminders.
  ///
  /// In en, this message translates to:
  /// **'Done reminders'**
  String get completedReminders;

  /// No description provided for @completedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing finished yet. Tasks and reminders you tick appear here.'**
  String get completedEmpty;

  /// No description provided for @completedRestore.
  ///
  /// In en, this message translates to:
  /// **'Mark as not done'**
  String get completedRestore;

  /// No description provided for @completedRestored.
  ///
  /// In en, this message translates to:
  /// **'Moved back to your tasks'**
  String get completedRestored;

  /// No description provided for @completedShowingLatest.
  ///
  /// In en, this message translates to:
  /// **'Showing the latest 100.'**
  String get completedShowingLatest;

  /// No description provided for @plannerTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: {count} planned'**
  String plannerTomorrow(String count);

  /// No description provided for @completedOn.
  ///
  /// In en, this message translates to:
  /// **'Finished {date}'**
  String completedOn(String date);

  /// No description provided for @intentIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get intentIncome;

  /// No description provided for @problemOverpayment.
  ///
  /// In en, this message translates to:
  /// **'That\'s more than is still owed on this entry.'**
  String get problemOverpayment;

  /// No description provided for @incSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get incSalary;

  /// No description provided for @incBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business / sales'**
  String get incBusiness;

  /// No description provided for @incFreelance.
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get incFreelance;

  /// No description provided for @incGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get incGift;

  /// No description provided for @incOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get incOther;

  /// No description provided for @repaymentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount paid back (leave empty for all of it)'**
  String get repaymentAmountLabel;

  /// No description provided for @incomeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Income this month'**
  String get incomeThisMonth;

  /// No description provided for @incomeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No income recorded this month.'**
  String get incomeEmpty;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get addIncome;

  /// No description provided for @recordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get recordPayment;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentHistory;

  /// No description provided for @paymentHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payments recorded yet.'**
  String get paymentHistoryEmpty;

  /// No description provided for @paymentSettled.
  ///
  /// In en, this message translates to:
  /// **'settled'**
  String get paymentSettled;

  /// No description provided for @financeLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Income and payment history are kept on this phone only.'**
  String get financeLocalNote;

  /// No description provided for @reportIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get reportIncome;

  /// No description provided for @reportSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get reportSpent;

  /// No description provided for @reportNet.
  ///
  /// In en, this message translates to:
  /// **'Income minus spending'**
  String get reportNet;

  /// No description provided for @reportByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get reportByCategory;

  /// No description provided for @reportIncomeBySource.
  ///
  /// In en, this message translates to:
  /// **'Income by source'**
  String get reportIncomeBySource;

  /// No description provided for @reportRepaidToYou.
  ///
  /// In en, this message translates to:
  /// **'Paid back to you'**
  String get reportRepaidToYou;

  /// No description provided for @reportYouRepaid.
  ///
  /// In en, this message translates to:
  /// **'You paid back'**
  String get reportYouRepaid;

  /// No description provided for @reportBiggest.
  ///
  /// In en, this message translates to:
  /// **'Biggest expense'**
  String get reportBiggest;

  /// No description provided for @reportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded in this month.'**
  String get reportEmpty;

  /// No description provided for @reportMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get reportMonth;

  /// No description provided for @speakIncome.
  ///
  /// In en, this message translates to:
  /// **'{amount} received ({category}). Shall I save it?'**
  String speakIncome(String amount, String category);

  /// No description provided for @speakRepayment.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid back on {person}\'s entry. Which one?'**
  String speakRepayment(String person, String amount);

  /// No description provided for @partialRepaymentNote.
  ///
  /// In en, this message translates to:
  /// **'This records a part-payment of {paid}. {remaining} will still be owed.'**
  String partialRepaymentNote(String paid, String remaining);

  /// No description provided for @paidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Paid back so far: {amount}'**
  String paidSoFar(String amount);

  /// No description provided for @budgetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet. Set a monthly limit for a category, or for all your spending.'**
  String get budgetsEmpty;

  /// No description provided for @budgetSet.
  ///
  /// In en, this message translates to:
  /// **'Set a budget'**
  String get budgetSet;

  /// No description provided for @budgetEdit.
  ///
  /// In en, this message translates to:
  /// **'Change budget'**
  String get budgetEdit;

  /// No description provided for @budgetAll.
  ///
  /// In en, this message translates to:
  /// **'All spending'**
  String get budgetAll;

  /// No description provided for @budgetCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get budgetCategory;

  /// No description provided for @budgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get budgetLimit;

  /// No description provided for @budgetNear.
  ///
  /// In en, this message translates to:
  /// **'Close to the limit'**
  String get budgetNear;

  /// No description provided for @budgetHonest.
  ///
  /// In en, this message translates to:
  /// **'A budget doesn\'t block spending. It shows how this month is going, from the expenses you record.'**
  String get budgetHonest;

  /// No description provided for @budgetDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this budget?'**
  String get budgetDeleteConfirm;

  /// No description provided for @savingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet. Add one, then put money in when you can.'**
  String get savingsEmpty;

  /// No description provided for @savingsNewGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get savingsNewGoal;

  /// No description provided for @savingsGoalName.
  ///
  /// In en, this message translates to:
  /// **'What are you saving for?'**
  String get savingsGoalName;

  /// No description provided for @savingsTarget.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get savingsTarget;

  /// No description provided for @savingsDeadline.
  ///
  /// In en, this message translates to:
  /// **'By when (optional)'**
  String get savingsDeadline;

  /// No description provided for @savingsReached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get savingsReached;

  /// No description provided for @savingsAddMoney.
  ///
  /// In en, this message translates to:
  /// **'Put money in'**
  String get savingsAddMoney;

  /// No description provided for @savingsTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take money out'**
  String get savingsTakeOut;

  /// No description provided for @savingsTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That\'s more than is saved in this goal.'**
  String get savingsTooMuch;

  /// No description provided for @savingsHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get savingsHistory;

  /// No description provided for @savingsHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing put in yet.'**
  String get savingsHistoryEmpty;

  /// No description provided for @savingsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this goal and its history?'**
  String get savingsDeleteConfirm;

  /// No description provided for @savingsHonest.
  ///
  /// In en, this message translates to:
  /// **'This only keeps track. Bolo doesn\'t move money in any bank or wallet.'**
  String get savingsHonest;

  /// No description provided for @reportSaved.
  ///
  /// In en, this message translates to:
  /// **'Put into savings'**
  String get reportSaved;

  /// No description provided for @budgetSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit} spent'**
  String budgetSpentOf(String spent, String limit);

  /// No description provided for @budgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetLeft(String amount);

  /// No description provided for @budgetOver.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String budgetOver(String amount);

  /// No description provided for @savingsSavedOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target} saved'**
  String savingsSavedOf(String saved, String target);

  /// No description provided for @savingsBy.
  ///
  /// In en, this message translates to:
  /// **'By {date}'**
  String savingsBy(String date);

  /// No description provided for @savingsConfirmIn.
  ///
  /// In en, this message translates to:
  /// **'Put {amount} into “{goal}”?'**
  String savingsConfirmIn(String amount, String goal);

  /// No description provided for @savingsConfirmOut.
  ///
  /// In en, this message translates to:
  /// **'Take {amount} out of “{goal}”?'**
  String savingsConfirmOut(String amount, String goal);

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

  /// No description provided for @homeComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Type to {name}…'**
  String homeComposerHint(String name);

  /// No description provided for @micStart.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get micStart;

  /// No description provided for @micStop.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get micStop;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeTitle;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone setting'**
  String get themeSystem;

  /// No description provided for @themeHelp.
  ///
  /// In en, this message translates to:
  /// **'Dark is Bolo\'s night-sky look. \"Phone setting\" follows your phone\'s light or dark mode.'**
  String get themeHelp;

  /// The cloud AI couldn't be reached: no internet.
  ///
  /// In en, this message translates to:
  /// **'Bolo\'s AI needs the internet. Your records and phone actions still work offline.'**
  String get chatAiOffline;

  /// The daily AI limit was reached.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used today\'s AI answers. They come back tomorrow.'**
  String get chatAiQuota;

  /// The user isn't entitled to cloud AI.
  ///
  /// In en, this message translates to:
  /// **'AI answers need a Bolo account.'**
  String get chatAiNotEntitled;

  /// The AI server failed.
  ///
  /// In en, this message translates to:
  /// **'Bolo\'s AI isn\'t answering right now. Please try again later.'**
  String get chatAiServer;

  /// The AI request timed out.
  ///
  /// In en, this message translates to:
  /// **'Bolo\'s AI took too long to answer. Please try again.'**
  String get chatAiTimeout;

  /// AI requests are blocked while the phone is locked.
  ///
  /// In en, this message translates to:
  /// **'Unlock your phone to use AI answers.'**
  String get chatAiLocked;

  /// Label on a reply written by the AI (never a verified result).
  ///
  /// In en, this message translates to:
  /// **'Bolo AI'**
  String get chatAiLabel;

  /// Button: forget this conversation (records are kept).
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChat;

  /// Shown after the New chat button.
  ///
  /// In en, this message translates to:
  /// **'Started a new conversation. Your records are untouched.'**
  String get newChatDone;

  /// Large headline on Home.
  ///
  /// In en, this message translates to:
  /// **'How can I help you today?'**
  String get homeHeadline;

  /// First-run welcome screen headline.
  ///
  /// In en, this message translates to:
  /// **'Your smart assistant is ready to help'**
  String get welcomeHeadline;

  /// The word of welcomeHeadline drawn in the accent colour; must appear in welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'assistant'**
  String get welcomeAccent;

  /// First-run welcome screen button.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeGetStarted;

  /// No description provided for @micLive.
  ///
  /// In en, this message translates to:
  /// **'Microphone is on'**
  String get micLive;

  /// One quiet money line on Home.
  ///
  /// In en, this message translates to:
  /// **'Today {today} · This month {month}'**
  String homeSpentLine(String today, String month);

  /// No description provided for @homeSpentTitle.
  ///
  /// In en, this message translates to:
  /// **'Your spending'**
  String get homeSpentTitle;

  /// No description provided for @youGuest.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this phone. No account.'**
  String get youGuest;

  /// No description provided for @youSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get youSettings;

  /// No description provided for @youDevices.
  ///
  /// In en, this message translates to:
  /// **'Bolo in more places'**
  String get youDevices;

  /// No description provided for @youProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Name, city, online answers, remembered names'**
  String get youProfileBody;

  /// No description provided for @youAssistantBody.
  ///
  /// In en, this message translates to:
  /// **'Wake word, voice, microphone check'**
  String get youAssistantBody;

  /// No description provided for @youLookTitle.
  ///
  /// In en, this message translates to:
  /// **'Language and look'**
  String get youLookTitle;

  /// No description provided for @youLookBody.
  ///
  /// In en, this message translates to:
  /// **'App language, speaking language, light or dark'**
  String get youLookBody;

  /// No description provided for @youNotifyBody.
  ///
  /// In en, this message translates to:
  /// **'When the daily summary arrives'**
  String get youNotifyBody;

  /// No description provided for @youPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy and data'**
  String get youPrivacyTitle;

  /// No description provided for @youPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Lock, what is kept where, backups, permissions'**
  String get youPrivacyBody;

  /// No description provided for @youAppTitle.
  ///
  /// In en, this message translates to:
  /// **'App and account'**
  String get youAppTitle;

  /// No description provided for @youAppBody.
  ///
  /// In en, this message translates to:
  /// **'Version, updates, account'**
  String get youAppBody;

  /// No description provided for @featureBoloHomeName.
  ///
  /// In en, this message translates to:
  /// **'Bolo Home'**
  String get featureBoloHomeName;

  /// No description provided for @featureBoloHomeDesc.
  ///
  /// In en, this message translates to:
  /// **'A device for your home that you talk to, with the same Bolo inside. It doesn\'t exist yet.'**
  String get featureBoloHomeDesc;

  /// No description provided for @homeDeviceConcept.
  ///
  /// In en, this message translates to:
  /// **'Design concept only. There is no device to buy or connect yet.'**
  String get homeDeviceConcept;

  /// No description provided for @homeDeviceHeadline.
  ///
  /// In en, this message translates to:
  /// **'The same Bolo, in your room'**
  String get homeDeviceHeadline;

  /// No description provided for @homeDevicePhoneEnough.
  ///
  /// In en, this message translates to:
  /// **'Bolo works fully on this phone. You will never need a device.'**
  String get homeDevicePhoneEnough;

  /// No description provided for @homeDeviceConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get homeDeviceConnection;

  /// No description provided for @homeDeviceNone.
  ///
  /// In en, this message translates to:
  /// **'No device connected'**
  String get homeDeviceNone;

  /// No description provided for @homeDevicePair.
  ///
  /// In en, this message translates to:
  /// **'Pair a device'**
  String get homeDevicePair;

  /// No description provided for @homeDevicePairNote.
  ///
  /// In en, this message translates to:
  /// **'Pairing isn\'t built yet.'**
  String get homeDevicePairNote;

  /// No description provided for @homeDeviceControls.
  ///
  /// In en, this message translates to:
  /// **'What you would control here'**
  String get homeDeviceControls;

  /// No description provided for @homeDeviceControlsNote.
  ///
  /// In en, this message translates to:
  /// **'These are only a design. None of them works today.'**
  String get homeDeviceControlsNote;

  /// No description provided for @homeDeviceRoom.
  ///
  /// In en, this message translates to:
  /// **'Name and room'**
  String get homeDeviceRoom;

  /// No description provided for @homeDeviceVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get homeDeviceVolume;

  /// No description provided for @homeDeviceVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice and language'**
  String get homeDeviceVoice;

  /// No description provided for @homeDeviceMic.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get homeDeviceMic;

  /// No description provided for @homeDeviceWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get homeDeviceWifi;

  /// No description provided for @homeDeviceShared.
  ///
  /// In en, this message translates to:
  /// **'What this device may know'**
  String get homeDeviceShared;

  /// No description provided for @homeDeviceActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get homeDeviceActivity;

  /// No description provided for @homeDeviceSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software version'**
  String get homeDeviceSoftware;

  /// No description provided for @homeDeviceRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get homeDeviceRestart;

  /// No description provided for @homeDeviceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get homeDeviceRemove;

  /// No description provided for @homeDevicePrinciples.
  ///
  /// In en, this message translates to:
  /// **'How we intend to build it'**
  String get homeDevicePrinciples;

  /// No description provided for @homeDevicePrincipleMute.
  ///
  /// In en, this message translates to:
  /// **'A real switch that cuts the microphone, which software can\'t turn back on.'**
  String get homeDevicePrincipleMute;

  /// No description provided for @homeDevicePrincipleShare.
  ///
  /// In en, this message translates to:
  /// **'Nothing personal is shared at first. You choose each item yourself.'**
  String get homeDevicePrincipleShare;

  /// No description provided for @homeDevicePrincipleMoney.
  ///
  /// In en, this message translates to:
  /// **'Money is confirmed only on your unlocked phone, never by voice alone.'**
  String get homeDevicePrincipleMoney;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Find any function'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchStart.
  ///
  /// In en, this message translates to:
  /// **'Good places to start'**
  String get searchStart;

  /// No description provided for @searchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Try another word.'**
  String get searchNothing;

  /// No description provided for @searchScanBody.
  ///
  /// In en, this message translates to:
  /// **'Add an expense from a photo of a receipt'**
  String get searchScanBody;

  /// No description provided for @exploreAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get exploreAll;

  /// No description provided for @exploreComing.
  ///
  /// In en, this message translates to:
  /// **'Planned for later'**
  String get exploreComing;

  /// No description provided for @homeAllFunctions.
  ///
  /// In en, this message translates to:
  /// **'All functions'**
  String get homeAllFunctions;

  /// No description provided for @homeBriefingOne.
  ///
  /// In en, this message translates to:
  /// **'You have 1 thing planned today.'**
  String get homeBriefingOne;

  /// No description provided for @homeBriefingMany.
  ///
  /// In en, this message translates to:
  /// **'You have {count} things planned today.'**
  String homeBriefingMany(String count);

  /// No description provided for @homeBriefingNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}, {time}.'**
  String homeBriefingNext(String title, String time);

  /// No description provided for @youPlansBody.
  ///
  /// In en, this message translates to:
  /// **'For you, for companies, for government'**
  String get youPlansBody;

  /// No description provided for @plansHeadline.
  ///
  /// In en, this message translates to:
  /// **'A Bolo for everyone'**
  String get plansHeadline;

  /// No description provided for @plansIntro.
  ///
  /// In en, this message translates to:
  /// **'Bolo is free today. The other plans are what we intend to build. None of them exists yet.'**
  String get plansIntro;

  /// No description provided for @plansNotice.
  ///
  /// In en, this message translates to:
  /// **'Nothing is for sale and no price has been set, so Bolo can\'t charge you anything today.'**
  String get plansNotice;

  /// No description provided for @planCurrent.
  ///
  /// In en, this message translates to:
  /// **'What you use now'**
  String get planCurrent;

  /// No description provided for @planFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planFree;

  /// No description provided for @planFreeWho.
  ///
  /// In en, this message translates to:
  /// **'For everyday life.'**
  String get planFreeWho;

  /// No description provided for @planFree1.
  ///
  /// In en, this message translates to:
  /// **'Tasks, reminders and notes by voice or text'**
  String get planFree1;

  /// No description provided for @planFree2.
  ///
  /// In en, this message translates to:
  /// **'Spending, debts, budgets and savings'**
  String get planFree2;

  /// No description provided for @planFree3.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on your phone'**
  String get planFree3;

  /// No description provided for @planPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get planPremium;

  /// No description provided for @planPremiumWho.
  ///
  /// In en, this message translates to:
  /// **'For people who want Bolo as an all-day assistant.'**
  String get planPremiumWho;

  /// No description provided for @planPremium1.
  ///
  /// In en, this message translates to:
  /// **'Longer, natural conversations with stronger AI'**
  String get planPremium1;

  /// No description provided for @planPremium2.
  ///
  /// In en, this message translates to:
  /// **'Help with long writing and documents'**
  String get planPremium2;

  /// No description provided for @planPremium3.
  ///
  /// In en, this message translates to:
  /// **'The same Bolo on several of your devices'**
  String get planPremium3;

  /// No description provided for @planBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get planBusiness;

  /// No description provided for @planBusinessWho.
  ///
  /// In en, this message translates to:
  /// **'For companies and teams.'**
  String get planBusinessWho;

  /// No description provided for @planBusiness1.
  ///
  /// In en, this message translates to:
  /// **'The company pays and gives seats to staff'**
  String get planBusiness1;

  /// No description provided for @planBusiness2.
  ///
  /// In en, this message translates to:
  /// **'Work accounts fully separate from personal ones'**
  String get planBusiness2;

  /// No description provided for @planBusiness3.
  ///
  /// In en, this message translates to:
  /// **'Members and rules managed on the web'**
  String get planBusiness3;

  /// No description provided for @planGov.
  ///
  /// In en, this message translates to:
  /// **'Government'**
  String get planGov;

  /// No description provided for @planGovWho.
  ///
  /// In en, this message translates to:
  /// **'For ministries, agencies and public services.'**
  String get planGovWho;

  /// No description provided for @planGov1.
  ///
  /// In en, this message translates to:
  /// **'Where data is kept is agreed in the contract'**
  String get planGov1;

  /// No description provided for @planGov2.
  ///
  /// In en, this message translates to:
  /// **'A record of who did what, and when'**
  String get planGov2;

  /// No description provided for @planGov3.
  ///
  /// In en, this message translates to:
  /// **'Works in Bangla, easy for everyone'**
  String get planGov3;

  /// No description provided for @listeningHint.
  ///
  /// In en, this message translates to:
  /// **'Listening for {language}. Pause when you\'re done, or tap stop.'**
  String listeningHint(String language);

  /// No description provided for @homeSignsTitle.
  ///
  /// In en, this message translates to:
  /// **'The same signs, in the app and at home'**
  String get homeSignsTitle;

  /// No description provided for @homeSignsNote.
  ///
  /// In en, this message translates to:
  /// **'Drawings only. Left: Bolo in this app. Right: how the device would show the same thing.'**
  String get homeSignsNote;

  /// No description provided for @homeSignReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get homeSignReady;

  /// No description provided for @homeSignReadyBody.
  ///
  /// In en, this message translates to:
  /// **'The device\'s light is almost off.'**
  String get homeSignReadyBody;

  /// No description provided for @homeSignListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get homeSignListening;

  /// No description provided for @homeSignListeningBody.
  ///
  /// In en, this message translates to:
  /// **'The ribbon lights up and follows your voice.'**
  String get homeSignListeningBody;

  /// No description provided for @homeSignThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get homeSignThinking;

  /// No description provided for @homeSignThinkingBody.
  ///
  /// In en, this message translates to:
  /// **'A light travels round the ribbon.'**
  String get homeSignThinkingBody;

  /// No description provided for @homeSignSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking'**
  String get homeSignSpeaking;

  /// No description provided for @homeSignSpeakingBody.
  ///
  /// In en, this message translates to:
  /// **'The ribbon breathes slowly.'**
  String get homeSignSpeakingBody;

  /// No description provided for @homeSignNeedsYou.
  ///
  /// In en, this message translates to:
  /// **'Needs your answer'**
  String get homeSignNeedsYou;

  /// No description provided for @homeSignNeedsYouBody.
  ///
  /// In en, this message translates to:
  /// **'The ribbon turns amber.'**
  String get homeSignNeedsYouBody;

  /// No description provided for @homeSignMicOff.
  ///
  /// In en, this message translates to:
  /// **'Microphone off'**
  String get homeSignMicOff;

  /// No description provided for @homeSignMicOffBody.
  ///
  /// In en, this message translates to:
  /// **'Only on the device: a red mark, from the real switch.'**
  String get homeSignMicOffBody;

  /// No description provided for @homeGroupEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get homeGroupEveryday;

  /// No description provided for @homeGroupPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get homeGroupPrivacy;

  /// No description provided for @homeGroupCare.
  ///
  /// In en, this message translates to:
  /// **'Looking after it'**
  String get homeGroupCare;

  /// No description provided for @voiceFailed.
  ///
  /// In en, this message translates to:
  /// **'The answer is on screen, but this phone\'s speech engine didn\'t play it. You → Assistant → Test Bolo\'s voice shows why.'**
  String get voiceFailed;

  /// No description provided for @voiceTest.
  ///
  /// In en, this message translates to:
  /// **'Test Bolo\'s voice'**
  String get voiceTest;

  /// No description provided for @voiceTestSentence.
  ///
  /// In en, this message translates to:
  /// **'Hello! If you can hear this, my voice is working.'**
  String get voiceTestSentence;

  /// No description provided for @micStarting.
  ///
  /// In en, this message translates to:
  /// **'Turning the microphone on…'**
  String get micStarting;

  /// No description provided for @pairPreviewOpen.
  ///
  /// In en, this message translates to:
  /// **'See how pairing would work'**
  String get pairPreviewOpen;

  /// No description provided for @pairPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Pairing preview'**
  String get pairPreviewTitle;

  /// No description provided for @pairPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview only. Bolo isn\'t looking for a device, and nothing here connects or is saved.'**
  String get pairPreviewNotice;

  /// No description provided for @pairNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get pairNext;

  /// No description provided for @pairBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get pairBack;

  /// No description provided for @pairClose.
  ///
  /// In en, this message translates to:
  /// **'Close preview'**
  String get pairClose;

  /// No description provided for @pairStep1.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get pairStep1;

  /// No description provided for @pairStep1Body.
  ///
  /// In en, this message translates to:
  /// **'Phone and device would be on the same home Wi-Fi. Bolo would explain each permission when it is needed. No account would be necessary.'**
  String get pairStep1Body;

  /// No description provided for @pairStep2.
  ///
  /// In en, this message translates to:
  /// **'Hold the button on the device'**
  String get pairStep2;

  /// No description provided for @pairStep2Body.
  ///
  /// In en, this message translates to:
  /// **'Pairing would open for five minutes, and the ribbon would show it. Someone who isn\'t in the room couldn\'t start it.'**
  String get pairStep2Body;

  /// No description provided for @pairStep3.
  ///
  /// In en, this message translates to:
  /// **'Scan the code on the device'**
  String get pairStep3;

  /// No description provided for @pairStep3Body.
  ///
  /// In en, this message translates to:
  /// **'It tells the phone which device to expect, so a different one couldn\'t take its place. Typing a short code would work too.'**
  String get pairStep3Body;

  /// No description provided for @pairStep4.
  ///
  /// In en, this message translates to:
  /// **'Prove that it\'s yours'**
  String get pairStep4;

  /// No description provided for @pairStep4Body.
  ///
  /// In en, this message translates to:
  /// **'The device would say a one-time code, and you would type it on the phone. A photo of the label wouldn\'t be enough.'**
  String get pairStep4Body;

  /// No description provided for @pairStep5.
  ///
  /// In en, this message translates to:
  /// **'Name it and choose what it may know'**
  String get pairStep5;

  /// No description provided for @pairStep5Body.
  ///
  /// In en, this message translates to:
  /// **'For example, \"Living room\". Nothing personal would be shared unless you switch it on, item by item.'**
  String get pairStep5Body;

  /// No description provided for @pairStep6.
  ///
  /// In en, this message translates to:
  /// **'That\'s the plan'**
  String get pairStep6;

  /// No description provided for @pairStep6Body.
  ///
  /// In en, this message translates to:
  /// **'The device would then appear in Bolo Home, with its real status. No device exists yet, so none is connected.'**
  String get pairStep6Body;

  /// No description provided for @pairStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String pairStepOf(String step, String total);

  /// No description provided for @savedNoAlarm.
  ///
  /// In en, this message translates to:
  /// **'Saved, but Android didn\'t accept the alarm, so it may not ring. Check Bolo\'s notification and alarm permission.'**
  String get savedNoAlarm;

  /// No description provided for @savedNoHistory.
  ///
  /// In en, this message translates to:
  /// **'The debt was updated, but this payment couldn\'t be added to its history.'**
  String get savedNoHistory;

  /// No description provided for @savedNoCalendar.
  ///
  /// In en, this message translates to:
  /// **'Saved in Bolo, but the calendar app couldn\'t be opened.'**
  String get savedNoCalendar;

  /// No description provided for @saveUncertain.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t confirm that this was saved. Tap Save again: it won\'t be added twice.'**
  String get saveUncertain;

  /// No description provided for @speakSavedProblem.
  ///
  /// In en, this message translates to:
  /// **'Saved, but please look at the note on the screen.'**
  String get speakSavedProblem;

  /// No description provided for @saveUncertainDebt.
  ///
  /// In en, this message translates to:
  /// **'I could not confirm this payment. Close this card and check the debt in Finance before trying again.'**
  String get saveUncertainDebt;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Bolo is locked'**
  String get lockTitle;

  /// No description provided for @lockBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your phone\'s fingerprint, face or PIN.'**
  String get lockBody;

  /// No description provided for @lockOpen.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockOpen;

  /// No description provided for @lockFailed.
  ///
  /// In en, this message translates to:
  /// **'Android didn\'t confirm that it\'s you. Try again, or restart the phone if it keeps happening.'**
  String get lockFailed;

  /// No description provided for @lockSetting.
  ///
  /// In en, this message translates to:
  /// **'Lock Bolo'**
  String get lockSetting;

  /// No description provided for @lockSettingBody.
  ///
  /// In en, this message translates to:
  /// **'Opening Bolo asks for your phone\'s own fingerprint, face or PIN. Bolo never sees it. Bolo is also hidden in recent apps.'**
  String get lockSettingBody;

  /// No description provided for @lockWhen.
  ///
  /// In en, this message translates to:
  /// **'Lock when I leave Bolo'**
  String get lockWhen;

  /// No description provided for @lockAfterNow.
  ///
  /// In en, this message translates to:
  /// **'Right away'**
  String get lockAfterNow;

  /// No description provided for @lockAfterOne.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get lockAfterOne;

  /// No description provided for @lockAfterFive.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes'**
  String get lockAfterFive;

  /// No description provided for @lockAfterThirty.
  ///
  /// In en, this message translates to:
  /// **'After 30 minutes'**
  String get lockAfterThirty;

  /// No description provided for @lockLimits.
  ///
  /// In en, this message translates to:
  /// **'Reminder notifications show their titles unless you hide them (You → Notifications). By voice, the torch, timer and similar still work while Bolo is locked; your records, messages and calls don\'t.'**
  String get lockLimits;

  /// No description provided for @lockIsOn.
  ///
  /// In en, this message translates to:
  /// **'Bolo is now locked with your phone\'s lock.'**
  String get lockIsOn;

  /// No description provided for @lockIsOff.
  ///
  /// In en, this message translates to:
  /// **'Bolo\'s lock is off.'**
  String get lockIsOff;

  /// No description provided for @lockNotChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed.'**
  String get lockNotChanged;

  /// No description provided for @lockNeedsScreenLock.
  ///
  /// In en, this message translates to:
  /// **'Set a PIN, pattern or password for the phone first (Android Settings → Security).'**
  String get lockNeedsScreenLock;

  /// No description provided for @devPlannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned screens'**
  String get devPlannedTitle;

  /// No description provided for @devPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview only. No Bolo device exists yet, so nothing here is real or connected.'**
  String get devPreviewNotice;

  /// No description provided for @devWouldShow.
  ///
  /// In en, this message translates to:
  /// **'What this page would show'**
  String get devWouldShow;

  /// No description provided for @devActionNote.
  ///
  /// In en, this message translates to:
  /// **'Disabled: this isn\'t built yet.'**
  String get devActionNote;

  /// No description provided for @devDashTitle.
  ///
  /// In en, this message translates to:
  /// **'My devices'**
  String get devDashTitle;

  /// No description provided for @devDashList.
  ///
  /// In en, this message translates to:
  /// **'Each device and its room'**
  String get devDashList;

  /// No description provided for @devDashListBody.
  ///
  /// In en, this message translates to:
  /// **'With its real status, read from the device itself.'**
  String get devDashListBody;

  /// No description provided for @devDashOffline.
  ///
  /// In en, this message translates to:
  /// **'When one can\'t be reached'**
  String get devDashOffline;

  /// No description provided for @devDashOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo would say when it was last seen and switch its controls off. It would never show an old state as live.'**
  String get devDashOfflineBody;

  /// No description provided for @devDashWaiting.
  ///
  /// In en, this message translates to:
  /// **'Things waiting for you'**
  String get devDashWaiting;

  /// No description provided for @devDashWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'What someone asked for in a room waits here until you confirm it on the unlocked phone.'**
  String get devDashWaitingBody;

  /// No description provided for @devDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Device details'**
  String get devDetailsTitle;

  /// No description provided for @devDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'Change name and room'**
  String get devDetailsAction;

  /// No description provided for @devDetailsSharedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing personal at first. You would switch each item on yourself, and could take it back.'**
  String get devDetailsSharedBody;

  /// No description provided for @devDetailsActivityBody.
  ///
  /// In en, this message translates to:
  /// **'The time and kind of each request, never the words.'**
  String get devDetailsActivityBody;

  /// No description provided for @devDetailsSoftwareBody.
  ///
  /// In en, this message translates to:
  /// **'The installed version, and an honest \"couldn\'t check\" when that is so.'**
  String get devDetailsSoftwareBody;

  /// No description provided for @devMicTitle.
  ///
  /// In en, this message translates to:
  /// **'Device microphone'**
  String get devMicTitle;

  /// No description provided for @devMicAction.
  ///
  /// In en, this message translates to:
  /// **'Turn the microphone off'**
  String get devMicAction;

  /// No description provided for @devMicSwitch.
  ///
  /// In en, this message translates to:
  /// **'A real switch on the device'**
  String get devMicSwitch;

  /// No description provided for @devMicSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'It would cut the microphone\'s power and show a red mark. The app could show this but never undo it.'**
  String get devMicSwitchBody;

  /// No description provided for @devMicBefore.
  ///
  /// In en, this message translates to:
  /// **'Before you call it'**
  String get devMicBefore;

  /// No description provided for @devMicBeforeBody.
  ///
  /// In en, this message translates to:
  /// **'It would listen only for its name, on the device. That sound would not be kept or sent.'**
  String get devMicBeforeBody;

  /// No description provided for @devMicAfter.
  ///
  /// In en, this message translates to:
  /// **'After you call it'**
  String get devMicAfter;

  /// No description provided for @devMicAfterBody.
  ///
  /// In en, this message translates to:
  /// **'The light would come on for as long as it listens. Recordings would not be kept.'**
  String get devMicAfterBody;

  /// No description provided for @devRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove a device'**
  String get devRemoveTitle;

  /// No description provided for @devRemoveOwner.
  ///
  /// In en, this message translates to:
  /// **'Only the owner, on this phone'**
  String get devRemoveOwner;

  /// No description provided for @devRemoveOwnerBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo would ask for your phone\'s lock first.'**
  String get devRemoveOwnerBody;

  /// No description provided for @devRemoveNow.
  ///
  /// In en, this message translates to:
  /// **'Its access would end at once'**
  String get devRemoveNow;

  /// No description provided for @devRemoveNowBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone would refuse the device from that moment. Your records on the phone would not change.'**
  String get devRemoveNowBody;

  /// No description provided for @devRemoveOffline.
  ///
  /// In en, this message translates to:
  /// **'If it is switched off'**
  String get devRemoveOffline;

  /// No description provided for @devRemoveOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo would say that its shared items are erased only when it is next online, not that they are already gone.'**
  String get devRemoveOfflineBody;

  /// No description provided for @privPhone.
  ///
  /// In en, this message translates to:
  /// **'What stays on this phone'**
  String get privPhone;

  /// No description provided for @privPhoneGuest.
  ///
  /// In en, this message translates to:
  /// **'Everything you save: reminders, tasks, money, debts, budgets, savings, notes, your name and what Bolo remembers.'**
  String get privPhoneGuest;

  /// No description provided for @privPhoneAccount.
  ///
  /// In en, this message translates to:
  /// **'Notes, income, repayment history, budgets, savings, your name and what Bolo remembers.'**
  String get privPhoneAccount;

  /// No description provided for @privPhoneSafe.
  ///
  /// In en, this message translates to:
  /// **'Android keeps other apps away from these. Bolo does not encrypt them a second time yet, so keep a lock on your phone.'**
  String get privPhoneSafe;

  /// No description provided for @privCloud.
  ///
  /// In en, this message translates to:
  /// **'What is in the cloud (Firebase)'**
  String get privCloud;

  /// No description provided for @privCloudGuest.
  ///
  /// In en, this message translates to:
  /// **'None of your new records. If you used a very early version of Bolo, its records were copied to this phone; the old copy in Firebase has not been deleted.'**
  String get privCloudGuest;

  /// No description provided for @privCloudAccount.
  ///
  /// In en, this message translates to:
  /// **'Your reminders, tasks, expenses and debts, in your account. Google\'s servers encrypt them, but this is not end-to-end encryption.'**
  String get privCloudAccount;

  /// No description provided for @privCloudId.
  ///
  /// In en, this message translates to:
  /// **'Bolo also gets a random Firebase ID when it opens and asks Firebase whether a new version exists. Your records are not part of that.'**
  String get privCloudId;

  /// No description provided for @privLeaves.
  ///
  /// In en, this message translates to:
  /// **'What leaves the phone, and when'**
  String get privLeaves;

  /// No description provided for @privLeavesSpeech.
  ///
  /// In en, this message translates to:
  /// **'Your voice: Bolo uses the phone\'s own speech recognition, usually Google\'s. It may send the sound to its maker to turn it into text. Bolo itself keeps no recording.'**
  String get privLeavesSpeech;

  /// No description provided for @privLeavesOnline.
  ///
  /// In en, this message translates to:
  /// **'Weather and Wikipedia, only if you turned online answers on: a city\'s location or a topic.'**
  String get privLeavesOnline;

  /// No description provided for @privLeavesNoAi.
  ///
  /// In en, this message translates to:
  /// **'No AI service is connected in this version.'**
  String get privLeavesNoAi;

  /// No description provided for @privLeavesAi.
  ///
  /// In en, this message translates to:
  /// **'The text of a request goes to Bolo\'s AI service so that it can be understood.'**
  String get privLeavesAi;

  /// No description provided for @privLeavesOther.
  ///
  /// In en, this message translates to:
  /// **'What you send yourself: a web search, a message, a shared location, or text for the AI keyboard\'s PC.'**
  String get privLeavesOther;

  /// No description provided for @privMic.
  ///
  /// In en, this message translates to:
  /// **'When the microphone is on'**
  String get privMic;

  /// No description provided for @privMicWhen.
  ///
  /// In en, this message translates to:
  /// **'After you tap the microphone, or for your answer to a question Bolo just asked. Bolo shows \"Microphone is on\" while it is.'**
  String get privMicWhen;

  /// No description provided for @privMicWake.
  ///
  /// In en, this message translates to:
  /// **'With hands-free on, it also listens for \"Hey Bolo\". That happens on the phone, isn\'t recorded, and shows a notification you can stop it from.'**
  String get privMicWake;

  /// No description provided for @privPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get privPermissions;

  /// No description provided for @privPermissionsBody.
  ///
  /// In en, this message translates to:
  /// **'Each one is optional and asked for when you first need it. Calls, SMS, calendar and location are read only when you ask, and not kept. Two things run in the background only if you switch them on: transaction SMS alerts and WhatsApp reply help, which can keep recent chats encrypted on this phone.'**
  String get privPermissionsBody;

  /// No description provided for @privPermissionsOpen.
  ///
  /// In en, this message translates to:
  /// **'See permissions'**
  String get privPermissionsOpen;

  /// No description provided for @privBackup.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get privBackup;

  /// No description provided for @privBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Bolo makes a backup only when you ask, in a file and place you choose. With a password it is encrypted; without one, anyone with the file can read it. A lost password can\'t be recovered.'**
  String get privBackupBody;

  /// No description provided for @privBackupOpen.
  ///
  /// In en, this message translates to:
  /// **'Open backup'**
  String get privBackupOpen;

  /// No description provided for @privLeaving.
  ///
  /// In en, this message translates to:
  /// **'If you uninstall Bolo or change phones'**
  String get privLeaving;

  /// No description provided for @privLeavingGuest.
  ///
  /// In en, this message translates to:
  /// **'You have no account here, so there is nothing to sign out of. Uninstalling Bolo or clearing its data deletes your records for good. Make a backup first.'**
  String get privLeavingGuest;

  /// No description provided for @privLeavingAccount.
  ///
  /// In en, this message translates to:
  /// **'Uninstalling removes what is only on this phone (see above); what is in your account stays in Firebase. You can sign out under App and account, but this version can\'t sign in again. Make a backup first.'**
  String get privLeavingAccount;

  /// No description provided for @cardNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet. Check it first.'**
  String get cardNotSaved;

  /// No description provided for @notifyHidden.
  ///
  /// In en, this message translates to:
  /// **'Open Bolo to see it'**
  String get notifyHidden;

  /// No description provided for @notifyHideTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide text in notifications'**
  String get notifyHideTitle;

  /// No description provided for @notifyHideBody.
  ///
  /// In en, this message translates to:
  /// **'Reminders still ring, but show only \"Open Bolo to see it\".'**
  String get notifyHideBody;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accountType;

  /// No description provided for @accountTypeGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest (no account)'**
  String get accountTypeGuest;

  /// No description provided for @accountTypeEmail.
  ///
  /// In en, this message translates to:
  /// **'Email account'**
  String get accountTypeEmail;

  /// No description provided for @accountStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get accountStatus;

  /// No description provided for @accountStatusIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountStatusIn;

  /// No description provided for @accountStatusGuest.
  ///
  /// In en, this message translates to:
  /// **'Nothing to sign out of or delete online'**
  String get accountStatusGuest;

  /// No description provided for @accountWhere.
  ///
  /// In en, this message translates to:
  /// **'Reminders, tasks, expenses and debts are in your account (Firebase). Notes, income, repayment history, budgets and savings are only on this phone; a backup file covers those.'**
  String get accountWhere;

  /// No description provided for @accountUnderstood.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get accountUnderstood;

  /// No description provided for @accountLost.
  ///
  /// In en, this message translates to:
  /// **'You are no longer signed in to your account, so Bolo shows this phone\'s guest records. Nothing was deleted: your account\'s records are still in Firebase. This version can\'t sign in again yet.'**
  String get accountLost;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteNotYet.
  ///
  /// In en, this message translates to:
  /// **'Bolo can\'t delete an account yet. It has to be done by a server so that nothing is left behind, and that part isn\'t running. Signing out or uninstalling does not delete your account.'**
  String get accountDeleteNotYet;

  /// No description provided for @accountDeleteCloud.
  ///
  /// In en, this message translates to:
  /// **'When it is ready, it will permanently delete your reminders, tasks, expenses and debts in Firebase, and the account itself. It will need the internet.'**
  String get accountDeleteCloud;

  /// No description provided for @accountDeletePhone.
  ///
  /// In en, this message translates to:
  /// **'Notes, income, budgets, savings, your name and what Bolo remembers are on this phone. You can remove those now by clearing Bolo\'s data or uninstalling it. That can\'t be undone.'**
  String get accountDeletePhone;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutBusy.
  ///
  /// In en, this message translates to:
  /// **'Signing out…'**
  String get signOutBusy;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of your account?'**
  String get signOutTitle;

  /// No description provided for @signOutNoReturn.
  ///
  /// In en, this message translates to:
  /// **'This version of Bolo has no sign-in screen. After signing out you can\'t open your account again until an update adds one.'**
  String get signOutNoReturn;

  /// No description provided for @signOutCloud.
  ///
  /// In en, this message translates to:
  /// **'Your reminders, tasks, expenses and debts stay in your account and are not deleted, but you won\'t see them here. Their alarms on this phone are switched off.'**
  String get signOutCloud;

  /// No description provided for @signOutPhone.
  ///
  /// In en, this message translates to:
  /// **'Notes, income, budgets and savings you made with this account stay on this phone but are hidden too. Your name, settings and what Bolo remembers stay visible.'**
  String get signOutPhone;

  /// No description provided for @signOutAgree.
  ///
  /// In en, this message translates to:
  /// **'I understand that I can\'t sign in again with this version'**
  String get signOutAgree;

  /// No description provided for @signOutBackupFirst.
  ///
  /// In en, this message translates to:
  /// **'Back up first'**
  String get signOutBackupFirst;

  /// No description provided for @signOutDone.
  ///
  /// In en, this message translates to:
  /// **'You are signed out. Nothing was deleted.'**
  String get signOutDone;

  /// No description provided for @signOutNoAccount.
  ///
  /// In en, this message translates to:
  /// **'You are not signed in to an account.'**
  String get signOutNoAccount;

  /// No description provided for @signOutLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock first, then sign out. You are still signed in.'**
  String get signOutLocked;

  /// No description provided for @signOutUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Some changes may not have reached your account yet. Connect to the internet and try again. You are still signed in.'**
  String get signOutUnsaved;

  /// No description provided for @signOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign out. You are still signed in and nothing was deleted.'**
  String get signOutFailed;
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
