import '../../../core/dhaka_time.dart';
import '../../phone/phone_text.dart';
import 'tool_phrases.dart';

/// What Bolo says for the phone-access tools (v1.4), filled with what
/// Android really returned.
extension PhonePhrases on ToolPhrases {
  String _t(String bn, String english) => en ? english : bn;
  String get _where => _t('আপনি ট্যাবের “ফোনের অনুমতি”', 'You → Phone access');

  /// The dialog was refused (or Android won't ask again).
  String permissionDenied(String permission) {
    final name = PhoneText(en).name(permission);
    return _t('ঠিক আছে, অনুমতি ছাড়া এটা পারব না ($name)। চাইলে পরে $_where থেকে চালু করতে পারবেন।',
        "Okay, I can't do that without permission ($name). You can allow it any time in $_where.");
  }

  /// A special access is off; Bolo opened its Android page.
  String specialAccessOff(String access) {
    final name = PhoneText(en).name(access);
    return _t('এর জন্য অ্যান্ড্রয়েড সেটিংসে বলোর “$name” চালু করতে হবে। পাতাটা খুলে দিলাম; চালু করে আবার বলুন।',
        'For this, switch on “$name” for Bolo in Android settings. I opened the page; turn it on and ask again.');
  }

  String get notConnected => _t('অনুমতি আছে, কিন্তু অ্যান্ড্রয়েড এখনো বলোর সেবাটা চালু করেনি। একবার বন্ধ করে আবার চালু করুন।',
      "It's allowed, but Android hasn't started Bolo's service yet. Switch it off and on once.");

  // ---- location ----
  String get locationOff => _t('ফোনের লোকেশন বন্ধ। কুইক সেটিংস থেকে চালু করে আবার বলুন।', 'Location is off on the phone. Turn it on in quick settings and ask again.');
  String get locationUnavailable => _t('এই মুহূর্তে লোকেশন পেলাম না। একটু পরে আবার চেষ্টা করুন।', "I couldn't get the location right now. Please try again in a moment.");
  /// Far from every town Bolo knows: the approximate position instead of a name.
  String whereAmIFar(double lat, double lon, String place, int km) => _t(
      'অফলাইনে এই জায়গার নাম বলতে পারছি না। আপনার আনুমানিক অবস্থান ${n(lat.toStringAsFixed(2))}, ${n(lon.toStringAsFixed(2))} (আমার জানা সবচেয়ে কাছের শহর $place, প্রায় ${n(km)} কিমি দূরে)।',
      "I can't name this place offline. Your approximate position is ${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)} (the nearest town I know, $place, is about $km km away).");
  String whereAmI(String place, int km) => km <= 15
      ? _t('আপনি এখন $place এলাকায় আছেন।', "You're in the $place area.")
      : _t('আপনি $place থেকে প্রায় ${n(km)} কিমি দূরে আছেন (আমার জানা সবচেয়ে কাছের শহর)।', "You're about $km km from $place, the nearest town I know.");
  String get shareLocationConfirm => _t('আপনার এখনকার লোকেশন শেয়ার করব? শেয়ার মেনু খুলব, কাকে পাঠাবেন আপনি বাছবেন।',
      "Share your current location? I'll open the share menu and you choose who gets it.");
  String get shareLocationText => _t('আমার এখনকার লোকেশন', 'My current location');
  String get shareLocationOpened => _t('অ্যাপ আর মানুষ বেছে পাঠিয়ে দিন। আমি নিজে কিছু পাঠাইনি।', "Pick the app and the person, then send it. I didn't send anything myself.");

  // ---- calendar ----
  String _day(String day) => switch (day) {
        'tomorrow' => _t('কাল', 'Tomorrow'),
        'week' => _t('এই সপ্তাহে', 'This week'),
        _ => _t('আজ', 'Today'),
      };
  String calendarNone(String day) => _t('${_day(day)} ক্যালেন্ডারে কিছু নেই।', '${_day(day)} there is nothing on your calendar.');
  String calendarEvents(String day, List<({String title, DateTime begin, bool allDay})> events, {required bool week}) {
    final items = events.take(6).map((e) {
      final when = e.allDay
          ? _t('সারাদিন', 'all day')
          : week
              ? '${DhakaTime.formatDate(e.begin, lang).split(',').first} ${DhakaTime.formatTime(e.begin, lang)}'
              : DhakaTime.formatTime(e.begin, lang);
      final title = e.title.isEmpty ? _t('(নাম নেই)', '(no title)') : e.title;
      return '$when: $title';
    }).join(en ? '; ' : '; ');
    final more = events.length > 6 ? _t(' আরও ${n(events.length - 6)}টি আছে।', ' And ${events.length - 6} more.') : '';
    return '${_day(day)}: $items${en ? '.' : '।'}$more';
  }

