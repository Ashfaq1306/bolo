import 'package:flutter/widgets.dart' show Locale;

import '../../../core/bangla_calendar.dart';
import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/feature_registry.dart';
import '../../shell/feature_text.dart';

/// What Bolo says while using tools, in the language the user spoke.
///
/// These are templates filled with real results (the battery level Android
/// reported, the volume read back after changing it…), never canned
/// "success" lines: each one is chosen from the actual tool status.
class ToolPhrases {
  const ToolPhrases(this.lang);
  final String lang;
  bool get en => lang == 'en';
  String n(Object v) => en ? '$v' : toBanglaDigits('$v');

  // ---- questions for missing details ----
  String ask(String toolId, String slot) => switch ((toolId, slot)) {
        ('set_alarm', _) => en ? 'What time should I set the alarm for?' : 'কয়টায় এলার্ম দেব?',
        ('set_timer', _) => en ? 'How long should the timer be?' : 'কতক্ষণের টাইমার দেব?',
        ('send_message', 'person') => en ? 'Who should I message?' : 'কাকে মেসেজ পাঠাব?',
        ('send_message', 'text') => en ? 'What should the message say?' : 'কী লিখব?',
        ('add_note', _) => en ? 'What should I note down?' : 'কী নোট করব?',
        ('send_message', 'channel') => en ? 'Should I send it on WhatsApp or by SMS?' : 'WhatsApp-এ পাঠাব, নাকি SMS-এ?',
        ('send_email', 'recipient') => en ? 'Who is the email for?' : 'কাকে ইমেইল লিখব?',
        ('send_email', 'about') => en ? 'What should the email say?' : 'ইমেইলে কী লিখব?',
        ('call', _) => en ? 'Who should I call?' : 'কাকে কল করব?',
        ('navigate', _) => en ? 'Where do you want to go?' : 'কোথায় যেতে চান?',
        ('web_search', _) => en ? 'What should I search for?' : 'কী খুঁজব?',
        ('open_app', _) => en ? 'Which app should I open?' : 'কোন অ্যাপ খুলব?',
        ('save_contact', _) => en ? 'What is the number?' : 'নম্বরটা বলুন।',
        ('remember_contact', _) => en ? 'Which word should I remember?' : 'কোন নামটা মনে রাখব?',
        ('calculate', _) => en ? 'What should I calculate?' : 'কী হিসাব করব?',
        _ => en ? 'Could you tell me a bit more?' : 'আরেকটু বলবেন?',
      };
  String get askAgain => en ? "Sorry, I didn't get that. " : 'দুঃখিত, বুঝতে পারিনি। ';
  String get cancelled => en ? 'Okay, cancelled.' : 'ঠিক আছে, বাদ দিলাম।';
  String get questionDropped => en ? "Okay, I've left that question. Nothing was saved." : 'আচ্ছা, আগের প্রশ্নটা বাদ দিলাম। কিছু সেভ হয়নি।';
  String get notUnderstood => en ? "Sorry, I can't do that yet." : 'দুঃখিত, এটা এখনো পারি না।';
  String get busy => en ? 'That took too long, so I stopped. Nothing was repeated.' : 'অনেক সময় লাগছিল, তাই থামালাম। কিছু দুবার করা হয়নি।';
  String get duplicate => en ? 'I just did that.' : 'এটা এইমাত্র করেছি।';
  String get sensitive => en
      ? "For your safety I don't send money, change passwords or handle OTPs. Please do that yourself in the app."
      : 'নিরাপত্তার জন্য আমি টাকা পাঠানো, পাসওয়ার্ড বা OTP-র কাজ করি না। এগুলো নিজে অ্যাপ খুলে করুন।';
  String get needUnlock => en ? 'Please unlock the phone first.' : 'আগে ফোনটা আনলক করুন।';

