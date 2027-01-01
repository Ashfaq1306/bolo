// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'বলো';

  @override
  String get greetingMorning => 'শুভ সকাল';

  @override
  String get greetingAfternoon => 'শুভ দুপুর';

  @override
  String get greetingEvening => 'শুভ সন্ধ্যা';

  @override
  String get greetingNight => 'শুভ রাত্রি';

  @override
  String tapToSpeak(String name) {
    return '$name-কে ট্যাপ করে বলুন';
  }

  @override
  String get orbLabel => 'ভয়েস ইনপুট। শোনা শুরু বা বন্ধ করতে ডাবল ট্যাপ করুন।';

  @override
  String get listening => 'শুনছি…';

  @override
  String get thinking => 'বুঝছি…';

  @override
  String get typeInstead => 'লিখে দিন';

  @override
  String get inputHint =>
      'যেমন: কাল সকাল ১০টায় ভাড়া দেওয়ার কথা মনে করিয়ে দিও';

  @override
  String get send => 'পাঠান';

  @override
  String get micUnavailable => 'কথা শোনার সেবা পাওয়া যায়নি। লিখে দিতে পারেন।';

  @override
  String get heardNothing => 'কিছু শুনতে পাইনি। আবার বলবেন?';

  @override
  String get offlineSaved =>
      'ইন্টারনেট নেই। ইনবক্সে রাখা হলো, পরে প্রসেস করতে পারবেন।';

  @override
  String get quotaExceeded =>
      'আজকের ভয়েস কমান্ডের সীমা শেষ। হাতে লিখে যোগ করতে পারেন।';

  @override
  String get notUnderstood => 'ঠিক বুঝতে পারিনি। নিচ থেকে ধরন বেছে নিন।';

  @override
  String get serverError =>
      'বলোর সার্ভার সাড়া দেয়নি। কিছু সেভ হয়নি। আবার চেষ্টা করুন, বা কার্ডটা নিজে লিখুন।';

  @override
  String get tooLong => 'লেখাটি অনেক বড় (সর্বোচ্চ ৫০০ অক্ষর)।';

  @override
  String get notSignedIn =>
      'এখনও সংযোগ হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।';

  @override
  String get heard => 'শুনেছি';

  @override
  String get navToday => 'আজ';

  @override
  String get navTasks => 'কাজ';

  @override
  String get navMoney => 'টাকা';

  @override
  String get navSettings => 'সেটিংস';

  @override
  String get intentReminder => 'রিমাইন্ডার';

  @override
  String get intentTask => 'কাজ';

  @override
  String get intentExpense => 'খরচ';

  @override
  String get intentReceivable => 'আমি পাব';

  @override
  String get intentPayable => 'আমি দেব';

  @override
  String get intentSettle => 'পরিশোধ হয়েছে';

  @override
  String get intentSummary => 'সারাংশ';

  @override
  String get intentUnknown => 'ধরন বেছে নিন';

  @override
  String get fieldTitle => 'বিষয়';

  @override
  String get fieldNote => 'নোট';

  @override
  String get fieldAmount => 'পরিমাণ (৳)';

  @override
  String get fieldPerson => 'কার সাথে';

  @override
  String get fieldCategory => 'খাত';

  @override
  String get fieldDate => 'তারিখ';

  @override
  String get fieldTime => 'সময়';

  @override
  String get fieldRemindBefore => 'এক দিন আগে মনে করিয়ে দিও';

  @override
  String get fieldRepeat => 'পুনরাবৃত্তি';

  @override
  String get repeatNone => 'একবার';

  @override
  String get repeatDaily => 'প্রতিদিন';

  @override
  String get repeatWeekly => 'প্রতি সপ্তাহে';

  @override
  String get noDate => 'তারিখ নেই';

  @override
  String get pickDate => 'তারিখ বাছুন';

  @override
  String get pickTime => 'সময় বাছুন';

  @override
  String get save => 'সেভ করুন';

  @override
  String get confirm => 'নিশ্চিত করুন';

  @override
  String get cancel => 'বাতিল';

  @override
  String get undo => 'ফিরিয়ে নিন';

  @override
  String get saved => 'সেভ হয়েছে';

  @override
  String get delete => 'মুছুন';

  @override
  String get financialNote =>
      'টাকার হিসাব: “নিশ্চিত করুন” না চাপলে কিছুই সেভ হবে না।';

  @override
  String get largeAmountTitle => 'বড় অঙ্ক';

  @override
  String largeAmountBody(String amount) {
    return '$amount। আপনি কি নিশ্চিত যে এটি ঠিক?';
  }

  @override
  String get ambiguityAmPm => 'সকাল নাকি বিকাল/রাত? সময়টি দেখে নিন।';

  @override
  String get ambiguityRelativeDay => 'কোন দিন বোঝালেন? দেখে নিন।';

  @override
  String get ambiguityRelativeWeek => 'এই সপ্তাহ নাকি পরের সপ্তাহ? দেখে নিন।';

  @override
  String get ambiguityMissingDate => 'একটি তারিখ বেছে নিন।';

  @override
  String get problemMissingTitle => 'বিষয়টি লিখুন';

  @override
  String get problemMissingAmount => 'সঠিক পরিমাণ লিখুন';

  @override
  String get problemMissingPerson => 'ব্যক্তির নাম লিখুন';

  @override
  String get problemMissingDate => 'তারিখ ও সময় বেছে নিন';

  @override
  String get problemTimeInPast => 'এই সময়টি পেরিয়ে গেছে';

  @override
  String get pickEntryToSettle => 'কোন হিসাবটি পরিশোধ হলো?';

  @override
  String get noOpenEntries => 'এই নামে কোনো খোলা হিসাব নেই।';

  @override
  String get catFood => 'খাবার';

  @override
  String get catTransport => 'যাতায়াত';

  @override
  String get catBills => 'বিল';

  @override
  String get catShopping => 'কেনাকাটা';

  @override
  String get catHealth => 'স্বাস্থ্য';

  @override
  String get catEducation => 'পড়াশোনা';

  @override
  String get catMobile => 'মোবাইল রিচার্জ';

  @override
  String get catFamily => 'পরিবার';

  @override
  String get catOther => 'অন্যান্য';

  @override
  String get todayTitle => 'আজ';

  @override
  String get spentToday => 'আজ খরচ';

  @override
  String get spentMonth => 'এই মাসে';

  @override
  String get toReceive => 'পাব';

  @override
  String get toPay => 'দেব';

  @override
  String get remindersToday => 'আজকের রিমাইন্ডার';

  @override
  String get dueTasks => 'বাকি ও সময় পেরোনো কাজ';

  @override
  String nothingToday(String name) {
    return 'আজকের জন্য এখনও কিছু নেই। $name-কে ট্যাপ করে কিছু বলুন।';
  }

  @override
  String get tasksTitle => 'কাজ';

  @override
  String get remindersTitle => 'রিমাইন্ডার';

  @override
  String get noTasks => 'কোনো বাকি কাজ নেই';

  @override
  String get noReminders => 'সামনে কোনো রিমাইন্ডার নেই';

  @override
  String get addManually => 'যোগ করুন';

  @override
  String get due => 'শেষ সময়';

  @override
  String get overdue => 'সময় পেরিয়েছে';

  @override
  String get expensesTitle => 'এই মাসের খরচ';

  @override
  String get ledgerTitle => 'পাওনা-দেনা';

  @override
  String get settle => 'পরিশোধ হয়েছে';

  @override
  String settleConfirm(String person, String amount) {
    return '$person · $amount পরিশোধ হয়েছে বলে চিহ্নিত করবেন?';
  }

  @override
  String get noExpenses => 'এই মাসে কোনো খরচ লেখা হয়নি';

  @override
  String get noLedger => 'কারও কাছে কোনো পাওনা-দেনা নেই!';

  @override
  String get settingsTitle => 'সেটিংস';

  @override
  String get language => 'অ্যাপের ভাষা';

  @override
  String get speechLanguage => 'কথা বলার ভাষা';

  @override
  String get summaryTime => 'দৈনিক সারাংশের নোটিফিকেশন';

  @override
  String get off => 'বন্ধ';

  @override
  String get account => 'অ্যাকাউন্ট';

  @override
  String get anonymousWarning =>
      'আপনার অ্যাকাউন্ট এখনও সুরক্ষিত নয়। অ্যাপ মুছে ফেললে ডেটা হারিয়ে যাবে।';

  @override
  String get secureAccount => 'ইমেইল দিয়ে সুরক্ষিত করুন';

  @override
  String get email => 'ইমেইল';

  @override
  String get password => 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)';

  @override
  String accountSecured(String email) {
    return 'সুরক্ষিত: $email';
  }

  @override
  String get privacy => 'গোপনীয়তা';

  @override
  String get privacyBody =>
      'বলো কখনও অডিও রেকর্ড করে না। আপনি যা বলেন তার লেখাটি শুধু বোঝার জন্য একটি AI সেবায় পাঠানো হয়, সংরক্ষণ করা হয় না। আপনার হিসাব শুধু আপনিই দেখতে পান।';

  @override
  String get privacyBodyOnDevice =>
      'আপনার অনুরোধ এই ফোনেই বোঝা হয়; এই ভার্সনে কোনো এআই সেবা যুক্ত নেই। বলো কোনো রেকর্ড রাখে না। বিস্তারিত নিচে।';

  @override
  String get inbox => 'ইনবক্স';

  @override
  String get inboxEmpty => 'কিছু অপেক্ষায় নেই';

  @override
  String get process => 'প্রসেস করুন';

  @override
  String get signInFailed =>
      'সংযোগ করা যায়নি। ইন্টারনেট চালু করে আবার চেষ্টা করুন।';

  @override
  String get retry => 'আবার চেষ্টা';

  @override
  String get summaryNotificationTitle => 'আজকের সারাংশ';

  @override
  String summaryNotificationBody(String tasks, String spent) {
    return '$tasksটি কাজ বাকি · খরচ $spent';
  }

  @override
  String get notificationsOff => 'রিমাইন্ডার পেতে নোটিফিকেশন চালু করুন।';

  @override
  String get enable => 'চালু করুন';

  @override
  String speakExpense(String amount, String category) {
    return '$category-এ $amount খরচ। সেভ করব?';
  }

  @override
  String speakReminder(String when, String title) {
    return '$when মনে করিয়ে দেব: $title। ঠিক আছে?';
  }

  @override
  String speakTask(String title) {
    return 'নতুন কাজ: $title। সেভ করব?';
  }

  @override
  String speakReceivable(String person, String amount) {
    return '$person আপনাকে $amount দেবে। নিশ্চিত করুন।';
  }

  @override
  String speakPayable(String person, String amount) {
    return 'আপনি $person-কে $amount দেবেন। নিশ্চিত করুন।';
  }

  @override
  String speakSettle(String person) {
    return '$person-এর কোন হিসাবটি পরিশোধ হলো?';
  }

  @override
  String get speakUnknown => 'দুঃখিত, বুঝতে পারিনি। ধরনটি বেছে নিন।';

  @override
  String get speakSaved => 'হয়ে গেছে, সেভ করেছি!';

  @override
  String get voiceReplies => 'ভয়েস উত্তর (বলো কথা বলবে)';

  @override
  String get voiceUnavailable =>
      'এই ফোনে এই ভাষার ভয়েস ইনস্টল করা নেই। সেটিংস → টেক্সট-টু-স্পিচ থেকে ইনস্টল করুন।';

  @override
  String get pickContact => 'কন্টাক্ট থেকে বাছুন';

  @override
  String get addToCalendar => 'ফোনের ক্যালেন্ডারেও যোগ করুন';

  @override
  String get scanReceipt => 'রসিদ স্ক্যান';

  @override
  String get scanNoText =>
      'কোনো লেখা পড়া যায়নি। ভালো আলোতে আবার চেষ্টা করুন, অথবা হাতে লিখুন।';

  @override
  String get scanFailed => 'এই ফোনে স্ক্যান কাজ করেনি। হাতে লিখে যোগ করুন।';

  @override
  String get scanHint =>
      'ফোনেই পড়া হয়েছে, ছবিটি সাথে সাথে মুছে ফেলা হয়েছে। পরিমাণটি দেখে নিন।';

  @override
  String get devicePowers => 'ফোনের সুবিধা';

  @override
  String get devicePowersBody =>
      'আপনি যা বলবেন আর “আপনি → ফোনের অনুমতি”-তে যা দেবেন, বলো শুধু সেটুকুই ব্যবহার করে। ফোনের কাজ (টর্চ, ভলিউম, এলার্ম, ব্যাটারি, উজ্জ্বলতা, স্ক্রিনশট…) ফোনেই বোঝা হয়, কোথাও পাঠানো হয় না। কল, এসএমএস, নোটিফিকেশন, ক্যালেন্ডার, লোকেশন আর স্ক্রিনের লেখা শুধু আপনি জিজ্ঞেস করলে ফোনেই পড়া হয়, কখনো আপলোড হয় না। কল, মেসেজ আর অন্য অ্যাপে বোতাম চাপার আগে সবসময় আপনাকে জিজ্ঞেস করা হয়; WhatsApp মেসেজ বা SMS আপনি নিশ্চিত করলে স্ক্রিন কন্ট্রোল চালু থাকলে বলো Send চাপে, না থাকলে আপনি চাপেন। টাকা পাঠানো, পাসওয়ার্ড বা OTP-র কাজ বলো কখনো করে না। ব্যাকগ্রাউন্ডে বলো শুধু নিজের নাম শোনে (হ্যান্ডস-ফ্রি চালু থাকলে) আর আপনি চালু করলে লেনদেনের এসএমএস খেয়াল করে; দুটোতেই নোটিফিকেশন দেখায়।';

  @override
  String get updateTitle => 'নতুন আপডেট এসেছে';

  @override
  String updateBody(String version) {
    return 'বলো $version তৈরি। আপনার তথ্য আপনার অ্যাকাউন্টে নিরাপদ থাকবে।';
  }

  @override
  String get updateMandatoryBody =>
      'বলো ব্যবহার চালিয়ে যেতে এই আপডেটটি দরকার।';

  @override
  String get updateNow => 'আপডেট করুন';

  @override
  String get updateLater => 'পরে';

  @override
  String get updateHowTo =>
      'নতুন ভার্সন ব্রাউজারে ডাউনলোড হবে। ফাইলটি খুলে Install চাপুন (Android জিজ্ঞেস করলে \"Install unknown apps\" চালু করুন)।';

  @override
  String get updateOpenFailed => 'ডাউনলোড লিংক খোলা যায়নি।';

  @override
  String get checkUpdates => 'আপডেট আছে কিনা দেখুন';

  @override
  String get upToDate => 'আপনার কাছে সর্বশেষ ভার্সন আছে।';

  @override
  String appVersion(String version) {
    return 'ভার্সন $version';
  }

  @override
  String get offlineParserNote =>
      'ফোনেই বোঝা হয়েছে (AI সংযুক্ত নেই)। বিস্তারিত দেখে নিন।';

  @override
  String get nothingPlannedToday => 'আজ কোনো রিমাইন্ডার বা কাজ নেই।';

  @override
  String get exactAlarmTitle => 'রিমাইন্ডার ঠিক সময়ে বাজবে?';

  @override
  String get exactAlarmBody =>
      'Android রিমাইন্ডার কয়েক মিনিট দেরিতে দিতে পারে। পরের স্ক্রিনে বলোর জন্য \"Allow setting alarms and reminders\" চালু করুন, তাহলে ঠিক সময়ে বাজবে।';

  @override
  String get exactAlarmOpen => 'চালু করুন';

  @override
  String get intentCall => 'কল';

  @override
  String get intentPlay => 'গান';

  @override
  String get intentOpen => 'অ্যাপ খোলা';

  @override
  String speakCall(String name) {
    return '$name-কে কল করছি।';
  }

  @override
  String speakPlay(String query) {
    return 'চালাচ্ছি: $query।';
  }

  @override
  String speakOpen(String app) {
    return '$app খুলছি।';
  }

  @override
  String get wakeGreeting => 'জি, বলুন।';

  @override
  String get needUnlock => 'আগে ফোনটা আনলক করুন।';

  @override
  String appNotFound(String app) {
    return '\"$app\" নামে কোনো অ্যাপ পাইনি।';
  }

  @override
  String get playFailed => 'এই ফোনে কোনো গানের অ্যাপ বা YouTube পাইনি।';

  @override
  String get callWho => 'কাকে কল করবো?';

  @override
  String get callButton => 'কল';

  @override
  String callNoMatch(String name) {
    return 'কন্টাক্টে \"$name\" নামে কাউকে পাইনি।';
  }

  @override
  String get callTypeNumber => 'অথবা নম্বর লিখুন';

  @override
  String get contactsPermissionNeeded =>
      'নাম দিয়ে খুঁজতে বলোকে কন্টাক্ট দেখার অনুমতি দিন। অথবা নিচ থেকে বাছুন।';

  @override
  String callConfirmQuestion(String name) {
    return '$name-কে কল করবো?';
  }

  @override
  String get callDialerNote =>
      'কল করার অনুমতি নেই, তাই নম্বরসহ ডায়ালার খোলা হলো।';

  @override
  String get lockedHint =>
      'ফোন লক করা আছে: বলো শুধু শুনছে। আনলক না করা পর্যন্ত আপনার তথ্য লুকানো থাকবে।';

  @override
  String get assistantTitle => 'সহকারী';

  @override
  String get assistantName => 'সহকারীর নাম';

  @override
  String get assistantNameHint =>
      'এই নামে ডাকবেন। ইংরেজি অক্ষরে লিখুন, যেমন Bolo, Robi, Mina।';

  @override
  String get assistantNameInvalid => '২–২০টি ইংরেজি অক্ষর ব্যবহার করুন।';

  @override
  String get assistantNameUnknown =>
      'অফলাইন শোনার ব্যবস্থা এই শব্দটি চেনে না, তাই শুনতে পাবে না। অন্য নাম দিন (যেমন Bolo, Robi, Mina, Jarvis)।';

  @override
  String handsFree(String name) {
    return '\"$name\" বললে সাড়া দেবে';
  }

  @override
  String handsFreeBody(String name) {
    return 'স্ক্রিন বন্ধ বা লক থাকলেও \"$name\" বলুন। শোনা হয় এই ফোনেই; কিছুই রেকর্ড বা পাঠানো হয় না।';
  }

  @override
  String get sensitivity => 'নাম কতটা সহজে শুনবে';

  @override
  String get sensLow => 'কম';

  @override
  String get sensNormal => 'স্বাভাবিক';

  @override
  String get sensHigh => 'বেশি';

  @override
  String get allowLockScreen => 'লক স্ক্রিনে আসতে দিন';

  @override
  String get allowButton => 'অনুমতি দিন';

  @override
  String get allowedLabel => 'চালু';

  @override
  String get handsFreeLimits =>
      'শুধু ডাকটুকু বলুন, তারপর বলোর জন্য একটু থামুন। অন্য অ্যাপ চালানোর সময় বলো নিজে থেকে খোলে না: নোটিফিকেশন দেখায়, আপনি ট্যাপ করলে তবেই মাইক চালু হয়। কল চলার সময় বা অন্য অ্যাপ রেকর্ড করলে শোনা বন্ধ থাকে। ফোন চালু থাকলে কাজ করবে (স্ক্রিন বন্ধ বা লক থাকলেও), ফোন পুরো বন্ধ থাকলে নয়। ব্যাটারি একটু বেশি লাগবে এবং একটি স্থায়ী নোটিফিকেশন থাকবে। ফোন রিস্টার্ট বা বলো আপডেটের পর একটা নোটিফিকেশন আসবে: ট্যাপ করলেই আবার চালু। ভালোভাবে শোনার জন্য “আপনি → ফোনের অনুমতি” থেকে “ব্যাকগ্রাউন্ডে চালু থাকা” চালু করুন।';

  @override
  String assistantCanDo(String name) {
    return 'বলে দেখুন: \"$name, আম্মুকে কল দাও\", \"টর্চ জ্বালাও\", \"সকাল ৬টায় এলার্ম দাও\", \"আম্মুকে WhatsApp-এ মেসেজ দাও\", \"ব্যাটারি কত?\", \"১০ মিনিটের টাইমার\", \"ইউটিউব খোলো\"।';
  }

  @override
  String get micPermission =>
      'মাইক্রোফোনের অনুমতি লাগবে। সেটিংস › অ্যাপ › বলো › অনুমতি থেকে চালু করুন।';

  @override
  String get micBusy =>
      'মাইক্রোফোন ব্যস্ত বা কোনো শব্দ পাচ্ছে না। মাইক ব্যবহার করছে এমন অ্যাপ বন্ধ করুন (বা ব্লুটুথ বিচ্ছিন্ন করুন), তারপর আবার চেষ্টা করুন।';

  @override
  String get micStopped =>
      'জরুরি বন্ধ চালু আছে, তাই মাইক বন্ধ। AI কিবোর্ড ও রিপ্লাই থেকে আবার চালু করুন।';

  @override
  String get speechLanguageUnavailable =>
      'এই ফোনের কথা চেনার সেবা এই ভাষা বোঝে না। Google-এর স্পিচ সেবা ইনস্টল বা আপডেট করুন, অথবা সেটিংসে কথা বলার ভাষা বদলান।';

  @override
  String get speechNetwork =>
      'এই ফোনে কথা চিনতে ইন্টারনেট লাগে। সংযোগ দেখুন, অথবা লিখে দিন।';

  @override
  String get speechServiceError =>
      'ফোনের কথা চেনার সেবায় সমস্যা হয়েছে। আবার চেষ্টা করুন।';

  @override
  String get notRecognized =>
      'শুনেছি, কিন্তু কথাগুলো বুঝতে পারিনি। আবার বলবেন?';

  @override
  String get voiceCheck => 'ভয়েস পরীক্ষা';

  @override
  String get voiceCheckHint =>
      'এই ফোনে কথা বলে কাজ না হলে এটি চালান এবং রিপোর্টটি বলো টিমকে পাঠান। এতে কোনো রেকর্ডিং বা ব্যক্তিগত তথ্য নেই।';

  @override
  String get voiceCheckRun => 'ভয়েস পরীক্ষা চালান';

  @override
  String get voiceCheckCopy => 'রিপোর্ট কপি করুন';

  @override
  String get voiceCheckCopied => 'রিপোর্ট কপি হয়েছে';

  @override
  String get guestLocalOnly =>
      'আপনার তথ্য শুধু এই ফোনে সংরক্ষিত আছে। অ্যাপ মুছে ফেললে বা অ্যাপের ডেটা ক্লিয়ার করলে তা আর ফেরত পাওয়া যাবে না। অ্যাকাউন্টে ব্যাকআপ ও সিঙ্ক পরের আপডেটে আসছে।';

  @override
  String get migrationRunning => 'আপনার তথ্য এই ফোনে আনা হচ্ছে…';

  @override
  String migrationDone(String count) {
    return 'আপনার তথ্য এখন এই ফোনে: $countটি আইটেম আনা হয়েছে।';
  }

  @override
  String get migrationCacheOnly => 'ইন্টারনেট পেলে বাকি আইটেমগুলো আনা হবে।';

  @override
  String get migrationFailed =>
      'আগের তথ্য আনা শেষ করা যায়নি। বলো আবার চেষ্টা করবে; কিছুই মুছে ফেলা হয়নি।';

  @override
  String get dbOpenFailed =>
      'বলো এই ফোনে তার তথ্য খুলতে পারেনি। কিছুই মুছে ফেলা হয়নি। অ্যাপটি বন্ধ করে আবার খুলুন।';

  @override
  String get accountUnavailableTitle =>
      'বলো আপনার অ্যাকাউন্ট যাচাই করতে পারেনি';

  @override
  String get accountUnavailableBody =>
      'কিছুই মুছে ফেলা হয়নি। আপনার অ্যাকাউন্ট থাকলে নতুন কিছু যোগ করার আগে আবার চেষ্টা করুন। অ্যাকাউন্ট ছাড়া বলো ব্যবহার করলে চালিয়ে যেতে পারেন।';

  @override
  String get accountUnavailableRetry => 'আবার চেষ্টা করুন';

  @override
  String get accountUnavailableTrying => 'চেষ্টা হচ্ছে…';

  @override
  String get accountUnavailableContinue => 'অ্যাকাউন্ট ছাড়া চালিয়ে যান';

  @override
  String get yes => 'হ্যাঁ';

  @override
  String get no => 'না';

  @override
  String get contactWhich => 'কোন কন্টাক্ট?';

  @override
  String contactNoMatch(String name) {
    return '\"$name\" খুঁজে পাইনি। একটা কন্টাক্ট বেছে নিন বা নিচে লিখুন।';
  }

  @override
  String get typeEmail => 'অথবা ইমেইল ঠিকানা লিখুন';

  @override
  String get skipEmailAddress => 'ঠিকানা ছাড়াই এগোন';

  @override
  String rememberChoice(String alias) {
    return 'মনে রাখো: \"$alias\" মানে এই কন্টাক্ট';
  }

  @override
  String get emailDraftTitle => 'ইমেইলের খসড়া';

  @override
  String get emailDraftNote =>
      'খসড়াটি বলো ফোনেই লিখেছে (AI নয়)। দেখে নিন: এটা আপনার ইমেইল অ্যাপে খুলবে, আর সেখানে Send না চাপলে কিছুই যাবে না।';

  @override
  String get emailTo => 'প্রাপক';

  @override
  String get emailSubject => 'বিষয়';

  @override
  String get emailBody => 'লেখা';

  @override
  String get openInEmailApp => 'ইমেইল অ্যাপে খুলুন';

  @override
  String get sayYesOrNo => 'শুনছি… হ্যাঁ বা না বলুন';

  @override
  String get memoryTitle => 'মনে রাখা';

  @override
  String get memoryEmpty =>
      'এখনো কিছু মনে রাখা হয়নি। \"আমি মা বললে … বুঝবে\" বলে বলো-কে শিখিয়ে দিন কে কে।';

  @override
  String get memoryHint =>
      'শুধু এই ফোনে রাখা থাকে। সঠিক কন্টাক্ট খুঁজতে বলো এটা ব্যবহার করে।';

  @override
  String get memoryForget => 'ভুলে যাও';

  @override
  String get memoryClear => 'সব ভুলে যাও';

  @override
  String get defaultAssistantTitle => 'ডিফল্ট অ্যাসিস্ট্যান্ট';

  @override
  String get defaultAssistantOn =>
      'বলো এই ফোনের অ্যাসিস্ট্যান্ট: Home বাটন চেপে ধরে (বা অ্যাসিস্ট্যান্ট জেসচারে) খুলুন।';

  @override
  String get defaultAssistantOff =>
      'Home বাটন চেপে ধরলে (বা অ্যাসিস্ট্যান্ট জেসচারে) বলো খুলবে, এমন সেট করুন।';

  @override
  String get defaultAssistantSet => 'সেট করুন';

  @override
  String speechLanguageChip(String language) {
    return 'কথা বলবেন: $language';
  }

  @override
  String get speechLanguageChipHint =>
      'বলো কোন ভাষায় শুনবে। বদলাতে ট্যাপ করুন। অ্যাপের ভাষা আলাদা (উপরে ডানে)।';

  @override
  String get speechLanguageHelp =>
      'বলোকে যে ভাষায় বলবেন। অ্যাপের ভাষা থেকে আলাদা হতে পারে: যেমন অ্যাপ ইংরেজিতে, কথা বাংলায়।';

  @override
  String get tryAgain => 'আবার বলুন';

  @override
  String get editTranscript => 'যা শুনেছি তা ঠিক করুন';

  @override
  String get correctByVoice => 'মুখে বলে ঠিক করুন';

  @override
  String get correctionNotUnderstood =>
      'পরিবর্তনটা বুঝিনি। কার্ডে নিজে ঠিক করে নিতে পারেন।';

  @override
  String get intentLedger => 'কে কাকে দেবে?';

  @override
  String get problemMissingDirection => 'কে কাকে দেবে, বেছে নিন।';

  @override
  String get whoOwesPrompt =>
      'কে কাকে দেবে বুঝতে পারিনি, তাই আন্দাজ করিনি। নিচে বেছে নিন।';

  @override
  String speakWhoOwes(String person, String amount) {
    return '$person-এর সাথে $amount: কে কাকে দেবে? কার্ডে বেছে নিন।';
  }

  @override
  String ledgerTheyOweYou(String person) {
    return '$person আপনাকে দেবে';
  }

  @override
  String ledgerYouOweThem(String person) {
    return 'আপনি $person-কে দেবেন';
  }

  @override
  String get moneySome => 'কিছু টাকা';

  @override
  String get languageOnboardingTitle => 'ভাষা বেছে নিন';

  @override
  String get languageOnboardingBody =>
      'অ্যাপের ভাষা আর বলোকে যে ভাষায় বলবেন, দুটো আলাদা হতে পারে। যেমন মেনু ইংরেজিতে, কথা বাংলায়। পরে সেটিংসে দুটোই বদলাতে পারবেন।';

  @override
  String get onboardingWelcome => 'বলোতে স্বাগতম';

  @override
  String get onboardingPrivacy =>
      'অ্যাকাউন্ট ছাড়া আপনার সব তথ্য শুধু এই ফোনেই থাকে। বলো কখনো অডিও রেকর্ড করে না।';

  @override
  String get languageOnboardingContinue => 'চালিয়ে যান';

  @override
  String get profileTitle => 'আপনি আর বলো';

  @override
  String get profileHint =>
      'শুধু এই ফোনে থাকে। শুভেচ্ছা জানানোর সময় বলো আপনার নাম ব্যবহার করে।';

  @override
  String get profileName => 'আপনার নাম';

  @override
  String get profileNameNone =>
      'দেওয়া নেই। বলুন “আমার নাম …”, অথবা ট্যাপ করে লিখুন।';

  @override
  String get profileNameEdit => 'বলো আপনাকে কী নামে ডাকবে?';

  @override
  String get profileNameInvalid => 'অক্ষর দিয়ে ১–3 শব্দ লিখুন (সর্বোচ্চ ৩০)।';

  @override
  String get profileCity => 'আবহাওয়ার শহর';

  @override
  String get onlineAnswers => 'অনলাইন উত্তর';

  @override
  String get onlineAnswersHint =>
      'আবহাওয়া Open-Meteo থেকে (শুধু শহরের নাম যায়) আর ছোট উত্তর উইকিপিডিয়া থেকে (শুধু প্রশ্নের বিষয়টা যায়)। আর কিছুই ফোন থেকে যায় না। বন্ধ থাকলে ইন্টারনেটে যাওয়ার আগে বলো জিজ্ঞেস করবে।';

  @override
  String get navHome => 'হোম';

  @override
  String get navPlan => 'পরিকল্পনা';

  @override
  String get navFinance => 'টাকা';

  @override
  String get navExplore => 'এক্সপ্লোর';

  @override
  String get navYou => 'আপনি';

  @override
  String get statusAvailable => 'চালু আছে';

  @override
  String get statusBeta => 'বেটা';

  @override
  String get statusComingSoon => 'শিগগির আসছে';

  @override
  String get statusRequiresSetup => 'চালু করতে হবে';

  @override
  String get statusUnavailable => 'পাওয়া যাবে না';

  @override
  String get statusExplainAvailable => 'এটা এখনই কাজ করে।';

  @override
  String get statusExplainBeta =>
      'এটা কাজ করে, তবে এখনো পরীক্ষামূলক। ভরসা করার আগে ফলাফল দেখে নিন।';

  @override
  String get statusExplainComingSoon =>
      'এটা পরিকল্পনায় আছে, এখনো কাজ করে না। এর জন্য কিছু চালু করা হয়নি, আর এর কারণে আপনার কোনো তথ্য কোথাও পাঠানো হয় না।';

  @override
  String get statusExplainRequiresSetup =>
      'কিছু একটা চালু করলে তবেই এটা কাজ করবে।';

  @override
  String get statusExplainUnavailable =>
      'এই ফোনে বা বলোর এই ভার্সনে এটা পাওয়া যাবে না।';

  @override
  String get setupOnlineAnswers =>
      'আপনি → আপনি আর বলো থেকে অনলাইন উত্তর চালু করুন। শুধু শহরের নাম বা প্রশ্নের বিষয় পাঠানো হয়; আপনার হিসাব, কন্টাক্ট বা আগের কথা কখনো নয়।';

  @override
  String get featureOpen => 'খুলুন';

  @override
  String get featureOpenSettings => 'সেটিংস খুলুন';

  @override
  String get featureAskBolo => 'বলোকে বলুন';

  @override
  String get featureTrySaying => 'বলে দেখুন';

  @override
  String get featurePermissionsTitle => 'যে অনুমতি লাগবে';

  @override
  String get featurePermissionsNote =>
      'ফিচারটা প্রথমবার ব্যবহার করার সময়ই শুধু বলো এগুলো চাইবে, এখানে দেখানোর কারণে নয়।';

  @override
  String get permMicrophone => 'মাইক্রোফোন';

  @override
  String get permNotifications => 'নোটিফিকেশন';

  @override
  String get permContacts => 'কন্টাক্ট';

  @override
  String get permCamera => 'ক্যামেরা';

  @override
  String get permCalendar => 'ক্যালেন্ডার';

  @override
  String get permFiles => 'ফাইল';

  @override
  String get groupPlan => 'পরিকল্পনা';

  @override
  String get groupFinance => 'টাকা-পয়সা';

  @override
  String get groupKnowledge => 'জ্ঞান ও ডকুমেন্ট';

  @override
  String get groupCommunication => 'যোগাযোগ';

  @override
  String get groupEveryday => 'প্রতিদিনের সাহায্য';

  @override
  String get groupLearning => 'শেখা ও নিজেকে গড়া';

  @override
  String get groupBusiness => 'কাজ ও ব্যবসা';

  @override
  String get groupYou => 'আপনি';

  @override
  String get comingToBolo => 'বলোতে আসছে';

  @override
  String get exploreIntro =>
      'বলো এখন কী পারে, আর কী আসছে। \'শিগগির আসছে\' লেখা জিনিসগুলো এখনো কাজ করে না।';

  @override
  String get homeTryAsking => 'জিজ্ঞেস করে দেখুন';

  @override
  String get homeSuggestToday => 'আজ কী কী কাজ আছে?';

  @override
  String get homeSuggestSpent => 'এই মাসে কত খরচ হয়েছে?';

  @override
  String get homeSuggestExpense => 'রিকশা ভাড়া ৫০ টাকা';

  @override
  String get homeSuggestRemind =>
      'কাল সকাল ১০টায় করিমকে ফোন করতে মনে করিয়ে দিও';

  @override
  String get homeExploreLink => 'বলো কী কী পারে দেখুন';

  @override
  String get featureTasksName => 'কাজের তালিকা';

  @override
  String get featureTasksDesc =>
      'মুখে বলে বা হাতে লিখে কাজ যোগ করুন, শেষ তারিখসহ; শেষ হলে টিক দিন।';

  @override
  String get featureRemindersName => 'রিমাইন্ডার';

  @override
  String get featureRemindersDesc =>
      'একবার, প্রতিদিন বা প্রতি সপ্তাহের রিমাইন্ডার; ইন্টারনেট ছাড়াও এই ফোনে বাজবে।';

  @override
  String get featureUpcomingName => 'সামনে যা আছে';

  @override
  String get featureUpcomingDesc =>
      'বাকি থাকা রিমাইন্ডার ও কাজ, কোনটার সময় পার হয়ে গেছে তাসহ।';

  @override
  String get featureDailyPlannerName => 'দিনের পরিকল্পনা';

  @override
  String get featureDailyPlannerDesc =>
      'এক নজরে আজ: কী সময় পার হয়ে গেছে, আজ কখন কী আছে সময় ধরে, আর যেকোনো সময়ের কাজ। শুধু আপনার নিজের রিমাইন্ডার ও কাজ থেকে। বলোকে \"আমার দিনটা সাজিয়ে দাও\" বললেও হবে।';

  @override
  String get featureCalendarName => 'ক্যালেন্ডার';

  @override
  String get featureCalendarDesc =>
      'রিমাইন্ডার ও কাজ ক্যালেন্ডারে দেখা। আপাতত রিমাইন্ডারের কার্ড থেকে ফোনের ক্যালেন্ডারেও যোগ করা যায়।';

  @override
  String get featureNotesName => 'নোট';

  @override
  String get featureNotesDesc =>
      'ছোট নোট লিখুন, দরকারিগুলো উপরে রাখুন, খুঁজে নিন; অথবা বলুন \"নোট করো: …\", সেভ করার আগে দেখে নেবেন। শুধু এই ফোনে থাকে।';

  @override
  String get featureRoutinesName => 'রুটিন';

  @override
  String get featureRoutinesDesc =>
      'নিয়মিত করা কয়েকটা কাজ একসাথে, যেমন সকালের রুটিন।';

  @override
  String get featureHabitsName => 'অভ্যাস';

  @override
  String get featureHabitsDesc => 'যে অভ্যাস গড়তে চান, দিনে দিনে তার হিসাব।';

  @override
  String get featureGoalsName => 'লক্ষ্য';

  @override
  String get featureGoalsDesc => 'নিজের লক্ষ্য ঠিক করে ছোট ছোট ধাপে ভাগ করা।';

  @override
  String get featureCompletedName => 'শেষ হওয়া কাজ';

  @override
  String get featureCompletedDesc =>
      'যে কাজ আর রিমাইন্ডার শেষ করেছেন, নতুনগুলো আগে। শেষ করা কাজ আবার বাকি করা যায়।';

  @override
  String get featureExpensesName => 'খরচ';

  @override
  String get featureExpensesDesc =>
      'কী খরচ করলেন বলুন বা লিখুন। বলো একটা কার্ড দেখায়, আপনি নিশ্চিত করলে তবেই রাখে।';

  @override
  String get featureDebtsName => 'পাওনা-দেনা';

  @override
  String get featureDebtsDesc =>
      'কার কাছে আপনি পাবেন আর কাকে আপনি দেবেন। বলো কখনো আন্দাজে দিক ঠিক করে না: অস্পষ্ট হলে আপনিই বেছে নেন।';

  @override
  String get featureFinanceOverviewName => 'সারসংক্ষেপ';

  @override
  String get featureFinanceOverviewDesc =>
      'এ মাসের খরচ আর পাওনা-দেনা, আপনার নিজের হিসাব থেকে।';

  @override
  String get featureSpendingCategoriesName => 'খরচের ধরন';

  @override
  String get featureSpendingCategoriesDesc => 'এ মাসের খরচ, ধরন অনুযায়ী।';

  @override
  String get featureIncomeName => 'আয়';

  @override
  String get featureIncomeDesc =>
      'যে টাকা পান তা লিখে রাখুন: বেতন, বিক্রি, ফ্রিল্যান্স, উপহার। আপনি নিশ্চিত করলে তবেই রাখা হয়, আর এই ফোনেই থাকে।';

  @override
  String get featureRepaymentsName => 'কিস্তিতে শোধ';

  @override
  String get featureRepaymentsDesc =>
      'ধারের কিছু অংশ শোধের হিসাব। যা বাকি থাকে তা কমে, আর প্রতিটি শোধ হিসাবের ইতিহাসে থাকে।';

  @override
  String get featureBudgetsName => 'বাজেট';

  @override
  String get featureBudgetsDesc =>
      'কোনো ধরনের খরচ বা সব খরচের জন্য মাসিক সীমা ঠিক করুন, আর দেখুন এ মাস কেমন যাচ্ছে। সীমার কাছে গেলে বা পার হলে বলো জানায়; খরচ কখনো আটকায় না।';

  @override
  String get featureSavingsGoalsName => 'সঞ্চয়ের লক্ষ্য';

  @override
  String get featureSavingsGoalsDesc =>
      'কোনো কিছুর জন্য জমান: লক্ষ্য ঠিক করুন, টাকা রাখুন বা তুলুন (প্রতিবার নিশ্চিত করে), অগ্রগতি দেখুন। বলো শুধু হিসাব রাখে, টাকা সরায় না।';

  @override
  String get featureMonthlyReportsName => 'মাসিক রিপোর্ট';

  @override
  String get featureMonthlyReportsDesc =>
      'প্রতি মাসের আয়, ধরন অনুযায়ী খরচ, কত রইল আর শোধের হিসাব, আপনার নিজের হিসাব থেকে এই ফোনেই।';

  @override
  String get featureFinanceInsightsName => 'খরচের ধারা';

  @override
  String get featureFinanceInsightsDesc =>
      'আপনার খরচের ধরন-ধারণ, এই ফোনেই হিসাব করে।';

  @override
  String get featureKnowledgeBaseName => 'নোট ও জ্ঞানভাণ্ডার';

  @override
  String get featureKnowledgeBaseDesc =>
      'যা জানছেন তা এক জায়গায় গুছিয়ে রাখা।';

  @override
  String get featureDocumentStorageName => 'ডকুমেন্ট';

  @override
  String get featureDocumentStorageDesc => 'দরকারি ডকুমেন্ট বলোতে রাখা।';

  @override
  String get featureDocumentSummariesName => 'ডকুমেন্টের সারাংশ';

  @override
  String get featureDocumentSummariesDesc =>
      'লম্বা ডকুমেন্টের ছোট সারাংশ। এর জন্য একটা AI সার্ভিস লাগবে, যা যুক্ত করা হয়নি।';

  @override
  String get featureDocumentQaName => 'ডকুমেন্ট থেকে প্রশ্নোত্তর';

  @override
  String get featureDocumentQaDesc =>
      'আপনার বেছে নেওয়া ডকুমেন্ট থেকে প্রশ্নের উত্তর।';

  @override
  String get featurePdfAssistantName => 'PDF সহায়তা';

  @override
  String get featurePdfAssistantDesc => 'PDF পড়া, খোঁজা আর বোঝা।';

  @override
  String get featureFileOrganizationName => 'ফাইল গোছানো';

  @override
  String get featureFileOrganizationDesc => 'ফাইল সাজানো আর আবার খুঁজে পাওয়া।';

  @override
  String get featureReadingListsName => 'পড়ার তালিকা';

  @override
  String get featureReadingListsDesc => 'পরে পড়ার জন্য রেখে দেওয়া।';

  @override
  String get featureEmailAssistName => 'ইমেইল লেখা';

  @override
  String get featureEmailAssistDesc =>
      'বলো ফোনেই একটা সাধারণ খসড়া লেখে। ইমেইল অ্যাপে খোলার আগে আপনি দেখে ঠিক করে নেন।';

  @override
  String get featureEmailAssistExample =>
      'স্যারকে কালকের ক্লাস নিয়ে একটা ইমেইল লেখো';

  @override
  String get featureMessageDraftingName => 'মেসেজ';

  @override
  String get featureMessageDraftingDesc =>
      'কাউকে কী লিখবেন বলুন। বলো WhatsApp বা SMS-এ লেখাটা খুলে দেয়, পাঠান আপনি।';

  @override
  String get featureMessageDraftingExample => 'করিমকে মেসেজ দাও আমি আসছি';

  @override
  String get featureContactShortcutsName => 'কল ও কন্টাক্ট';

  @override
  String get featureContactShortcutsDesc =>
      'নাম বলে কল করুন, আর বলোকে শিখিয়ে দিন \"আম্মু\" কে।';

  @override
  String get featureContactShortcutsExample => 'আম্মুকে কল দাও';

  @override
  String get featureMeetingPrepName => 'মিটিংয়ের প্রস্তুতি';

  @override
  String get featureMeetingPrepDesc => 'মিটিংয়ের আগে আলোচ্যসূচি আর নোট।';

  @override
  String get featureCommunicationOrganizerName => 'যোগাযোগ গোছানো';

  @override
  String get featureCommunicationOrganizerDesc =>
      'কাকে উত্তর দিতে হবে তার হিসাব রাখা।';

  @override
  String get featureCalculationsName => 'হিসাব-নিকাশ';

  @override
  String get featureCalculationsDesc => 'মুখে বলা ছোট হিসাব, ফোনেই করা।';

  @override
  String get featureCalculationsExample => '২৫০ গুণ ১২ কত?';

  @override
  String get featureWebResearchName => 'ওয়েবে খোঁজ';

  @override
  String get featureWebResearchDesc =>
      'বলো আগে আপনাকে জিজ্ঞেস করে, তারপর ব্রাউজারে খোঁজ খুলে দেয়।';

  @override
  String get featureWebResearchExample => 'ঢাকা মেট্রোর সময়সূচি সার্চ করো';

  @override
  String get featureGeneralQuestionsName => 'ছোট প্রশ্নের উত্তর';

  @override
  String get featureGeneralQuestionsDesc =>
      'উইকিপিডিয়া থেকে \"কে…\" আর \"কী…\" প্রশ্নের উত্তর। খোলামেলা কথোপকথনের জন্য AI সহকারী লাগবে, যা যুক্ত করা হয়নি।';

  @override
  String get featureGeneralQuestionsExample => 'রবীন্দ্রনাথ ঠাকুর কে?';

  @override
  String get featureWeatherName => 'আবহাওয়া';

  @override
  String get featureWeatherDesc =>
      'আপনার শহরের আজ ও কালকের আবহাওয়া, Open-Meteo থেকে।';

  @override
  String get featureWeatherExample => 'কাল কি বৃষ্টি হবে?';

  @override
  String get featureTranslationName => 'অনুবাদ';

  @override
  String get featureTranslationDesc => 'বাংলা আর ইংরেজির মধ্যে অনুবাদ।';

  @override
  String get featureConversionsName => 'সময় ও একক রূপান্তর';

  @override
  String get featureConversionsDesc =>
      'টাইম জোন, দৈর্ঘ্য, ওজনসহ নানা একক রূপান্তর।';

  @override
  String get featureLocalDiscoveryName => 'কাছাকাছি জায়গা';

  @override
  String get featureLocalDiscoveryDesc =>
      'কাছের দোকান, ফার্মেসি আর সেবা খুঁজে পাওয়া।';

  @override
  String get featureTravelPlanningName => 'ভ্রমণ পরিকল্পনা';

  @override
  String get featureTravelPlanningDesc =>
      'ভ্রমণ, পথ আর কী সাথে নেবেন তার পরিকল্পনা।';

  @override
  String get featureShoppingResearchName => 'কেনাকাটার খোঁজ';

  @override
  String get featureShoppingResearchDesc => 'কেনার আগে পণ্য আর দাম তুলনা।';

  @override
  String get featureStudyPlannerName => 'পড়ার পরিকল্পনা';

  @override
  String get featureStudyPlannerDesc => 'পরীক্ষার আগে পড়ার সময় ভাগ করা।';

  @override
  String get featureLearningGoalsName => 'শেখার লক্ষ্য';

  @override
  String get featureLearningGoalsDesc =>
      'কী শিখতে চান ঠিক করে তার অগ্রগতি দেখা।';

  @override
  String get featureExplanationsName => 'সহজ ব্যাখ্যা';

  @override
  String get featureExplanationsDesc =>
      'যেকোনো বিষয় ধাপে ধাপে সহজ করে বোঝানো।';

  @override
  String get featureLanguagePracticeName => 'ভাষা অনুশীলন';

  @override
  String get featureLanguagePracticeDesc =>
      'বলোর সাথে ইংরেজি বা বাংলা বলার অনুশীলন।';

  @override
  String get featureReadingProgressName => 'পড়ার অগ্রগতি';

  @override
  String get featureReadingProgressDesc => 'যে বই পড়ছেন তার হিসাব রাখা।';

  @override
  String get featurePersonalGrowthName => 'নিজেকে গড়া';

  @override
  String get featurePersonalGrowthDesc =>
      'যেমন মানুষ হতে চান, সেদিকে ছোট ছোট পদক্ষেপ।';

  @override
  String get featureBusinessOrganizerName => 'ব্যবসা গোছানো';

  @override
  String get featureBusinessOrganizerDesc =>
      'কাজ আর ব্যবসার তথ্য গুছিয়ে রাখা।';

  @override
  String get featureMeetingNotesName => 'মিটিংয়ের নোট';

  @override
  String get featureMeetingNotesDesc => 'মিটিংয়ের নোট আর করণীয়।';

  @override
  String get featureProfessionalWritingName => 'অফিশিয়াল লেখা';

  @override
  String get featureProfessionalWritingDesc => 'চিঠি, আবেদনপত্র আর রিপোর্ট।';

  @override
  String get featureProjectPlanningName => 'প্রজেক্ট পরিকল্পনা';

  @override
  String get featureProjectPlanningDesc => 'প্রজেক্টকে ধাপ আর কাজে ভাগ করা।';

  @override
  String get featureWorkTasksName => 'অফিসের কাজ';

  @override
  String get featureWorkTasksDesc =>
      'অফিসের কাজ ব্যক্তিগত কাজ থেকে আলাদা রাখা।';

  @override
  String get featureSmallBusinessName => 'ছোট ব্যবসার সহায়তা';

  @override
  String get featureSmallBusinessDesc =>
      'ছোট দোকানের বিক্রি, মালপত্র আর ক্রেতার বাকি।';

  @override
  String get featureProfileName => 'প্রোফাইল';

  @override
  String get featureProfileDesc => 'আপনার নাম আর আবহাওয়ার শহর, এই ফোনেই রাখা।';

  @override
  String get featureLanguagesName => 'অ্যাপের ভাষা';

  @override
  String get featureLanguagesDesc => 'পুরো অ্যাপ বাংলায় না ইংরেজিতে।';

  @override
  String get featureSpeakingName => 'কথা বলা ও কণ্ঠ';

  @override
  String get featureSpeakingDesc =>
      'আপনি কোন ভাষায় বলবেন, আর বলো জোরে উত্তর দেবে কি না।';

  @override
  String get featurePersonalizationName => 'সহকারীর নাম ও হ্যান্ডস-ফ্রি';

  @override
  String get featurePersonalizationDesc =>
      'সহকারীর নাম বদলান, আর নাম ধরে ডেকে চালু করুন।';

  @override
  String get featureMemoryName => 'মনে রাখা';

  @override
  String get featureMemoryDesc =>
      'আপনি বলোকে যা শিখিয়েছেন, যেমন \"আম্মু\" কে। এই ফোনেই থাকে, যখন খুশি মুছতে পারেন। দীর্ঘমেয়াদি AI মেমরি তৈরি হয়নি।';

  @override
  String get featureNotificationsName => 'নোটিফিকেশন';

  @override
  String get featureNotificationsDesc =>
      'রিমাইন্ডারের এলার্ম আর দৈনিক সারাংশের সময়।';

  @override
  String get featureSecurityPrivacyName => 'গোপনীয়তা ও নিরাপত্তা';

  @override
  String get featureSecurityPrivacyDesc =>
      'কী ফোনেই থাকে, আর লক করা স্ক্রিনে বলো কী করে।';

  @override
  String get featureAccountName => 'অ্যাকাউন্ট';

  @override
  String get featureAccountDesc =>
      'অতিথি হিসেবে আপনার সব হিসাব শুধু এই ফোনে থাকে।';

  @override
  String get featureAboutName => 'বলো সম্পর্কে';

  @override
  String get featureAboutDesc => 'ভার্সন আর আপডেট।';

  @override
  String get featurePersonalityName => 'সহকারীর ধরন';

  @override
  String get featurePersonalityDesc =>
      'বলো কীভাবে কথা বলবে: সংক্ষেপে না বিস্তারিত, আনুষ্ঠানিক না সহজভাবে।';

  @override
  String get featureConnectedServicesName => 'যুক্ত সেবা';

  @override
  String get featureConnectedServicesDesc =>
      'আপনার অনুমতি নিয়েই ইমেইল বা ক্যালেন্ডারের মতো সেবা যুক্ত করা। এখন কিছুই যুক্ত নেই।';

  @override
  String get featurePlansName => 'প্ল্যান';

  @override
  String get featurePlansDesc =>
      'বলো এখন বিনামূল্যে ব্যবহার করা যায়। প্ল্যান বা দাম এখনো ঠিক হয়নি।';

  @override
  String get featureDataManagementName => 'আপনার ডেটা';

  @override
  String get featureDataManagementDesc =>
      'এক ধাপে সব হিসাব এক্সপোর্ট বা মুছে ফেলা।';

  @override
  String get featureHelpName => 'সাহায্য ও সহায়তা';

  @override
  String get featureHelpDesc =>
      'নির্দেশিকা আর টিমের সাথে যোগাযোগের উপায়। আপাতত বলোকে জিজ্ঞেস করুন \"তুমি কী কী পারো?\"';

  @override
  String get plannerToday => 'আজ';

  @override
  String get plannerAnytime => 'যেকোনো সময়';

  @override
  String get plannerEmpty =>
      'আজকের জন্য কিছু নেই। একটা কাজ বা রিমাইন্ডার যোগ করুন, অথবা বলোকে বলুন।';

  @override
  String get plannerHighPriority => 'জরুরি';

  @override
  String get notesNew => 'নতুন নোট';

  @override
  String get notesEdit => 'নোট বদলান';

  @override
  String get notesHint => 'নোট লিখুন…';

  @override
  String get notesEmpty => 'এখনো কোনো নোট নেই। লিখতে + চাপুন।';

  @override
  String get notesSearch => 'নোট খুঁজুন';

  @override
  String get notesNoMatch => 'মেলে এমন কোনো নোট নেই।';

  @override
  String get notesPin => 'উপরে রাখুন';

  @override
  String get notesUnpin => 'উপর থেকে সরান';

  @override
  String get notesPinned => 'উপরে রাখা';

  @override
  String get notesDeleteConfirm => 'নোটটা মুছে ফেলবেন?';

  @override
  String get notesDeleted => 'নোট মুছে ফেলা হয়েছে';

  @override
  String get notesLocalOnly =>
      'নোট শুধু এই ফোনে থাকে। কোথাও ব্যাকআপ বা সিঙ্ক হয় না।';

  @override
  String get notesDiscardTitle => 'পরিবর্তনগুলো বাদ দেবেন?';

  @override
  String get notesDiscard => 'বাদ দিন';

  @override
  String get notesKeepEditing => 'লিখতে থাকুন';

  @override
  String get completedTasks => 'শেষ করা কাজ';

  @override
  String get completedReminders => 'শেষ হওয়া রিমাইন্ডার';

  @override
  String get completedEmpty =>
      'এখনো কিছু শেষ হয়নি। যে কাজ আর রিমাইন্ডারে টিক দেবেন, সেগুলো এখানে দেখাবে।';

  @override
  String get completedRestore => 'আবার বাকি করুন';

  @override
  String get completedRestored => 'কাজের তালিকায় ফিরিয়ে আনা হলো';

  @override
  String get completedShowingLatest => 'সর্বশেষ ১০০টি দেখানো হচ্ছে।';

  @override
  String plannerTomorrow(String count) {
    return 'কাল: $countটি পরিকল্পনা';
  }

  @override
  String completedOn(String date) {
    return 'শেষ হয়েছে $date';
  }

  @override
  String get intentIncome => 'আয়';

  @override
  String get problemOverpayment => 'এই হিসাবে যত বাকি আছে, এটা তার চেয়ে বেশি।';

  @override
  String get incSalary => 'বেতন';

  @override
  String get incBusiness => 'ব্যবসা / বিক্রি';

  @override
  String get incFreelance => 'ফ্রিল্যান্স';

  @override
  String get incGift => 'উপহার';

  @override
  String get incOther => 'অন্যান্য';

  @override
  String get repaymentAmountLabel => 'কত টাকা শোধ হলো (পুরোটা হলে খালি রাখুন)';

  @override
  String get incomeThisMonth => 'এ মাসের আয়';

  @override
  String get incomeEmpty => 'এ মাসে কোনো আয় লেখা নেই।';

  @override
  String get addIncome => 'আয় যোগ করুন';

  @override
  String get recordPayment => 'শোধ লিখুন';

  @override
  String get paymentHistory => 'শোধের হিসাব';

  @override
  String get paymentHistoryEmpty => 'এখনো কোনো শোধ লেখা হয়নি।';

  @override
  String get paymentSettled => 'পুরো শোধ';

  @override
  String get financeLocalNote => 'আয় আর শোধের হিসাব শুধু এই ফোনে থাকে।';

  @override
  String get reportIncome => 'আয়';

  @override
  String get reportSpent => 'খরচ';

  @override
  String get reportNet => 'আয় বাদ খরচ';

  @override
  String get reportByCategory => 'ধরন অনুযায়ী খরচ';

  @override
  String get reportIncomeBySource => 'উৎস অনুযায়ী আয়';

  @override
  String get reportRepaidToYou => 'আপনাকে শোধ করেছে';

  @override
  String get reportYouRepaid => 'আপনি শোধ করেছেন';

  @override
  String get reportBiggest => 'সবচেয়ে বড় খরচ';

  @override
  String get reportEmpty => 'এই মাসে কিছু লেখা নেই।';

  @override
  String get reportMonth => 'মাস';

  @override
  String speakIncome(String amount, String category) {
    return '$amount আয় ($category)। সেভ করব?';
  }

  @override
  String speakRepayment(String person, String amount) {
    return '$person-এর হিসাবে $amount শোধ। কোনটা?';
  }

  @override
  String partialRepaymentNote(String paid, String remaining) {
    return 'এটা $paid আংশিক শোধ হিসেবে লেখা হবে। বাকি থাকবে $remaining।';
  }

  @override
  String paidSoFar(String amount) {
    return 'এ পর্যন্ত শোধ: $amount';
  }

  @override
  String get budgetsEmpty =>
      'এখনো কোনো বাজেট নেই। কোনো ধরনের খরচের জন্য, বা সব খরচের জন্য মাসিক সীমা ঠিক করুন।';

  @override
  String get budgetSet => 'বাজেট ঠিক করুন';

  @override
  String get budgetEdit => 'বাজেট বদলান';

  @override
  String get budgetAll => 'সব খরচ';

  @override
  String get budgetCategory => 'ধরন';

  @override
  String get budgetLimit => 'মাসিক সীমা';

  @override
  String get budgetNear => 'সীমার কাছাকাছি';

  @override
  String get budgetHonest =>
      'বাজেট খরচ আটকায় না। আপনার লেখা খরচ থেকে দেখায় এ মাস কেমন যাচ্ছে।';

  @override
  String get budgetDeleteConfirm => 'বাজেটটা মুছে ফেলবেন?';

  @override
  String get savingsEmpty =>
      'এখনো কোনো সঞ্চয়ের লক্ষ্য নেই। একটা যোগ করুন, যখন পারেন টাকা রাখুন।';

  @override
  String get savingsNewGoal => 'নতুন লক্ষ্য';

  @override
  String get savingsGoalName => 'কীসের জন্য জমাচ্ছেন?';

  @override
  String get savingsTarget => 'লক্ষ্যের পরিমাণ';

  @override
  String get savingsDeadline => 'কবে নাগাদ (ঐচ্ছিক)';

  @override
  String get savingsReached => 'লক্ষ্য পূরণ';

  @override
  String get savingsAddMoney => 'টাকা রাখুন';

  @override
  String get savingsTakeOut => 'টাকা তুলুন';

  @override
  String get savingsTooMuch => 'এই লক্ষ্যে যত জমা আছে, এটা তার চেয়ে বেশি।';

  @override
  String get savingsHistory => 'ইতিহাস';

  @override
  String get savingsHistoryEmpty => 'এখনো কিছু রাখা হয়নি।';

  @override
  String get savingsDeleteConfirm => 'লক্ষ্য আর তার ইতিহাস মুছে ফেলবেন?';

  @override
  String get savingsHonest =>
      'এটা শুধু হিসাব রাখে। বলো কোনো ব্যাংক বা ওয়ালেটে টাকা সরায় না।';

  @override
  String get reportSaved => 'সঞ্চয়ে রাখা';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$limit-এর মধ্যে $spent খরচ';
  }

  @override
  String budgetLeft(String amount) {
    return 'বাকি $amount';
  }

  @override
  String budgetOver(String amount) {
    return '$amount বেশি খরচ';
  }

  @override
  String savingsSavedOf(String saved, String target) {
    return '$target-এর মধ্যে $saved জমেছে';
  }

  @override
  String savingsBy(String date) {
    return '$date-এর মধ্যে';
  }

  @override
  String savingsConfirmIn(String amount, String goal) {
    return '“$goal”-এ $amount রাখবেন?';
  }

  @override
  String savingsConfirmOut(String amount, String goal) {
    return '“$goal” থেকে $amount তুলবেন?';
  }

  @override
  String get aiTitle => 'AI কিবোর্ড ও রিপ্লাই';

  @override
  String get aiSubtitle =>
      'নিজের PC-র শক্তিতে ভয়েস টাইপিং, লেখায় সাহায্য আর WhatsApp-এর উত্তর সাজেশন।';

  @override
  String get aiStop => 'জরুরি বন্ধ';

  @override
  String get aiStopHelp =>
      'এক চাপে সব জায়গায় মাইক, AI, রিপ্লাই সহায়তা ও ওয়েক ওয়ার্ড বন্ধ।';

  @override
  String get aiStoppedBanner =>
      'AI বন্ধ আছে। কিবোর্ডে টাইপ করা যাবে, তবে ভয়েস, AI ও রিপ্লাই সহায়তা বন্ধ।';

  @override
  String get aiResume => 'আবার AI চালু করুন';

  @override
  String get aiServer => 'আপনার PC সার্ভার';

  @override
  String get aiServerHelp =>
      'PC-তে bolo-server চালান, তারপর যে ঠিকানা আর টোকেন দেখায় সেটা দিন। ফোন আর PC একই Wi-Fi-তে (বা Tailscale-এ) থাকতে হবে।';

  @override
  String get aiServerUrl => 'সার্ভারের ঠিকানা';

  @override
  String get aiToken => 'পেয়ারিং টোকেন';

  @override
  String get aiTokenSaved => 'সংরক্ষিত (লুকানো)। বদলাতে নতুন টোকেন দিন।';

  @override
  String get aiPair => 'যুক্ত করে পরীক্ষা';

  @override
  String get aiTest => 'পরীক্ষা';

  @override
  String get aiForget => 'সার্ভার মুছুন';

  @override
  String aiServerOk(String stt, String llm) {
    return 'সংযুক্ত। স্পিচ: $stt। AI: $llm।';
  }

  @override
  String aiSttReady(String device) {
    return '$device-এ প্রস্তুত';
  }

  @override
  String get aiSttLazy => 'প্রথম ব্যবহারে চালু হবে';

  @override
  String aiLlmReady(String model) {
    return '$model প্রস্তুত';
  }

  @override
  String aiLlmMissing(String model) {
    return '$model ইনস্টল নেই (চালান: ollama pull $model)';
  }

  @override
  String get aiLlmDown => 'Ollama চলছে না';

  @override
  String get aiErrUnreachable =>
      'PC-তে পৌঁছানো যাচ্ছে না। bolo-server চলছে? ফোন কি একই Wi-Fi-তে?';

  @override
  String get aiErrUnauthorized =>
      'PC টোকেন মানেনি। bolo-server থেকে আবার কপি করুন।';

  @override
  String get aiErrInsecure =>
      'বাড়ির নেটওয়ার্কের ঠিকানা (যেমন 192.168.x.x) বা https:// ঠিকানা দিন।';

  @override
  String get aiErrBadUrl => 'ঠিকানাটা ঠিক মনে হচ্ছে না।';

  @override
  String get aiErrNotConfigured => 'ঠিকানা আর টোকেন দিন।';

  @override
  String get aiErrOther => 'PC থেকে একটা ত্রুটি এসেছে।';

  @override
  String get aiNotPaired => 'এখনও যুক্ত নয়';

  @override
  String get aiKeyboard => 'বলো কিবোর্ড';

  @override
  String get aiKbEnable => 'বলো কিবোর্ড চালু করুন';

  @override
  String get aiKbChoose => 'কিবোর্ড হিসেবে বেছে নিন';

  @override
  String get aiKbMic => 'মাইক্রোফোনের অনুমতি দিন';

  @override
  String get aiOpen => 'খুলুন';

  @override
  String get aiSpeakLang => 'কথা বলার ভাষা';

  @override
  String get aiAuto => 'স্বয়ংক্রিয়';

  @override
  String get aiBangla => 'বাংলা';

  @override
  String get aiEnglish => 'ইংরেজি';

  @override
  String get aiBanglish => 'বাংলিশ';

  @override
  String get aiBanglaOutput => 'বাংলা কথা লিখবে';

  @override
  String get aiScriptNative => 'বাংলা অক্ষরে';

  @override
  String get aiScriptBanglish => 'বাংলিশে (AI লাগে)';

  @override
  String get aiTranslateTo => 'অনুবাদের ভাষা';

  @override
  String get aiSmartPunct =>
      'স্মার্ট যতিচিহ্ন: AI লেখা গুছিয়ে দেয় (হুবহু নয়)';

  @override
  String get aiPhoneFallback => 'PC বন্ধ থাকলে ফোনের রিকগনাইজার ব্যবহার করবে';

  @override
  String get aiStyle => 'আপনার লেখার ধরন';

  @override
  String get aiStyleHelp =>
      'বলো আপনার মতো করে লিখবে। এটা এই ফোনে এনক্রিপ্ট করা থাকে, শুধু আপনার শুরু করা অনুরোধের সাথে আপনার PC-তে যায়।';

  @override
  String get aiName => 'আপনার নাম';

  @override
  String get aiStyleField =>
      'কীভাবে লেখেন (যেমন ছোট ও বন্ধুসুলভ, বন্ধুদের সাথে বাংলিশ)';

  @override
  String get aiPersonality => 'ব্যক্তিত্ব';

  @override
  String get aiInstructions =>
      'সবসময়/কখনো না (যেমন ইমোজি নয়; ইমেইলে আমার নাম)';

  @override
  String get aiSave => 'সংরক্ষণ করুন';

  @override
  String get aiSaved => 'সংরক্ষিত হয়েছে';

  @override
  String get aiContacts => 'মানুষজন';

  @override
  String get aiContactsHelp =>
      'কাকে কীভাবে লিখবে, বা কাকে রিপ্লাই সহায়তা থেকে বাদ দেবে।';

  @override
  String get aiAddContact => 'মানুষ যোগ করুন';

  @override
  String get aiContactName => 'WhatsApp-এ যে নামে দেখায়';

  @override
  String get aiRelationship => 'সম্পর্ক (যেমন মা, বস)';

  @override
  String get aiTone => 'ভঙ্গি (যেমন সম্মানজনক, মজার)';

  @override
  String get aiNotes => 'নোট';

  @override
  String get aiReplyLanguage => 'উত্তরের ভাষা';

  @override
  String get aiSameAsChat => 'চ্যাটের ভাষায়';

  @override
  String get aiExclude => 'বাদ দিন: পড়বে না, মনে রাখবে না, সাহায্য করবে না';

  @override
  String get aiExcludedTag => 'বাদ';

  @override
  String get aiDelete => 'মুছুন';

  @override
  String get aiCancel => 'বাতিল';

  @override
  String get aiReplies => 'WhatsApp রিপ্লাই সহায়তা';

  @override
  String get aiRepliesHelp =>
      'WhatsApp-এ মেসেজ এলে বলো উত্তর সাজেস্ট করার প্রস্তাব দেয়। আপনি দেখে বদলাবেন, আর Send চেপে নিশ্চিত না করা পর্যন্ত কিছুই পাঠানো হয় না। মেসেজকে শুধু তথ্য হিসেবে ধরা হয়, নির্দেশ হিসেবে নয়; কোড বা পাসওয়ার্ডের মেসেজ উপেক্ষা করা হয়।';

  @override
  String get aiRepliesSwitch => 'উত্তর সাজেশন দেখাবে';

  @override
  String get aiNotifAccess => 'নোটিফিকেশন অ্যাক্সেস';

  @override
  String get aiNotifNeeded =>
      'WhatsApp মেসেজ দেখতে লাগবে। Android একটা সতর্কবার্তা দেখাবে; বলো শুধু WhatsApp পড়ে।';

  @override
  String get aiGrant => 'অনুমতি দিন';

  @override
  String get aiMemory => 'কথোপকথনের স্মৃতি';

  @override
  String get aiMemorySwitch =>
      'সাম্প্রতিক মেসেজ মনে রাখবে (এনক্রিপ্টেড, শুধু এই ফোনে)';

  @override
  String get aiKeepFor => 'কতদিন রাখবে';

  @override
  String aiDays(String n) {
    return '$n দিন';
  }

  @override
  String aiMessages(String n) {
    return '$nটি মেসেজ';
  }

  @override
  String get aiDeleteAll => 'সব স্মৃতি মুছুন';

  @override
  String get aiMemoryEmpty => 'কিছু মনে রাখা নেই।';

  @override
  String get aiPrivateApps => 'গোপন অ্যাপ';

  @override
  String get aiPrivateAppsHelp =>
      'এসব অ্যাপে, আর সব পাসওয়ার্ড, পিন ও OTP ঘরে, কিবোর্ড টাইপ করবে কিন্তু ভয়েস ও AI বন্ধ থাকবে।';

  @override
  String get aiAddApp => 'অ্যাপ প্যাকেজ, যেমন com.mybank.app';

  @override
  String get aiLimits =>
      'সীমাবদ্ধতা: লুকানো কিবোর্ডকে Android শুনতে দেয় না, তাই ওয়েক ওয়ার্ড বলো অ্যাপ খোলে, কিবোর্ড নয় (সেটিংস → সহকারীতে সেট করুন; জরুরি বন্ধ এটাও বন্ধ করে)। উত্তর যায় শুধু WhatsApp-এর নিজের নোটিফিকেশন Reply দিয়ে; নোটিফিকেশন না থাকলে বলো লেখা কপি করে চ্যাট খুলে দেয়।';

  @override
  String homeComposerHint(String name) {
    return '$name-কে লিখে বলুন…';
  }

  @override
  String get micStart => 'বলুন';

  @override
  String get micStop => 'শোনা বন্ধ করুন';

  @override
  String get themeTitle => 'চেহারা';

  @override
  String get themeDark => 'ডার্ক';

  @override
  String get themeLight => 'লাইট';

  @override
  String get themeSystem => 'ফোনের মতো';

  @override
  String get themeHelp =>
      'ডার্ক হলো বলোর রাতের আকাশের রূপ। \"ফোনের মতো\" দিলে ফোনের লাইট বা ডার্ক মোড মেনে চলে।';

  @override
  String get chatAiOffline =>
      'বলোর AI-এর জন্য ইন্টারনেট লাগে। আপনার হিসাব আর ফোনের কাজ ইন্টারনেট ছাড়াও চলবে।';

  @override
  String get chatAiQuota => 'আজকের AI উত্তর শেষ। কাল আবার পাবেন।';

  @override
  String get chatAiNotEntitled => 'AI উত্তরের জন্য বলো অ্যাকাউন্ট লাগে।';

  @override
  String get chatAiServer =>
      'বলোর AI এখন উত্তর দিচ্ছে না। একটু পরে আবার চেষ্টা করুন।';

  @override
  String get chatAiTimeout =>
      'বলোর AI উত্তর দিতে অনেক দেরি করছে। আবার চেষ্টা করুন।';

  @override
  String get chatAiLocked => 'AI উত্তরের জন্য ফোনটা আনলক করুন।';

  @override
  String get chatAiLabel => 'বলো AI';

  @override
  String get newChat => 'নতুন কথা';

  @override
  String get newChatDone => 'নতুন করে শুরু হলো। আপনার সব তথ্য আগের মতোই আছে।';

  @override
  String get homeHeadline => 'আজ কীভাবে সাহায্য করতে পারি?';

  @override
  String get welcomeHeadline => 'আপনার স্মার্ট সহকারী সাহায্যের জন্য তৈরি';

  @override
  String get welcomeAccent => 'সহকারী';

  @override
  String get welcomeGetStarted => 'শুরু করুন';

  @override
  String get micLive => 'মাইক্রোফোন চালু আছে';

  @override
  String homeSpentLine(String today, String month) {
    return 'আজ $today · এই মাসে $month';
  }

  @override
  String get homeSpentTitle => 'আপনার খরচ';

  @override
  String get youGuest => 'আপনার সব হিসাব এই ফোনেই থাকে। অ্যাকাউন্ট নেই।';

  @override
  String get youSettings => 'সেটিংস';

  @override
  String get youDevices => 'বলো আরও জায়গায়';

  @override
  String get youProfileBody => 'নাম, শহর, অনলাইন উত্তর, মনে রাখা নাম';

  @override
  String get youAssistantBody => 'নাম ধরে ডাকা, কণ্ঠ, মাইক পরীক্ষা';

  @override
  String get youLookTitle => 'ভাষা ও চেহারা';

  @override
  String get youLookBody => 'অ্যাপের ভাষা, কথার ভাষা, লাইট বা ডার্ক';

  @override
  String get youNotifyBody => 'প্রতিদিনের সারাংশ কখন আসবে';

  @override
  String get youPrivacyTitle => 'গোপনীয়তা ও তথ্য';

  @override
  String get youPrivacyBody => 'লক, কী কোথায় থাকে, ব্যাকআপ, অনুমতি';

  @override
  String get youAppTitle => 'অ্যাপ ও অ্যাকাউন্ট';

  @override
  String get youAppBody => 'ভার্সন, আপডেট, অ্যাকাউন্ট';

  @override
  String get featureBoloHomeName => 'বলো হোম';

  @override
  String get featureBoloHomeDesc =>
      'আপনার ঘরের জন্য একটা আলাদা ডিভাইস, যার সঙ্গে কথা বলে বলোকে ব্যবহার করা যাবে। এখনো তৈরি হয়নি।';

  @override
  String get homeDeviceConcept =>
      'নকশার ধারণা মাত্র। কেনা বা যুক্ত করার মতো কোনো ডিভাইস এখনো নেই।';

  @override
  String get homeDeviceHeadline => 'একই বলো, আপনার ঘরে';

  @override
  String get homeDevicePhoneEnough =>
      'এই ফোনে বলো পুরোপুরি কাজ করে। কোনো ডিভাইস লাগবে না।';

  @override
  String get homeDeviceConnection => 'সংযোগ';

  @override
  String get homeDeviceNone => 'কোনো ডিভাইস যুক্ত নেই';

  @override
  String get homeDevicePair => 'ডিভাইস যুক্ত করুন';

  @override
  String get homeDevicePairNote => 'যুক্ত করার সুবিধা এখনো তৈরি হয়নি।';

  @override
  String get homeDeviceControls => 'ডিভাইস থাকলে এখানে যা থাকবে';

  @override
  String get homeDeviceControlsNote =>
      'এগুলো শুধু নকশা, এখন কোনোটা কাজ করে না।';

  @override
  String get homeDeviceRoom => 'নাম ও ঘর';

  @override
  String get homeDeviceVolume => 'শব্দ';

  @override
  String get homeDeviceVoice => 'কণ্ঠ ও ভাষা';

  @override
  String get homeDeviceMic => 'মাইক্রোফোন';

  @override
  String get homeDeviceWifi => 'ওয়াই-ফাই';

  @override
  String get homeDeviceShared => 'এই ডিভাইস কী জানতে পারবে';

  @override
  String get homeDeviceActivity => 'কখন কী করেছে';

  @override
  String get homeDeviceSoftware => 'সফটওয়্যার ভার্সন';

  @override
  String get homeDeviceRestart => 'আবার চালু করুন';

  @override
  String get homeDeviceRemove => 'ডিভাইস সরান';

  @override
  String get homeDevicePrinciples => 'যেভাবে আমরা এটা বানাতে চাই';

  @override
  String get homeDevicePrincipleMute =>
      'মাইক্রোফোন বন্ধ করার আসল সুইচ থাকবে, সফটওয়্যার যেটা চালু করতে পারবে না।';

  @override
  String get homeDevicePrincipleShare =>
      'শুরুতে আপনার কোনো তথ্য ডিভাইসে যাবে না। কী যাবে, আপনি একটা একটা করে ঠিক করবেন।';

  @override
  String get homeDevicePrincipleMoney =>
      'টাকার হিসাব শুধু আপনার আনলক করা ফোনে নিশ্চিত হবে, কখনো শুধু কণ্ঠে নয়।';

  @override
  String get searchHint => 'যেকোনো কিছু খুঁজুন';

  @override
  String get searchClear => 'মুছুন';

  @override
  String get searchStart => 'বেশি দরকারি';

  @override
  String get searchNothing => 'এমন কিছু পাওয়া যায়নি। অন্য শব্দে খুঁজুন।';

  @override
  String get searchScanBody => 'রসিদের ছবি থেকে খরচ লিখুন';

  @override
  String get exploreAll => 'সব';

  @override
  String get exploreComing => 'পরে আসবে';

  @override
  String get homeAllFunctions => 'সব সুবিধা';

  @override
  String get homeBriefingOne => 'আজ আপনার ১টা কাজ আছে।';

  @override
  String homeBriefingMany(String count) {
    return 'আজ আপনার $countটা কাজ আছে।';
  }

  @override
  String homeBriefingNext(String title, String time) {
    return 'এরপর $title, $time।';
  }

  @override
  String get youPlansBody => 'নিজের জন্য, অফিসের জন্য, সরকারি কাজের জন্য';

  @override
  String get plansHeadline => 'সবার জন্য একটা বলো';

  @override
  String get plansIntro =>
      'এখন বলো ফ্রি। বাকি প্ল্যানগুলো নিয়ে আমরা ভাবছি, এখনো কোনোটা চালু হয়নি।';

  @override
  String get plansNotice =>
      'এখন কিছুই বিক্রি হচ্ছে না, দামও ঠিক হয়নি। তাই বলো কোনো টাকা নিচ্ছে না।';

  @override
  String get planCurrent => 'আপনি এটাই ব্যবহার করছেন';

  @override
  String get planFree => 'ফ্রি';

  @override
  String get planFreeWho => 'প্রতিদিনের কাজের জন্য।';

  @override
  String get planFree1 => 'কথা বলে বা লিখে কাজ, রিমাইন্ডার আর নোট';

  @override
  String get planFree2 => 'খরচ, ধার, বাজেট আর সঞ্চয়ের হিসাব';

  @override
  String get planFree3 => 'সব হিসাব আপনার ফোনেই থাকে';

  @override
  String get planPremium => 'প্রিমিয়াম';

  @override
  String get planPremiumWho => 'যাঁরা বলোকে সারাদিনের সহকারী হিসেবে চান।';

  @override
  String get planPremium1 => 'আরও শক্তিশালী AI-এর সঙ্গে লম্বা, স্বাভাবিক কথা';

  @override
  String get planPremium2 => 'বড় লেখা ও ডকুমেন্টে সাহায্য';

  @override
  String get planPremium3 => 'আপনার একাধিক ডিভাইসে একই বলো';

  @override
  String get planBusiness => 'বিজনেস';

  @override
  String get planBusinessWho => 'কোম্পানি আর টিমের জন্য।';

  @override
  String get planBusiness1 => 'খরচ দেবে প্রতিষ্ঠান, কর্মীরা পাবেন আসন';

  @override
  String get planBusiness2 =>
      'অফিসের অ্যাকাউন্ট ব্যক্তিগত অ্যাকাউন্ট থেকে পুরো আলাদা';

  @override
  String get planBusiness3 => 'ওয়েব থেকে সদস্য ও নিয়ম নিয়ন্ত্রণ';

  @override
  String get planGov => 'সরকারি';

  @override
  String get planGovWho => 'মন্ত্রণালয়, দপ্তর আর সরকারি সেবার জন্য।';

  @override
  String get planGov1 => 'তথ্য কোথায় থাকবে, তা চুক্তিতে ঠিক হবে';

  @override
  String get planGov2 => 'কে কখন কী করেছে, তার নথি';

  @override
  String get planGov3 => 'বাংলায় কাজ, সবার জন্য সহজ';

  @override
  String listeningHint(String language) {
    return '$language শুনছি। বলা শেষ হলে থামুন, অথবা স্টপ চাপুন।';
  }

  @override
  String get homeSignsTitle => 'অ্যাপে ও ঘরে একই সংকেত';

  @override
  String get homeSignsNote =>
      'শুধু ছবি। বাঁয়ে এই অ্যাপের বলো, ডানে ডিভাইসে একই জিনিস যেমন দেখাবে।';

  @override
  String get homeSignReady => 'প্রস্তুত';

  @override
  String get homeSignReadyBody => 'ডিভাইসের আলো প্রায় নেভানো থাকবে।';

  @override
  String get homeSignListening => 'শুনছে';

  @override
  String get homeSignListeningBody =>
      'ফিতার আলো জ্বলবে, আপনার কণ্ঠের সঙ্গে বদলাবে।';

  @override
  String get homeSignThinking => 'ভাবছে';

  @override
  String get homeSignThinkingBody => 'ফিতা ঘিরে একটা আলো ঘুরবে।';

  @override
  String get homeSignSpeaking => 'বলছে';

  @override
  String get homeSignSpeakingBody => 'ফিতার আলো ধীরে বাড়বে-কমবে।';

  @override
  String get homeSignNeedsYou => 'আপনার উত্তর চাই';

  @override
  String get homeSignNeedsYouBody => 'ফিতা হলদে-কমলা হবে।';

  @override
  String get homeSignMicOff => 'মাইক্রোফোন বন্ধ';

  @override
  String get homeSignMicOffBody => 'শুধু ডিভাইসে: আসল সুইচ থেকে লাল চিহ্ন।';

  @override
  String get homeGroupEveryday => 'প্রতিদিনের ব্যবহার';

  @override
  String get homeGroupPrivacy => 'গোপনীয়তা';

  @override
  String get homeGroupCare => 'ডিভাইসের যত্ন';

  @override
  String get voiceFailed =>
      'উত্তরটা স্ক্রিনে আছে, কিন্তু ফোনের স্পিচ ইঞ্জিন সেটা শোনাতে পারেনি। কারণ দেখতে: আপনি → সহকারী → বলোর কণ্ঠ পরীক্ষা।';

  @override
  String get voiceTest => 'বলোর কণ্ঠ পরীক্ষা';

  @override
  String get voiceTestSentence => 'হ্যালো! এটা শুনতে পেলে আমার কণ্ঠ ঠিক আছে।';

  @override
  String get micStarting => 'মাইক্রোফোন চালু হচ্ছে…';

  @override
  String get pairPreviewOpen => 'যুক্ত করার ধাপগুলো দেখুন';

  @override
  String get pairPreviewTitle => 'যুক্ত করার নমুনা';

  @override
  String get pairPreviewNotice =>
      'শুধু নমুনা। বলো এখন কোনো ডিভাইস খুঁজছে না। এখানে কিছু যুক্ত বা সেভ হয় না।';

  @override
  String get pairNext => 'পরের ধাপ';

  @override
  String get pairBack => 'আগের ধাপ';

  @override
  String get pairClose => 'নমুনা বন্ধ করুন';

  @override
  String get pairStep1 => 'শুরুর আগে';

  @override
  String get pairStep1Body =>
      'ফোন আর ডিভাইস বাসার একই ওয়াই-ফাইয়ে থাকবে। কোনো অনুমতি লাগলে বলো তখনই কারণ জানাবে। অ্যাকাউন্ট লাগবে না।';

  @override
  String get pairStep2 => 'ডিভাইসের বোতাম চেপে ধরুন';

  @override
  String get pairStep2Body =>
      'পাঁচ মিনিটের জন্য যুক্ত করা যাবে, ফিতার আলো তা দেখাবে। ঘরে নেই এমন কেউ এটা শুরু করতে পারবে না।';

  @override
  String get pairStep3 => 'ডিভাইসের কোড স্ক্যান করুন';

  @override
  String get pairStep3Body =>
      'ফোন জানবে ঠিক কোন ডিভাইস, তাই অন্য কোনোটা তার জায়গা নিতে পারবে না। ছোট একটা কোড লিখেও করা যাবে।';

  @override
  String get pairStep4 => 'প্রমাণ করুন এটা আপনার';

  @override
  String get pairStep4Body =>
      'ডিভাইস একবার ব্যবহারের একটা কোড বলবে, আপনি ফোনে লিখবেন। শুধু লেবেলের ছবি দিয়ে হবে না।';

  @override
  String get pairStep5 => 'নাম দিন, কী জানবে ঠিক করুন';

  @override
  String get pairStep5Body =>
      'যেমন \"বসার ঘর\"। আপনি একটা একটা করে চালু না করলে ব্যক্তিগত কিছুই যাবে না।';

  @override
  String get pairStep6 => 'এটাই পরিকল্পনা';

  @override
  String get pairStep6Body =>
      'এরপর ডিভাইসটা আসল অবস্থাসহ বলো হোমে দেখা যাবে। এখনো কোনো ডিভাইস নেই, তাই কিছুই যুক্ত হয়নি।';

  @override
  String pairStepOf(String step, String total) {
    return 'ধাপ $step/$total';
  }

  @override
  String get savedNoAlarm =>
      'সেভ হয়েছে, কিন্তু অ্যান্ড্রয়েড অ্যালার্মটা নেয়নি, তাই না-ও বাজতে পারে। বলোর নোটিফিকেশন ও অ্যালার্মের অনুমতি দেখুন।';

  @override
  String get savedNoHistory =>
      'দেনা-পাওনা বদলেছে, কিন্তু এই লেনদেনটা ইতিহাসে লেখা যায়নি।';

  @override
  String get savedNoCalendar =>
      'বলোতে সেভ হয়েছে, কিন্তু ক্যালেন্ডার অ্যাপ খোলা যায়নি।';

  @override
  String get saveUncertain =>
      'সেভ হয়েছে কি না নিশ্চিত হতে পারিনি। আবার সেভ চাপুন, দুবার যোগ হবে না।';

  @override
  String get speakSavedProblem =>
      'সেভ হয়েছে, তবে স্ক্রিনের লেখাটা একটু দেখুন।';

  @override
  String get saveUncertainDebt =>
      'এই লেনদেনটা সেভ হয়েছে কি না নিশ্চিত নই। আবার করার আগে কার্ডটা বন্ধ করে ফাইন্যান্সে হিসাবটা দেখুন।';

  @override
  String get lockTitle => 'বলো লক করা আছে';

  @override
  String get lockBody => 'ফোনের ফিঙ্গারপ্রিন্ট, ফেস বা পিন দিয়ে খুলুন।';

  @override
  String get lockOpen => 'খুলুন';

  @override
  String get lockFailed =>
      'অ্যান্ড্রয়েড নিশ্চিত করতে পারেনি যে এটা আপনি। আবার চেষ্টা করুন; বারবার হলে ফোন রিস্টার্ট করুন।';

  @override
  String get lockSetting => 'বলো লক রাখুন';

  @override
  String get lockSettingBody =>
      'বলো খুলতে ফোনের নিজের ফিঙ্গারপ্রিন্ট, ফেস বা পিন লাগবে। বলো সেটা কখনো দেখে না। সাম্প্রতিক অ্যাপের তালিকাতেও বলোর পর্দা দেখা যাবে না।';

  @override
  String get lockWhen => 'বলো ছেড়ে গেলে কখন লক হবে';

  @override
  String get lockAfterNow => 'সঙ্গে সঙ্গে';

  @override
  String get lockAfterOne => '১ মিনিট পর';

  @override
  String get lockAfterFive => '৫ মিনিট পর';

  @override
  String get lockAfterThirty => '৩০ মিনিট পর';

  @override
  String get lockLimits =>
      'রিমাইন্ডারের নোটিফিকেশনে শিরোনাম দেখা যায়; \"আপনি → নোটিফিকেশন\" থেকে লুকানো যায়। লক থাকলেও মুখে বলে টর্চ, টাইমার এসব চলবে; আপনার হিসাব, মেসেজ আর কল চলবে না।';

  @override
  String get lockIsOn => 'এখন থেকে ফোনের লক দিয়ে বলো খুলতে হবে।';

  @override
  String get lockIsOff => 'বলোর লক বন্ধ।';

  @override
  String get lockNotChanged => 'কিছু বদলানো হয়নি।';

  @override
  String get lockNeedsScreenLock =>
      'আগে ফোনে পিন, প্যাটার্ন বা পাসওয়ার্ড দিন (অ্যান্ড্রয়েড সেটিংস → সিকিউরিটি)।';

  @override
  String get devPlannedTitle => 'পরিকল্পিত পর্দাগুলো';

  @override
  String get devPreviewNotice =>
      'এটা শুধু নমুনা। বলোর কোনো ডিভাইস এখনো নেই, তাই এখানে কিছুই আসল বা সংযুক্ত নয়।';

  @override
  String get devWouldShow => 'এই পাতায় যা থাকবে';

  @override
  String get devActionNote => 'বন্ধ আছে: এটা এখনো তৈরি হয়নি।';

  @override
  String get devDashTitle => 'আমার ডিভাইস';

  @override
  String get devDashList => 'প্রতিটি ডিভাইস আর তার ঘর';

  @override
  String get devDashListBody => 'ডিভাইস থেকেই পাওয়া আসল অবস্থাসহ।';

  @override
  String get devDashOffline => 'কোনোটার নাগাল না পেলে';

  @override
  String get devDashOfflineBody =>
      'শেষ কখন পাওয়া গেছে বলো সেটা বলবে আর বোতামগুলো বন্ধ রাখবে। পুরোনো অবস্থাকে কখনো এখনকার বলে দেখাবে না।';

  @override
  String get devDashWaiting => 'আপনার অপেক্ষায় যা আছে';

  @override
  String get devDashWaitingBody =>
      'ঘরে কেউ কিছু বললে, খোলা ফোনে আপনি নিশ্চিত না করা পর্যন্ত সেটা এখানে অপেক্ষা করবে।';

  @override
  String get devDetailsTitle => 'ডিভাইসের বিবরণ';

  @override
  String get devDetailsAction => 'নাম ও ঘর বদলান';

  @override
  String get devDetailsSharedBody =>
      'শুরুতে ব্যক্তিগত কিছুই না। প্রতিটি জিনিস আপনি নিজে চালু করবেন, আবার ফিরিয়েও নিতে পারবেন।';

  @override
  String get devDetailsActivityBody =>
      'কখন আর কী ধরনের অনুরোধ, কথাগুলো কখনো নয়।';

  @override
  String get devDetailsSoftwareBody =>
      'কোন ভার্সন আছে; জানা না গেলে সোজাসুজি সেটাই বলবে।';

  @override
  String get devMicTitle => 'ডিভাইসের মাইক্রোফোন';

  @override
  String get devMicAction => 'মাইক্রোফোন বন্ধ করুন';

  @override
  String get devMicSwitch => 'ডিভাইসে একটা আসল সুইচ';

  @override
  String get devMicSwitchBody =>
      'এটা মাইক্রোফোনের বিদ্যুৎ কেটে দেবে আর লাল চিহ্ন দেখাবে। অ্যাপ সেটা দেখাতে পারবে, কিন্তু চালু করতে পারবে না।';

  @override
  String get devMicBefore => 'আপনি ডাকার আগে';

  @override
  String get devMicBeforeBody =>
      'ডিভাইসেই শুধু নিজের নামটা শুনবে। সেই শব্দ রাখা বা পাঠানো হবে না।';

  @override
  String get devMicAfter => 'আপনি ডাকার পর';

  @override
  String get devMicAfterBody =>
      'যতক্ষণ শুনবে, ততক্ষণ আলো জ্বলবে। কোনো রেকর্ড রাখা হবে না।';

  @override
  String get devRemoveTitle => 'ডিভাইস সরানো';

  @override
  String get devRemoveOwner => 'শুধু মালিক, এই ফোনে';

  @override
  String get devRemoveOwnerBody => 'আগে ফোনের লক খুলতে বলবে।';

  @override
  String get devRemoveNow => 'সঙ্গে সঙ্গে অনুমতি শেষ';

  @override
  String get devRemoveNowBody =>
      'সেই মুহূর্ত থেকে ফোন ওই ডিভাইসকে আর মানবে না। ফোনের হিসাব যেমন ছিল তেমনই থাকবে।';

  @override
  String get devRemoveOffline => 'ডিভাইস বন্ধ থাকলে';

  @override
  String get devRemoveOfflineBody =>
      'বলো জানাবে, শেয়ার করা জিনিস মুছবে ডিভাইসটা আবার অনলাইনে এলে; আগেই মুছে গেছে বলবে না।';

  @override
  String get privPhone => 'যা এই ফোনেই থাকে';

  @override
  String get privPhoneGuest =>
      'আপনার সেভ করা সবকিছু: রিমাইন্ডার, কাজ, টাকার হিসাব, ধার, বাজেট, সঞ্চয়, নোট, আপনার নাম আর বলো যা মনে রাখে।';

  @override
  String get privPhoneAccount =>
      'নোট, আয়, ধার শোধের ইতিহাস, বাজেট, সঞ্চয়, আপনার নাম আর বলো যা মনে রাখে।';

  @override
  String get privPhoneSafe =>
      'অ্যান্ড্রয়েড অন্য অ্যাপকে এগুলো দেখতে দেয় না। বলো এখনো আলাদা করে এনক্রিপ্ট করে না, তাই ফোনে লক রাখুন।';

  @override
  String get privCloud => 'যা ক্লাউডে থাকে (ফায়ারবেস)';

  @override
  String get privCloudGuest =>
      'নতুন কোনো হিসাব নয়। একদম শুরুর ভার্সন ব্যবহার করে থাকলে সেই হিসাব এই ফোনে কপি হয়েছে; ফায়ারবেসের পুরোনো কপি মোছা হয়নি।';

  @override
  String get privCloudAccount =>
      'আপনার রিমাইন্ডার, কাজ, খরচ আর ধার, আপনার অ্যাকাউন্টে। গুগলের সার্ভার এনক্রিপ্ট করে রাখে, তবে এটা এন্ড-টু-এন্ড এনক্রিপশন নয়।';

  @override
  String get privCloudId =>
      'বলো খোলার সময় ফায়ারবেস থেকে একটা এলোমেলো আইডি নেয় আর নতুন ভার্সন আছে কি না দেখে। এতে আপনার কোনো হিসাব যায় না।';

  @override
  String get privLeaves => 'কখন কী ফোনের বাইরে যায়';

  @override
  String get privLeavesSpeech =>
      'আপনার কণ্ঠ: কথা লেখায় বদলাতে বলো ফোনের নিজের ব্যবস্থা ব্যবহার করে, সাধারণত গুগলের। সেটা শব্দ তাদের সার্ভারে পাঠাতে পারে। বলো নিজে কোনো রেকর্ড রাখে না।';

  @override
  String get privLeavesOnline =>
      'আবহাওয়া আর উইকিপিডিয়া, শুধু অনলাইন উত্তর চালু করলে: একটা শহরের অবস্থান বা একটা বিষয়।';

  @override
  String get privLeavesNoAi => 'এই ভার্সনে কোনো এআই সেবা যুক্ত নেই।';

  @override
  String get privLeavesAi =>
      'অনুরোধ বোঝার জন্য তার লেখাটা বলোর এআই সেবায় যায়।';

  @override
  String get privLeavesOther =>
      'আপনি নিজে যা পাঠান: ওয়েব সার্চ, মেসেজ, শেয়ার করা অবস্থান, বা এআই কীবোর্ডের জন্য আপনার পিসিতে পাঠানো লেখা।';

  @override
  String get privMic => 'মাইক্রোফোন কখন চালু থাকে';

  @override
  String get privMicWhen =>
      'মাইক্রোফোনে চাপলে, বা বলোর প্রশ্নের উত্তর শোনার সময়। তখন \"মাইক্রোফোন চালু\" লেখা দেখা যায়।';

  @override
  String get privMicWake =>
      'হ্যান্ডস-ফ্রি চালু থাকলে \"Hey Bolo\" ডাকও শোনে। সেটা ফোনেই হয়, রেকর্ড হয় না, আর নোটিফিকেশন থেকে বন্ধ করা যায়।';

  @override
  String get privPermissions => 'অনুমতি';

  @override
  String get privPermissionsBody =>
      'প্রতিটিই ঐচ্ছিক, প্রথম দরকারের সময় চাওয়া হয়। কল, এসএমএস, ক্যালেন্ডার আর অবস্থান শুধু আপনি বললে পড়া হয়, রাখা হয় না। দুটো জিনিস ব্যাকগ্রাউন্ডে চলে, শুধু আপনি চালু করলে: লেনদেনের এসএমএসের খবর আর WhatsApp উত্তরের সাহায্য; দ্বিতীয়টা সাম্প্রতিক চ্যাট এই ফোনে এনক্রিপ্ট করে রাখতে পারে।';

  @override
  String get privPermissionsOpen => 'অনুমতি দেখুন';

  @override
  String get privBackup => 'ব্যাকআপ';

  @override
  String get privBackupBody =>
      'শুধু আপনি বললে, আপনার বেছে নেওয়া জায়গায় ব্যাকআপ হয়। পাসওয়ার্ড দিলে এনক্রিপ্ট হয়; না দিলে ফাইলটা যার কাছে থাকবে সে-ই পড়তে পারবে। পাসওয়ার্ড হারালে ফেরত পাওয়া যায় না।';

  @override
  String get privBackupOpen => 'ব্যাকআপ খুলুন';

  @override
  String get privLeaving => 'বলো মুছে ফেললে বা ফোন বদলালে';

  @override
  String get privLeavingGuest =>
      'এখানে আপনার কোনো অ্যাকাউন্ট নেই, তাই সাইন আউটেরও কিছু নেই। বলো মুছলে বা ডেটা ক্লিয়ার করলে সব হিসাব চিরতরে মুছে যাবে। আগে ব্যাকআপ নিন।';

  @override
  String get privLeavingAccount =>
      'বলো মুছলে শুধু এই ফোনে থাকা জিনিস মুছে যায় (উপরে দেখুন); অ্যাকাউন্টের হিসাব ফায়ারবেসে থেকে যায়। \"অ্যাপ ও অ্যাকাউন্ট\" থেকে সাইন আউট করা যায়, তবে এই ভার্সনে আবার সাইন ইন করা যায় না। আগে ব্যাকআপ নিন।';

  @override
  String get cardNotSaved => 'এখনো সেভ হয়নি। আগে দেখে নিন।';

  @override
  String get notifyHidden => 'দেখতে বলো খুলুন';

  @override
  String get notifyHideTitle => 'নোটিফিকেশনে লেখা লুকান';

  @override
  String get notifyHideBody =>
      'রিমাইন্ডার বাজবে, কিন্তু শুধু \"দেখতে বলো খুলুন\" দেখাবে।';

  @override
  String get accountType => 'ধরন';

  @override
  String get accountTypeGuest => 'অতিথি (অ্যাকাউন্ট নেই)';

  @override
  String get accountTypeEmail => 'ইমেইল অ্যাকাউন্ট';

  @override
  String get accountStatus => 'অবস্থা';

  @override
  String get accountStatusIn => 'সাইন ইন করা আছে';

  @override
  String get accountStatusGuest => 'সাইন আউট বা অনলাইনে মোছার মতো কিছু নেই';

  @override
  String get accountWhere =>
      'রিমাইন্ডার, কাজ, খরচ আর ধার আপনার অ্যাকাউন্টে (ফায়ারবেস) থাকে। নোট, আয়, ধার শোধের ইতিহাস, বাজেট আর সঞ্চয় শুধু এই ফোনে; ব্যাকআপ ফাইলে এগুলোই থাকে।';

  @override
  String get accountUnderstood => 'ঠিক আছে';

  @override
  String get accountLost =>
      'আপনি আর অ্যাকাউন্টে সাইন ইন নেই, তাই বলো এই ফোনের অতিথি হিসাব দেখাচ্ছে। কিছুই মোছা হয়নি: অ্যাকাউন্টের হিসাব ফায়ারবেসেই আছে। এই ভার্সনে এখনো আবার সাইন ইন করা যায় না।';

  @override
  String get accountDeleteTitle => 'অ্যাকাউন্ট মুছে ফেলা';

  @override
  String get accountDeleteNotYet =>
      'বলো এখনো অ্যাকাউন্ট মুছতে পারে না। কিছু যেন থেকে না যায়, সেজন্য কাজটা সার্ভারকে করতে হয়, আর সেই অংশ এখনো চালু নেই। সাইন আউট করলে বা বলো মুছে ফেললে অ্যাকাউন্ট মোছে না।';

  @override
  String get accountDeleteCloud =>
      'চালু হলে ফায়ারবেসে থাকা আপনার রিমাইন্ডার, কাজ, খরচ, ধার আর অ্যাকাউন্টটা চিরতরে মুছে যাবে। তখন ইন্টারনেট লাগবে।';

  @override
  String get accountDeletePhone =>
      'নোট, আয়, বাজেট, সঞ্চয়, আপনার নাম আর বলো যা মনে রাখে, সব এই ফোনে। বলোর ডেটা ক্লিয়ার করে বা অ্যাপ মুছে এগুলো এখনই সরাতে পারেন। তা আর ফেরানো যায় না।';

  @override
  String get signOut => 'সাইন আউট';

  @override
  String get signOutBusy => 'সাইন আউট হচ্ছে…';

  @override
  String get signOutTitle => 'অ্যাকাউন্ট থেকে সাইন আউট করবেন?';

  @override
  String get signOutNoReturn =>
      'বলোর এই ভার্সনে সাইন ইন করার পাতা নেই। সাইন আউট করলে পরের কোনো আপডেটে সেটা না আসা পর্যন্ত অ্যাকাউন্ট আর খুলতে পারবেন না।';

  @override
  String get signOutCloud =>
      'রিমাইন্ডার, কাজ, খরচ আর ধার অ্যাকাউন্টেই থাকবে, মুছবে না, কিন্তু এখানে আর দেখা যাবে না। এই ফোনে সেগুলোর অ্যালার্ম বন্ধ হবে।';

  @override
  String get signOutPhone =>
      'এই অ্যাকাউন্টে করা নোট, আয়, বাজেট আর সঞ্চয় ফোনেই থাকবে, তবে সেগুলোও লুকানো থাকবে। আপনার নাম, সেটিংস আর বলো যা মনে রাখে তা দেখা যাবে।';

  @override
  String get signOutAgree => 'বুঝেছি, এই ভার্সনে আর সাইন ইন করতে পারব না';

  @override
  String get signOutBackupFirst => 'আগে ব্যাকআপ';

  @override
  String get signOutDone => 'সাইন আউট হয়েছে। কিছুই মোছা হয়নি।';

  @override
  String get signOutNoAccount => 'আপনি কোনো অ্যাকাউন্টে সাইন ইন নেই।';

  @override
  String get signOutLocked =>
      'আগে আনলক করুন, তারপর সাইন আউট। আপনি এখনো সাইন ইন আছেন।';

  @override
  String get signOutUnsaved =>
      'কিছু বদল হয়তো এখনো অ্যাকাউন্টে পৌঁছায়নি। ইন্টারনেট চালু করে আবার চেষ্টা করুন। আপনি এখনো সাইন ইন আছেন।';

  @override
  String get signOutFailed =>
      'সাইন আউট করা গেল না। আপনি এখনো সাইন ইন আছেন, কিছুই মোছা হয়নি।';
}