  // ---- calls ----
  String get callsNone => _t('সাম্প্রতিক কোনো কল নেই।', 'No recent calls.');
  String get missedNone => _t('কোনো মিসড কল নেই।', 'No missed calls.');
  String callKind(String type) => switch (type) {
        'missed' => _t('মিসড কল', 'missed'),
        'incoming' => _t('এসেছিল', 'incoming'),
        'outgoing' => _t('আপনি করেছিলেন', 'outgoing'),
        'rejected' => _t('কেটে দিয়েছিলেন', 'declined'),
        _ => _t('কল', 'call'),
      };
  String calls(List<({String who, String type, DateTime when})> list, {required bool missed}) {
    final items = list.map((c) {
      final when = '${_dayOf(c.when)} ${DhakaTime.formatTime(c.when, lang)}';
      return missed ? '${c.who}, $when' : '${c.who} (${callKind(c.type)}), $when';
    }).join('; ');
    return missed
        ? _t('মিসড কল: $items।', 'Missed calls: $items.')
        : _t('সাম্প্রতিক কল: $items।', 'Recent calls: $items.');
  }
  /// "today" / "yesterday" / the weekday and date.
  String _dayOf(DateTime when) {
    final days = DhakaTime.startOfDay(DateTime.now()).difference(DhakaTime.startOfDay(when)).inDays;
    if (days == 0) return _t('আজ', 'today');
    if (days == 1) return _t('গতকাল', 'yesterday');
    final d = DhakaTime.formatDate(when, lang).split(',');
    return d.length > 1 ? '${d[0]},${d[1]}' : d.first;
  }

  String get noCallBack => _t('কল ব্যাক করার মতো কোনো কল পেলাম না।', "I didn't find a call to return.");
  String callBackConfirm(String who) => _t('$who-কে কল ব্যাক করব?', 'Call back $who?');
  String callingBack(String who) => _t('$who-কে কল করছি।', 'Calling $who.');
  String dialerBack(String who) => _t('ডায়ালারে $who-এর নম্বর দিলাম, কল বোতাম চাপুন।', "I put $who's number in the dialer; tap call.");
  String get unknownNumber => _t('অচেনা নম্বর', 'an unknown number');

  // ---- notifications ----
  String get notificationsNone => _t('এখন কোনো নোটিফিকেশন নেই।', 'No notifications right now.');
  String notificationsNoneFrom(String app) => _t('$app-এর কোনো নতুন নোটিফিকেশন নেই।', 'Nothing new from $app.');
  String notifications(List<({String app, String title, String text})> items) {
    final lines = items.map((i) {
      final who = i.title.isEmpty ? i.app : '${i.app}, ${i.title}';
      return '$who: “${i.text.isEmpty ? i.title : i.text}”';
    }).join('; ');
    return _t('${n(items.length)}টি নোটিফিকেশন। $lines', '${items.length} notification${items.length == 1 ? '' : 's'}. $lines');
  }

  // ---- SMS ----
  String get smsNone => _t('পড়ার মতো কোনো এসএমএস নেই।', 'There are no SMS to read.');
  String sms(List<({String from, String text, DateTime when})> list, int skipped) {
    final lines = list.map((m) => '${m.from}, ${DhakaTime.formatTime(m.when, lang)}: “${m.text}”').join('; ');
    final skip = skipped > 0 ? _t(' (${n(skipped)}টি OTP/পিনের মেসেজ পড়িনি।)', ' (I skipped $skipped OTP/PIN message${skipped == 1 ? '' : 's'}.)') : '';
    return _t('শেষ এসএমএস: $lines$skip', 'Latest SMS: $lines$skip');
  }
  String moneySmsFound(int count) => _t('${n(count)}টি লেনদেনের এসএমএস পেলাম। দেখে নিয়ে যেটা রাখতে চান “যোগ করুন” চাপুন; নিশ্চিত না করলে কিছুই সেভ হবে না।',
      'I found $count transaction SMS. Check them and tap Add for each one you want; nothing is saved until you confirm.');
  String get moneySmsOpened => _t('গত ৩০ দিনের লেনদেনের এসএমএস খুললাম। যেটা রাখতে চান “যোগ করুন” চাপুন; নিশ্চিত না করলে কিছুই সেভ হবে না।',
      "Here are the transaction SMS from the last 30 days. Tap Add for each one you want; nothing is saved until you confirm.");
  String briefingCalendar(int count, String first) => count == 0
      ? ''
      : _t('ক্যালেন্ডারে আজ ${n(count)}টি ইভেন্ট, প্রথমটা $first।', 'Your calendar has $count event${count == 1 ? '' : 's'} today; first: $first.');
  String briefingMissed(int count) => count == 0
      ? ''
      : _t('${n(count)}টি মিসড কল আছে।', 'You have $count missed call${count == 1 ? '' : 's'}.');
  String get moneySmsNone => _t('গত ৩০ দিনে নতুন কোনো লেনদেনের এসএমএস পাইনি।', "I didn't find any new transaction SMS in the last 30 days.");