  // ---- device ----
  String torch(bool on) => en ? 'Flashlight ${on ? 'on' : 'off'}.' : (on ? 'টর্চ জ্বালালাম।' : 'টর্চ নিভিয়ে দিলাম।');
  String get noTorch => en ? "This phone's flashlight isn't available." : 'এই ফোনে টর্চ ব্যবহার করা যাচ্ছে না।';
  String get torchBusy => en ? 'The camera is busy, so the flashlight can\'t change now.' : 'ক্যামেরা এখন ব্যস্ত, তাই টর্চ বদলানো গেল না।';
  String volume(int percent) => en ? 'Volume is now $percent%.' : 'ভলিউম এখন ${n(percent)}%।';
  String get volumeBlocked => en ? 'Do Not Disturb is blocking volume changes.' : 'Do Not Disturb চালু থাকায় ভলিউম বদলানো গেল না।';
  String ringer(String mode) => switch (mode) {
        'silent' => en ? 'The phone is on silent.' : 'ফোন সাইলেন্ট করা হলো।',
        'vibrate' => en ? 'The phone is on vibrate.' : 'ফোন ভাইব্রেট মোডে দিলাম।',
        _ => en ? 'The ringer is back on.' : 'রিং আবার চালু করলাম।',
      };
  String get dndAccess => en
      ? 'To switch to silent I need "Do Not Disturb access". I opened that setting: turn it on for Bolo.'
      : 'সাইলেন্ট করতে "Do Not Disturb access" লাগবে। সেটিংটা খুলে দিলাম, বলো-র জন্য চালু করুন।';
  String battery(int? level, bool charging, bool full) {
    if (level == null) return en ? "I couldn't read the battery." : 'ব্যাটারির তথ্য পড়া গেল না।';
    final state = full ? (en ? ', fully charged' : ', পুরো চার্জ') : charging ? (en ? ', charging' : ', চার্জ হচ্ছে') : '';
    return en ? 'Battery is at $level%$state.' : 'ব্যাটারি ${n(level)}%$state।';
  }

  String storage(double freeGb, double totalGb) => en
      ? '${freeGb.toStringAsFixed(1)} GB free of ${totalGb.toStringAsFixed(0)} GB.'
      : 'ফোনে ${n(freeGb.toStringAsFixed(1))} GB জায়গা খালি আছে (মোট ${n(totalGb.toStringAsFixed(0))} GB)।';
  String calc(String shown, String result) => en ? '$shown = $result' : '${n(shown)} = ${n(result)}';
  String get calcFailed => en ? "I can't calculate that." : 'এই হিসাবটা করা গেল না।';

  // ---- other apps ----
  String alarm(String time) => en ? 'Alarm set in the Clock app for $time.' : 'ঘড়ি অ্যাপে $time-এ এলার্ম দেওয়া হলো।';
  String timer(String length) => en ? 'Timer started for $length.' : 'টাইমার চালু করলাম: $length।';
  String get timerOver => en ? 'Time is up!' : 'সময় শেষ!';
  String timerOverBody(String length) => en ? '$length timer. Tap or swipe to stop.' : '$length-এর টাইমার। থামাতে চাপুন বা সরিয়ে দিন।';
  String timersStopped(List<String> lengths) => lengths.length == 1
      ? (en ? 'Stopped the ${lengths.single} timer.' : '${lengths.single}-এর টাইমার বন্ধ করলাম।')
      : (en ? 'Stopped ${lengths.length} timers.' : '${n(lengths.length)}টা টাইমার বন্ধ করলাম।');
  String timerLeft(String left, int others) => en
      ? '$left left.${others > 0 ? ' $others more running.' : ''}'
      : 'আর $left বাকি।${others > 0 ? ' আরও ${n(others)}টা টাইমার চলছে।' : ''}';
  String get noTimer => en
      ? "I have no timer running. If you started one in the Clock app, stop it there."
      : 'আমার কোনো টাইমার চলছে না। ঘড়ি অ্যাপে নিজে চালু করে থাকলে ওখান থেকে বন্ধ করুন।';
  String noTimerOf(String length) => en ? "I have no $length timer running." : '$length-এর কোনো টাইমার চলছে না।';
  String get timerInClock => en
      ? 'That timer runs in the Clock app, and Android doesn\'t let me control it there, so I opened it. Allow "Alarms & reminders" and notifications for Bolo and I can run timers myself.'
      : 'টাইমারটা ঘড়ি অ্যাপে চলছে, আর Android ওটা আমাকে নিয়ন্ত্রণ করতে দেয় না, তাই খুলে দিলাম। বলো-কে "Alarms & reminders" আর নোটিফিকেশনের অনুমতি দিলে টাইমার আমি নিজেই চালাতে ও বন্ধ করতে পারব।';
  String get timerNoPause => en ? "I can't pause a timer yet. I can stop it: say \"turn off the timer\"." : 'টাইমার মাঝপথে থামিয়ে রাখতে পারি না এখনো। বন্ধ করতে বলুন "টাইমার বন্ধ করো"।';
  String get noClock => en ? "There's no clock app that accepts alarms." : 'এলার্ম নেওয়ার মতো কোনো ঘড়ি অ্যাপ পাওয়া যায়নি।';
  String duration(int seconds) {
    final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60, s = seconds % 60;
    final parts = <String>[
      if (h > 0) en ? '$h hour${h > 1 ? 's' : ''}' : '${n(h)} ঘণ্টা',
      if (m > 0) en ? '$m minute${m > 1 ? 's' : ''}' : '${n(m)} মিনিট',
      if (s > 0) en ? '$s second${s > 1 ? 's' : ''}' : '${n(s)} সেকেন্ড',
    ];
    return parts.join(' ');
  }

