import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import 'conversions.dart';
import 'tool_phrases.dart';

/// What Bolo says for the v1.5 tools (conversions, routines, several actions
/// at once, find my phone, typing, backup), filled with real results.
extension V15Phrases on ToolPhrases {
  String _t(String bn, String english) => en ? english : bn;

  // ---- conversions ----
  String converted(String value, UnitDef from, double result, UnitDef to) {
    final v = en ? value : toBanglaDigits(value);
    final r = formatAmount(result, lang);
    final line = _t('$v ${from.bn} = $r ${to.bn}।', '$value ${from.en} = $r ${to.en}.');
    if (from.kind == UnitKind.area && (_localLand(from.id) || _localLand(to.id))) {
      return '$line ${_t('(বাংলাদেশের প্রচলিত মাপে: ১ কাঠা = ৭২০ বর্গফুট, ১ বিঘা = ২০ কাঠা, ১ শতাংশ = ৪৩৫.৬ বর্গফুট। কোনো কোনো এলাকায় মাপ আলাদা।)', '(Standard Bangladesh sizes: 1 katha = 720 sq ft, 1 bigha = 20 katha, 1 decimal = 435.6 sq ft. Some areas use other local sizes.)')}';
    }
    if (from.id == 'maund' || to.id == 'maund' || from.id == 'seer' || to.id == 'seer') {
      return '$line ${_t('(১ মণ = ৪০ সের ≈ ৩৭.৩২ কেজি)', '(1 maund = 40 seers ≈ 37.32 kg)')}';
    }
    if (from.id == 'tola' || to.id == 'tola') return '$line ${_t('(১ ভরি = ১১.৬৬৪ গ্রাম)', '(1 tola/bhori = 11.664 g)')}';
    return line;
  }

  static bool _localLand(String id) => id == 'katha' || id == 'bigha' || id == 'decimal';

  String get convertFailed => _t('এই দুটো মাপ একটার সাথে আরেকটা মেলে না।', "Those two units can't be converted into each other.");

  // ---- numbers in words ----
  String numberWords(int value, {required bool taka}) {
    final digits = formatAmount(value.toDouble(), lang);
    final bn = banglaNumberWords(value);
    final english = englishNumberWords(value);
    final enCap = english.isEmpty ? english : english[0].toUpperCase() + english.substring(1);
    return taka
        ? _t('$digits টাকা কথায়: $bn টাকা মাত্র। ইংরেজিতে: $enCap taka only.', '$digits taka in words: $enCap taka only. (Bangla: $bn টাকা মাত্র)')
        : _t('$digits কথায়: $bn। ইংরেজিতে: $enCap.', '$digits in words: $enCap. (Bangla: $bn)');
  }

  // ---- routines ----
  String routineName(String id) => switch (id) {
        'night' => _t('ঘুমের রুটিন', 'Night routine'),
        'morning' => _t('সকালের রুটিন', 'Morning routine'),
        'meeting' => _t('মিটিং/ক্লাস মোড', 'Meeting/class mode'),
        'focus' => _t('ফোকাস মোড', 'Focus mode'),
        _ => _t('স্বাভাবিক মোড', 'Back to normal'),
      };

  String stepRinger(String mode) => switch (mode) {
        'silent' => _t('ফোন সাইলেন্ট', 'phone on silent'),
        'vibrate' => _t('ফোন ভাইব্রেটে', 'phone on vibrate'),
        _ => _t('রিং চালু', 'ringer on'),
      };
  String stepBrightness(int? percent, {bool auto = false}) =>
      auto ? _t('উজ্জ্বলতা অটো', 'brightness automatic') : _t('উজ্জ্বলতা ${n(percent ?? 0)}%', 'brightness ${percent ?? 0}%');
  String get stepMusicPaused => _t('গান থামানো', 'music paused');
  String get stepTorchOff => _t('টর্চ বন্ধ', 'torch off');
  String stepAlarm(int minutes) => _t('${DhakaTime.formatTime(DhakaTime.at(2000, 1, 1, minutes ~/ 60, minutes % 60), lang)}-এ এলার্ম', 'alarm at ${DhakaTime.formatTime(DhakaTime.at(2000, 1, 1, minutes ~/ 60, minutes % 60), lang)}');
  String stepTimer(int minutes) => _t('${n(minutes)} মিনিটের টাইমার', '$minutes-minute timer');