  // ---- screen control ----
  String screenDone(String action) => switch (action) {
        'back' => _t('পেছনে গেলাম।', 'Went back.'),
        'home' => _t('হোম স্ক্রিনে গেলাম।', 'Home screen.'),
        'recents' => _t('সাম্প্রতিক অ্যাপগুলো খুললাম।', 'Here are your recent apps.'),
        'notifications' => _t('নোটিফিকেশন খুললাম।', 'Opened the notifications.'),
        'quick_settings' => _t('কুইক সেটিংস খুললাম।', 'Opened quick settings.'),
        'screenshot' => _t('স্ক্রিনশট নিলাম।', 'Took a screenshot.'),
        'lock' => _t('ফোন লক করলাম।', 'Locked the phone.'),
        'scroll_down' => _t('নিচে স্ক্রল করলাম।', 'Scrolled down.'),
        'scroll_up' => _t('ওপরে স্ক্রল করলাম।', 'Scrolled up.'),
        'power_menu' => _t('পাওয়ার মেনু খুললাম।', 'Opened the power menu.'),
        _ => _t('করলাম।', 'Done.'),
      };
  String screenRead(String app, String text) => _t('$app-এ লেখা আছে: $text', 'On $app: $text');
  String get screenEmpty => _t('ওই স্ক্রিনে পড়ার মতো কোনো লেখা পেলাম না।', "I couldn't find any text on that screen.");
  String get screenNoApp => _t('বলোর পেছনে কোনো অ্যাপ খোলা নেই। আগে অ্যাপটা খুলে তারপর ডাকুন।', "There's no app open behind Bolo. Open the app first, then call me.");
  String get screenPrivate => _t('এটা ব্যক্তিগত অ্যাপ (ব্যাংক, বিকাশ বা পাসওয়ার্ড), তাই আমি পড়ব বা চাপব না।', "That's a private app (banking, bKash or passwords), so I won't read or touch it.");
  String get screenProtected => _t('অ্যান্ড্রয়েডের সেটিংস বা অনুমতির পাতায় আমি হাত দিই না।', "I don't touch Android's settings or permission screens.");
  String get screenRisky => _t('নিরাপত্তার জন্য পাঠান, পেমেন্ট, নিশ্চিত, মুছুন বা অনুমতির বোতাম আমি চাপি না। এটা নিজে চাপুন।',
      "For your safety I don't press send, pay, confirm, delete or allow buttons. Please tap it yourself.");
  String screenNotFound(String label) => _t('স্ক্রিনে “$label” পেলাম না।', "I couldn't find “$label” on the screen.");
  String get screenNotScrollable => _t('ওখানে স্ক্রল করার কিছু নেই।', 'There is nothing to scroll there.');
  String get screenEdge => _t('আর স্ক্রল হচ্ছে না, একদম শেষে।', "It won't scroll further; that's the end.");
  String tapConfirm(String label) => _t('বলোর পেছনের অ্যাপে “$label” চাপব?', 'Tap “$label” in the app behind me?');
  String tapped(String label) => _t('“$label” চাপলাম।', 'Tapped “$label”.');
  String get askLabel => _t('কোন বোতামটা চাপব?', 'Which button should I tap?');
  String get screenUnsupported => _t('এই অ্যান্ড্রয়েড ভার্সনে এটা করা যায় না।', "This Android version can't do that.");

  // ---- brightness ----
  String brightness(int? percent, {bool auto = false}) => auto
      ? _t('উজ্জ্বলতা এখন অটোতে।', 'Brightness is on automatic.')
      : _t('উজ্জ্বলতা এখন ${n(percent ?? 0)}%।', 'Brightness is now ${percent ?? 0}%.');

  // ---- phone access ----
  String get phoneAccessOpened => _t('এই যে ফোনের সব অনুমতি। যেটা চান চালু করুন; নিজে থেকে কিছুই চালু হয় না।',
      "Here's everything Bolo can use. Allow what you want; nothing turns on by itself.");
}