  String settings(String target, String? state) {
    final name = switch (target) {
      'wifi' => 'Wi-Fi',
      'bluetooth' => 'Bluetooth',
      'internet' => en ? 'mobile data' : 'মোবাইল ডাটা',
      'location' => en ? 'location' : 'লোকেশন',
      'airplane' => en ? 'airplane mode' : 'এয়ারপ্লেন মোড',
      'hotspot' => en ? 'hotspot' : 'হটস্পট',
      'display' => en ? 'brightness' : 'ব্রাইটনেস',
      'dnd' => 'Do Not Disturb',
      'battery_saver' => en ? 'battery saver' : 'ব্যাটারি সেভার',
      'assistant' => en ? 'default assistant' : 'ডিফল্ট অ্যাসিস্ট্যান্ট',
      _ => en ? 'settings' : 'সেটিংস',
    };
    const toggles = {'wifi', 'bluetooth', 'internet', 'location', 'airplane', 'hotspot', 'nfc'};
    if (state != null && toggles.contains(target)) {
      return en
          ? 'Android doesn\'t let apps switch $name ${state == 'on' ? 'on' : 'off'} directly, so I opened it for you.'
          : 'Android-এ অ্যাপ নিজে $name ${state == 'on' ? 'চালু' : 'বন্ধ'} করতে পারে না, তাই খুলে দিলাম, এক চাপে করে নিন।';
    }
    return en ? 'Opened $name.' : '$name খুলে দিলাম।';
  }

  String navigate(String place) => en ? 'Showing the way to $place.' : 'ম্যাপে $place-এর রাস্তা দেখাচ্ছি।';
  String search(String q) => en
      ? 'Opened a web search for "$q". The results come from the web, not from Bolo.'
      : '"$q" ওয়েবে খোঁজা হচ্ছে। ফলাফল ওয়েব থেকে আসছে, বলো থেকে নয়।';
  String searchConsentImplicit(String q) => en
      ? 'I can\'t answer that on the phone. Shall I search Google for "$q"? Your question will be sent to Google.'
      : 'এটার উত্তর ফোনে নেই। "$q" কি গুগলে খুঁজব? আপনার প্রশ্নটা গুগলে যাবে।';
  String searchConsent(String q) => en
      ? 'Search Google for "$q"? Your words will be sent to Google.'
      : '"$q" কি গুগলে খুঁজব? আপনার কথাগুলো গুগলে যাবে।';
  String get searchCancelled => en ? "Okay, I didn't search. Nothing was sent." : 'ঠিক আছে, খুঁজিনি। কিছুই পাঠানো হয়নি।';
  String get noApp => en ? "No app on this phone can do that." : 'এই কাজের জন্য ফোনে কোনো অ্যাপ নেই।';
  String media(String action, {required bool verified}) => switch (action) {
        'pause' => en ? 'Paused.' : 'থামিয়ে দিলাম।',
        'play' => en ? 'Playing again.' : 'আবার চালালাম।',
        'next' => en ? 'Next track.' : 'পরের গান।',
        _ => en ? 'Previous track.' : 'আগের গান।',
      };
  String get nothingPlaying => en ? 'Nothing is playing right now.' : 'এখন কিছু বাজছে না।';
  String get mediaNoEffect => en ? "The player didn't respond." : 'প্লেয়ার সাড়া দেয়নি।';
  String camera(bool video) => en ? (video ? 'Opening the video camera.' : 'Opening the camera.') : (video ? 'ভিডিও ক্যামেরা খুলছি।' : 'ক্যামেরা খুলছি।');
  String opened(String app) => en ? 'Opening $app.' : '$app খুলছি।';
  String appNotFound(String app) => en ? "I couldn't find an app called $app." : '"$app" নামে কোনো অ্যাপ পাইনি।';
  String play(String q) => q.isEmpty ? (en ? 'Playing music.' : 'গান চালাচ্ছি।') : (en ? 'Playing $q.' : '$q চালাচ্ছি।');
  String get playFailed => en ? "I couldn't find anything to play it with." : 'চালানোর মতো কোনো অ্যাপ পাইনি।';