  String get silentFellBack => _t('সাইলেন্টের জন্য “বিরক্ত করবেন না” অনুমতি লাগে, তাই আপাতত ভাইব্রেট করলাম।', 'Silent needs “Do Not Disturb” access, so I used vibrate for now.');
  String get brightnessSkipped => _t('উজ্জ্বলতা বদলাতে “ফোনের অনুমতি” থেকে উজ্জ্বলতার অনুমতি দিন।', 'To change brightness, allow Brightness in You → Phone access.');
  String get noClockApp => _t('ঘড়ি অ্যাপ পাইনি, তাই এলার্ম/টাইমার দিতে পারিনি।', "I couldn't find a Clock app, so no alarm/timer was set.");

  String routineDone(String id, List<String> done, List<String> problems) {
    final head = done.isEmpty
        ? _t('${routineName(id)}: কিছুই বদলাতে পারিনি।', "${routineName(id)}: I couldn't change anything.")
        : _t('${routineName(id)} চালু: ${done.join(', ')}।', '${routineName(id)}: ${_sentence(done.join(', '))}.');
    final tail = switch (id) {
      'night' => _t('শুভ রাত্রি!', 'Good night!'),
      'meeting' => _t('শেষ হলে “মিটিং শেষ” বললেই আগের মতো করে দেব।', 'Say “meeting over” and I will switch things back.'),
      'focus' => _t('মন দিয়ে কাজ করুন; শেষ হলে “ফোকাস শেষ” বলুন।', 'Good luck; say “focus off” when you are done.'),
      _ => '',
    };
    return [head, ...problems, if (tail.isNotEmpty) tail].join(' ');
  }

  String _sentence(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  String routineEmpty(String id) => _t('${routineName(id)}-এ কোনো ধাপ চালু নেই। প্ল্যান → রুটিন থেকে ঠিক করে নিন।', '${routineName(id)} has no steps switched on. Set it up in Plan → Routines.');

  // ---- find my phone ----
  String get findPhoneRinging => _t('ফোন জোরে বাজাচ্ছি (৩০ সেকেন্ড পর্যন্ত)। পেয়ে গেলে “পেয়েছি” চাপুন।', 'Ringing loudly (up to 30 seconds). Tap “Found it” when you have it.');
  String get findPhoneFailed => _t('ফোন বাজাতে পারলাম না।', "I couldn't make the phone ring.");

  // ---- typing into the app in front ----
  String typeConfirm(String text) => _t('সামনের অ্যাপের লেখার ঘরে লিখব: “$text”। পাঠাব না, শুধু লিখব। ঠিক আছে?', 'I will write “$text” into the text box of the app in front (only write it, not send). OK?');
  String typed(String app) => _t('${app.isEmpty ? '' : '$app-এ '}লিখে দিলাম। দেখে নিয়ে পাঠানোর বোতাম আপনিই চাপুন।', 'Written${app.isEmpty ? '' : ' in $app'}. Check it, then tap Send yourself.');
  String get typeNoField => _t('লেখার কোনো ঘর পেলাম না। অ্যাপটার লেখার ঘরে একবার চাপুন, তারপর আবার বলুন।', "I didn't find a text box. Tap the box in the app once, then ask again.");
  String get typeWhichField => _t('কয়েকটা লেখার ঘর আছে। যেখানে লিখতে চান সেখানে একবার চাপুন, তারপর আবার বলুন।', 'There are several text boxes. Tap the one you want once, then ask again.');
  String get typeSecure => _t('পাসওয়ার্ড, পিন বা কোডের ঘরে আমি কখনো লিখি না।', 'I never type into password, PIN or code boxes.');
  String get typeSensitive => _t('এটা পাসওয়ার্ড বা কোডের মতো দেখাচ্ছে, তাই লিখব না।', 'That looks like a password or a code, so I won’t type it.');
  String get askTypeText => _t('কী লিখব?', 'What should I type?');

  // ---- backup ----
  String backupOpened(bool restore) => restore
      ? _t('ব্যাকআপ পাতা খুলে দিলাম। “ফাইল থেকে ফিরিয়ে আনুন” চাপুন।', 'Opened Backup. Tap “Restore from a file”.')
      : _t('ব্যাকআপ পাতা খুলে দিলাম। “ব্যাকআপ ফাইল বানান” চাপুন।', 'Opened Backup. Tap “Create a backup file”.');
}