  // ---- people ----
  String get calling => en ? 'Calling.' : 'কল করছি।';
  String get dialer => en ? "The number is in the dialer; tap call." : 'ডায়ালারে নম্বর দেওয়া আছে, কল বাটন চাপুন।';
  String get callCancelled => en ? "Okay, I won't call." : 'ঠিক আছে, কল করলাম না।';
  /// The [number] is the last line: two contacts can share a name. It is
  /// shown but not read aloud ([withoutNumberLine]).
  String confirmMessage(String name, String channel, String text, String number) =>
      '${en ? 'Send "$text" to $name on ${channel == 'whatsapp' ? 'WhatsApp' : 'SMS'}?' : '$name-কে ${channel == 'whatsapp' ? 'WhatsApp-এ' : 'SMS-এ'} "$text" পাঠাব। ঠিক আছে?'}'
      '\n${localDigits(number.trim(), lang)}';
  String messageReady(String channel) => en
      ? 'The message is ready in ${channel == 'whatsapp' ? 'WhatsApp' : 'your SMS app'}. Tap Send there.'
      : '${channel == 'whatsapp' ? 'WhatsApp-এ' : 'SMS অ্যাপে'} লেখাটা তৈরি আছে, পাঠাতে Send চাপুন।';
  /// What was seen, not more: the message is in the chat. Whether it was
  /// delivered (or is still waiting for internet) Bolo can't know.
  String messageSent(String name, String channel) => en
      ? 'I pressed Send. Your message to $name is now in the ${channel == 'whatsapp' ? 'WhatsApp' : 'SMS'} chat.'
      : 'Send চেপেছি। $name-কে লেখা মেসেজটা এখন ${channel == 'whatsapp' ? 'WhatsApp' : 'SMS'} চ্যাটে দেখা যাচ্ছে।';
  String messageUnsure(String channel) => en
      ? 'I pressed Send in ${channel == 'whatsapp' ? 'WhatsApp' : 'your SMS app'}, but couldn\'t see whether it went. Please check there.'
      : '${channel == 'whatsapp' ? 'WhatsApp-এ' : 'SMS অ্যাপে'} Send চেপেছি, কিন্তু গেছে কি না বুঝতে পারিনি। একবার দেখে নিন।';

  /// The user pressed Send first (v1.9.6). Seen in the chat; not "delivered".
  String messageAlreadySent(String name, String channel) => en
      ? 'Your message to $name is already in the ${channel == 'whatsapp' ? 'WhatsApp' : 'SMS'} chat. I didn\'t press Send.'
      : '$name-কে লেখা মেসেজটা ${channel == 'whatsapp' ? 'WhatsApp' : 'SMS'} চ্যাটে চলে এসেছে। আমি Send চাপিনি।';

  /// Nothing was pressed and the words aren't waiting in the box (v1.9.6).
  String messageNotInBox(String channel) => en
      ? 'I didn\'t press Send, and I can\'t see the message waiting in ${channel == 'whatsapp' ? 'WhatsApp' : 'your SMS app'}. Please check there whether it went before sending it again.'
      : 'আমি Send চাপিনি, আর ${channel == 'whatsapp' ? 'WhatsApp-এ' : 'SMS অ্যাপে'} লেখাটা অপেক্ষায় দেখছি না। আবার পাঠানোর আগে দেখে নিন গেছে কি না।';
  String get sendNeedsAccess => en
      ? 'To let me press Send for you, turn on Screen control in You, Phone access.'
      : 'আমি নিজে Send চাপতে পারি, যদি "আপনি → ফোনের অনুমতি" থেকে স্ক্রিন কন্ট্রোল চালু করেন।';
  String get noWhatsapp => en ? "WhatsApp isn't installed, so I used SMS." : 'এই ফোনে WhatsApp নেই, তাই SMS-এ দিচ্ছি।';
  String get noNumber => en ? "That contact has no phone number." : 'এই কন্টাক্টে কোনো ফোন নম্বর নেই।';
  String get emailReady => en ? 'The draft is open in your email app. Check it and tap Send.' : 'ইমেইল অ্যাপে খসড়া খোলা হলো, দেখে Send চাপুন।';
  String get contactForm => en ? 'The new contact is filled in; tap Save.' : 'নতুন কন্টাক্টের পাতা পূরণ করে দিলাম, Save চাপুন।';
  String remembered(String alias, String name) =>
      en ? 'Got it: "$alias" means $name.' : 'মনে রাখলাম: "$alias" মানে $name।';
  String get failed => en ? 'That didn\'t work.' : 'কাজটা হলো না।';

  // ---- the user, the day, online answers (v1.3 "Jarvis" features) ----
  String _to(String? name) => name == null || name.isEmpty ? '' : ', $name';
  bool _night(DateTime now) {
    final h = DhakaTime.toDhaka(now).hour;
    return h >= 20 || h < 4;
  }

  String partOfDayGreeting(DateTime now) => switch (DhakaTime.greetingKey(now)) {
        'morning' => en ? 'Good morning' : 'শুভ সকাল',
        'afternoon' => en ? 'Good afternoon' : 'শুভ অপরাহ্ন',
        'evening' => en ? 'Good evening' : 'শুভ সন্ধ্যা',
        _ => en ? 'Hello' : 'হ্যালো',
      };

  /// "আজ মঙ্গলবার, ১ ডিসেম্বর, বাংলা ১৬ অগ্রহায়ণ ১৪৩৩।"
  String dateWithBangla(DateTime now) {
    final b = BanglaDate.of(now);
    return en
        ? 'Today is ${DhakaTime.formatDate(now, 'en')} (${b.format('en')} in the Bangla calendar).'
        : 'আজ ${DhakaTime.formatDate(now, 'bn')}, বাংলা ${b.format('bn')}।';
  }

  String banglaDate(DateTime now) {
    final b = BanglaDate.of(now);
    final day = DhakaTime.formatDate(now, lang).split(',').first;
    return en
        ? "Today is $day, ${b.format('en')} in the Bangla calendar. It's ${b.season('en')}."
        : 'আজ $day, ${b.format('bn')} বঙ্গাব্দ। এখন ${b.season('bn')}।';
  }

  String get onlineConsent => en
      ? 'For this I need the internet: weather comes from Open-Meteo (only the city is sent) and facts from Wikipedia (only the topic is sent). Allow online answers? You can turn this off in Settings.'
      : 'এর উত্তর ইন্টারনেট থেকে আনতে হবে: আবহাওয়া Open-Meteo থেকে (শুধু শহরের নাম যায়), আর তথ্য উইকিপিডিয়া থেকে (শুধু প্রশ্নের বিষয়টা যায়)। অনলাইন উত্তর চালু করব? পরে সেটিংস থেকে বন্ধ করা যাবে।';
  String get onlineDeclined => en ? "Okay, I won't go online. Nothing was sent." : 'ঠিক আছে, ইন্টারনেটে যাইনি। কিছুই পাঠানো হয়নি।';
  String get offline => en ? "I can't reach the internet right now. Please check your connection." : 'এখন ইন্টারনেট পাচ্ছি না। কানেকশনটা একবার দেখুন।';
  String get onlineServer => en ? "The online service didn't answer properly. Please try again later." : 'অনলাইন সার্ভিস ঠিকমতো উত্তর দিল না। একটু পরে আবার চেষ্টা করুন।';

  /// A Wikipedia summary, said in the article's language [textLang].
  String wiki(String text, String textLang) => textLang == 'en' ? 'From Wikipedia: $text' : 'উইকিপিডিয়া থেকে: $text';
  String wikiNotFound(String q) => en
      ? 'I didn\'t find a clear answer on Wikipedia. Shall I search Google for "$q"? Your question will be sent to Google.'
      : 'উইকিপিডিয়াতে পরিষ্কার উত্তর পাইনি। "$q" কি গুগলে খুঁজব? আপনার প্রশ্নটা গুগলে যাবে।';

  String confirmName(String name) => en ? 'Shall I call you $name?' : 'আপনাকে "$name" বলে ডাকব, ঠিক আছে?';
  String nameSaved(String name) => en ? "Nice to meet you, $name! I'll remember your name on this phone." : 'আপনার সাথে পরিচিত হয়ে ভালো লাগল, $name! নামটা এই ফোনে মনে রাখলাম।';
  String nameIs(String name) => en ? 'Your name is $name.' : 'আপনার নাম $name।';
  String get nameUnknown => en ? "I don't know your name yet. Say 'my name is …'." : "আপনার নাম এখনো জানি না। বলুন 'আমার নাম …'।";
  String get nameForgotten => en ? 'Okay, I forgot your name.' : 'ঠিক আছে, আপনার নাম ভুলে গেলাম।';
  String get nameInvalid => en ? "Sorry, I couldn't catch the name. Please say it again, or set it in Settings." : 'দুঃখিত, নামটা ধরতে পারিনি। আবার বলুন, অথবা সেটিংসে লিখে দিন।';

  String coin(bool heads) => en ? (heads ? 'I tossed a coin: heads!' : 'I tossed a coin: tails!') : (heads ? 'টস করলাম: হেড!' : 'টস করলাম: টেল!');
  String dice(int v) => en ? 'I rolled a dice: $v!' : 'ছক্কা ঘোরালাম: ${n(v)}!';
  String randomNumber(int v, int min, int max) => en ? 'A random number from $min to $max: $v.' : '${n(min)} থেকে ${n(max)}-এর মধ্যে একটা সংখ্যা: ${n(v)}।';

  // Briefing pieces.
  String get unlockForPlan => en ? "Unlock the phone and I'll tell you today's plan too." : 'ফোন আনলক করলে আজকের কাজও বলে দেব।';
  String spentYesterday(String amount) => en ? 'Yesterday you spent $amount.' : 'গতকাল খরচ হয়েছে $amount।';
  String lowBattery(int level) => en ? 'Battery is at $level%, so charge it soon.' : 'ব্যাটারি ${n(level)}%, চার্জ দিয়ে নিন।';
  String get briefingEnd => en ? 'Have a great day!' : 'দিনটা ভালো কাটুক!';

  // ---- talking ----
  String alarmList({required bool off}) => off
      ? (en
          ? "Apps can't switch off the Clock app's alarms, so I opened the alarm list. Turn it off there."
          : 'অ্যাপ নিজে ঘড়ির এলার্ম বন্ধ করতে পারে না, তাই এলার্মের তালিকা খুলে দিলাম। ওখান থেকে বন্ধ করুন।')
      : (en ? 'Here are your alarms.' : 'আপনার এলার্মগুলো দেখাচ্ছি।');

  String get noteSaved => en ? 'Saved to your notes.' : 'নোটে রেখে দিলাম।';
  String get noteNotSaved => en ? "Okay, I didn't save it." : 'ঠিক আছে, নোটটা রাখিনি।';
  String get budgetsShown =>
      en ? "Here are your budgets. Set or change one, and it's saved when you tap Save." : 'এই যে আপনার বাজেট। ঠিক করুন বা বদলান; সেভ চাপলে তবেই রাখা হবে।';
  String get savingsShown => en ? 'Here are your savings goals.' : 'এই যে আপনার সঞ্চয়ের লক্ষ্যগুলো।';
  String get notesShown => en ? 'Here are your notes.' : 'এই যে আপনার নোটগুলো।';

  /// A request for a capability that is planned but not built ([feature] is
  /// a [FeatureId] name). Named in the reply language, never pretending.
  String planned(String? feature) {
    final id = FeatureId.values.where((f) => f.name == feature).firstOrNull;
    final name = id == null ? null : featureName(lookupAppLocalizations(Locale(en ? 'en' : 'bn')), id);
    if (name == null) return notUnderstood;
    return en
        ? "$name isn't available in Bolo yet. It's planned; you can see what's coming in Explore."
        : '$name এখনো বলোতে নেই। এটা পরিকল্পনায় আছে; কী কী আসছে তা এক্সপ্লোরে দেখতে পারেন।';
  }

  /// Bolo's own answer for small talk. [now] picks a joke so they vary.
  /// [name]: what the user asked Bolo to call them, if anything.
  String chat(String kind, DateTime now, {String? name, bool goodNight = false}) => switch (kind) {
        'salam' => en ? 'Wa alaikum assalam${_to(name)}! How can I help?' : 'ওয়ালাইকুম আসসালাম${_to(name)}! বলুন, কী করতে পারি?',
        'greeting' => en
            ? "${partOfDayGreeting(now)}${_to(name)}! I'm Bolo. How can I help?"
            : '${partOfDayGreeting(now)}${_to(name)}! আমি বলো। বলুন, কী করতে পারি?',
        'creator' => en
            ? "A small team of students in Bangladesh made me. I'm still learning something new every day!"
            : 'আমাকে বানিয়েছে বাংলাদেশের কয়েকজন শিক্ষার্থীর একটা ছোট দল। আমি প্রতিদিন নতুন কিছু শিখছি!',
        'doing' => en
            ? "Just waiting for you${_to(name)}! Tell me what you need."
            : 'আপনার কথার অপেক্ষায় আছি${_to(name)}! বলুন, কী করতে পারি?',
        'how_are_you' => en ? "I'm doing well, thanks! How about you?" : 'আমি ভালো আছি, ধন্যবাদ! আপনি কেমন আছেন?',
        'fine' => en ? 'Glad to hear it! What can I do for you?' : 'শুনে ভালো লাগল! বলুন, কী করতে পারি?',
        'who' => en
            ? "I'm Bolo, your Bangla voice assistant. Tell me your expenses and reminders, or ask me to call, message, play music, set alarms and more."
            : 'আমি বলো, আপনার বাংলা ভয়েস অ্যাসিস্ট্যান্ট। খরচ, রিমাইন্ডার, কল, মেসেজ, গান, এলার্মসহ ফোনের অনেক কাজ মুখে বললেই করে দিই।',
        'help' => en
            ? "I can keep track of expenses and money you owe or are owed, set reminders and tasks, plan your day, take notes, give you a morning briefing, tell you the weather, answer 'who is…' questions from Wikipedia, call and message people, play music and YouTube, set alarms and timers, turn on the torch, change the volume and show the way on the map. I can also run routines ('I'm going to sleep'), do several things at once, convert katha, bigha and maund, find your phone, type for you in other apps, explain where your money goes and back up your records. Try: 'good morning', 'will it rain tomorrow?' or 'rickshaw fare 50 taka'."
            : "আমি পারি: খরচ আর পাওনা-দেনার হিসাব, রিমাইন্ডার আর কাজের তালিকা, দিনের পরিকল্পনা, নোট, সকালের আপডেট, আবহাওয়া, উইকিপিডিয়া থেকে 'কে/কী' প্রশ্নের উত্তর, কল আর মেসেজ, গান আর ইউটিউব, এলার্ম-টাইমার, টর্চ, ভলিউম আর ম্যাপে রাস্তা। এছাড়া রুটিন ('ঘুমাতে যাচ্ছি'), এক কথায় কয়েকটা কাজ, কাঠা-বিঘা-মণের হিসাব, ফোন খুঁজে দেওয়া, অন্য অ্যাপে লিখে দেওয়া, টাকা কোথায় যাচ্ছে তার বিশ্লেষণ আর ব্যাকআপ। যেমন বলুন: 'শুভ সকাল', 'কাল কি বৃষ্টি হবে?' বা 'রিকশা ভাড়া ৫০ টাকা'।",
        'thanks' => en ? "You're welcome! Just call me if you need anything." : 'আপনাকেও ধন্যবাদ! আর কিছু লাগলে বলবেন।',
        'bye' => _night(now) || goodNight
            ? (en ? 'Good night${_to(name)}! Sleep well. Call me whenever you need me.' : 'শুভ রাত্রি${_to(name)}! ভালো ঘুম হোক। দরকার হলে ডাকবেন।')
            : (en ? 'Bye${_to(name)}! Call me whenever you need me.' : 'আচ্ছা, পরে কথা হবে। দরকার হলে ডাকবেন!'),
        'ok' => en ? 'Okay.' : 'আচ্ছা।',
        'new_conversation' => en
            ? "Okay, let's start fresh. Your records are untouched. What can I do for you?"
            : 'ঠিক আছে, নতুন করে শুরু করছি। আপনার সব তথ্য আগের মতোই আছে। বলুন, কী করতে পারি?',
        'compliment' => en ? "Thank you! That's lovely to hear." : 'ধন্যবাদ! শুনে খুব খুশি হলাম।',
        'joke' => _jokes[now.minute % _jokes.length],
        'story' => _stories[now.minute % _stories.length],
        'reminder_negated' => en
            ? "Okay, I won't set a reminder. To stop one you already have, open Plan."
            : 'ঠিক আছে, রিমাইন্ডার দিচ্ছি না। আগের কোনোটা বন্ধ করতে চাইলে প্ল্যান খুলুন।',
        'reminder_off' => en
            ? "I can't remove a reminder by voice yet. Open Plan and delete it there. I haven't added anything."
            : 'মুখে বলে রিমাইন্ডার মোছা এখনো পারি না। প্ল্যান খুলে ওখান থেকে মুছুন। নতুন কিছু যোগ করিনি।',
        'action_negated' => en ? "Okay, I won't." : 'ঠিক আছে, করছি না।',
        'debt_negated' => en
            ? "Okay, I won't record anything. To record a debt, say for example 'Karim owes me 500 taka'."
            : "ঠিক আছে, কিছু লিখছি না। ধার লিখতে বলুন, যেমন 'করিম আমাকে ৫০০ টাকা দেবে'।",
        'overwhelmed' => en
            ? "That sounds like a lot. Let's take it one step at a time: ask me 'what do I have today?', or tell me each task and I'll note it down."
            : "অনেক চাপ মনে হচ্ছে। চলুন এক এক করে দেখি: বলুন 'আজ কী কী কাজ আছে?', অথবা একটা একটা করে কাজগুলো বলুন, আমি লিখে রাখছি।",
        'bored' => en ? "Shall I play some music? Just say 'play a song'." : "একটা গান চালাই? বলুন 'গান চালাও'।",
        'screenshot' => en
            ? "To take screenshots by voice, turn on Screen control in You → Phone access. Or press the power and volume-down buttons together."
            : 'মুখে বলে স্ক্রিনশট নিতে আপনি ট্যাবের “ফোনের অনুমতি” থেকে স্ক্রিন কন্ট্রোল চালু করুন। অথবা পাওয়ার আর ভলিউম-কমানোর বাটন একসাথে চাপুন।',
        _ => en
            ? "Sorry, I didn't understand that, and I can't chat about everything yet. Try 'rickshaw fare 50 taka', 'what do I have today?' or 'call mom'. If I misheard, tap the pencil to correct it."
            : "দুঃখিত, ঠিক বুঝতে পারিনি, আর সব বিষয়ে এখনো কথা বলতে পারি না। বলতে পারেন: 'রিকশা ভাড়া ৫০ টাকা', 'আজ কী কী কাজ আছে?' বা 'আম্মুকে কল দাও'। ভুল শুনে থাকলে পেনসিলে ট্যাপ করে ঠিক করুন।",
      };

  List<String> get _stories => en
      ? const [
          "A crow found a pot with a little water at the bottom. It couldn't reach it, so it dropped in pebble after pebble until the water rose. Moral: patience and thinking find a way.",
          "A farmer planted one mango seed every year. His neighbours laughed: 'You won't eat those mangoes.' He smiled: 'My grandchildren will.' Years later the whole village ate from his trees.",
        ]
      : const [
          'এক কাকের খুব পানির তেষ্টা পেল। একটা কলসির তলায় একটু পানি ছিল, কিন্তু ঠোঁট পৌঁছায় না। কাক একটা একটা করে নুড়ি ফেলতে লাগল, পানি উপরে উঠে এল। শিক্ষা: ধৈর্য আর বুদ্ধি থাকলে উপায় হয়।',
          'এক কৃষক প্রতি বছর একটা করে আমের চারা লাগাতেন। প্রতিবেশীরা হাসত, "এই আম তো আপনি খেতে পারবেন না।" তিনি হেসে বলতেন, "আমার নাতি-নাতনিরা খাবে।" বহু বছর পর পুরো গ্রাম তাঁর গাছের আম খেল।',
        ];

  List<String> get _jokes => en
      ? const [
          'Why did the robot go on holiday? To recharge its batteries!',
          'Why was the phone wearing glasses? It lost all its contacts!',
          'I tried to write a joke about clocks, but it took too much time.',
        ]
      : const [
          'রোবট কেন ছুটিতে গেল? ব্যাটারি রিচার্জ করতে!',
          'ঘড়ি নিয়ে একটা কৌতুক বলতে চেয়েছিলাম, কিন্তু ওটার সময়ই হলো না!',
          'মোবাইল কেন মন খারাপ করে বসে ছিল? কারণ ওর চার্জ একদম কম ছিল!',
        ];
}
