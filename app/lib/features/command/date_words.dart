import '../../core/dhaka_time.dart';

/// Days, dates and parts of the day said in Bangla, Banglish or English
/// (v1.9.2). Input: lower-case text with ASCII digits and normalised Bangla.
///
/// Until v1.9.2 the record parser knew only "today", "tomorrow" and "the day
/// after", so "next monday at 9" and "১৫ জানুয়ারি" were quietly proposed for
/// today. A day that is said is now read, or not filled in at all.

const _weekdays = <int, String>{
  DateTime.monday: r'monday|sombar|shombar|সোমবার',
  DateTime.tuesday: r'tuesday|mongolbar|mongalbar|মঙ্গলবার',
  DateTime.wednesday: r'wednesday|budhbar|বুধবার',
  DateTime.thursday: r'thursday|brihospotibar|brihoshpotibar|bishudbar|বৃহস্পতিবার',
  DateTime.friday: r'friday|shukrobar|sukrobar|jummabar|শুক্রবার',
  DateTime.saturday: r'saturday|shonibar|sonibar|শনিবার',
  DateTime.sunday: r'sunday|robibar|rabibar|রবিবার|রোববার',
};
final _anyWeekday = _weekdays.values.join('|');

const _months = [
  'january|jan|জানুয়ারি|জানুয়ারী', 'february|feb|ফেব্রুয়ারি|ফেব্রুয়ারী', 'march|মার্চ', 'april|apr|এপ্রিল',
  'may|মে', 'june|জুন', 'july|জুলাই', 'august|aug|আগস্ট|অগাস্ট', 'september|sept|sep|সেপ্টেম্বর',
  'october|oct|অক্টোবর', 'november|nov|নভেম্বর', 'december|dec|ডিসেম্বর',
];
final _anyMonth = _months.join('|');

/// "friday", "shukrobar", "শুক্রবার", "next monday" → the next such day
/// (today if it is that day). [past]: the latest such day instead, for money
/// already spent or received.
String? weekdayDate(String t, DateTime now, {bool past = false}) {
  final today = DhakaTime.toDhaka(now);
  for (final e in _weekdays.entries) {
    if (!RegExp('(^|[^a-z])(${e.value})([^a-z]|\$)').hasMatch(t)) continue;
    var ahead = (e.key - today.weekday) % 7;
    if (past) {
      if (ahead > 0) ahead -= 7;
      if (ahead == 0 && RegExp(r'last|goto|গত').hasMatch(t)) ahead = -7;
    } else if (ahead == 0 && RegExp(r'next|porer|পরের|agami|আগামী').hasMatch(t)) {
      ahead = 7;
    }
    return DhakaTime.isoDate(DhakaTime.at(today.year, today.month, today.day + ahead, 12));
  }
  return null;
}

final _dayMonth = RegExp('(?<!\\d)(\\d{1,2})(?:st|nd|rd|th|ই|শে|লা|রা|ঠা)?(?: of)? ?($_anyMonth)(?![a-zঀ-৿])(?:,? ?(20\\d\\d))?');
final _monthDay = RegExp('(?<![a-zঀ-৿])($_anyMonth) (\\d{1,2})(?:st|nd|rd|th)?(?![\\d:])(?:,? ?(20\\d\\d))?');
final _dayOnly = RegExp(r'(?<!\d)(\d{1,2}) ?(?:tarikh|তারিখ)|(?:^|\s)on the (\d{1,2})(?:st|nd|rd|th)');

/// A calendar date said in words: "5 January", "January 5", "১৫ জানুয়ারি",
/// "15 tarikh". Without a year (or month) it is the next such date, or the
/// latest one when [past]. [found] is false when no date was said; [iso] is
/// null when one was said that doesn't exist ("31 February").
({bool found, String? iso}) calendarDate(String t, DateTime now, {bool past = false}) {
  final today = DhakaTime.toDhaka(now);
  final todayIso = DhakaTime.isoDate(now);
  String? iso(int y, int m, int d) {
    final s = '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
    return DhakaTime.parseIsoDate(s) == null ? null : s;
  }

  bool passed(String s) => past ? s.compareTo(todayIso) > 0 : s.compareTo(todayIso) < 0;

  final dm = _dayMonth.firstMatch(t), md = _monthDay.firstMatch(t);
  if (dm != null || md != null) {
    final day = int.parse(dm != null ? dm.group(1)! : md!.group(2)!);
    final name = dm != null ? dm.group(2)! : md!.group(1)!;
    final year = int.tryParse((dm != null ? dm.group(3) : md!.group(3)) ?? '');
    final month = _months.indexWhere((m) => m.split('|').contains(name)) + 1;
    if (year != null) return (found: true, iso: iso(year, month, day));
    final s = iso(today.year, month, day);
    if (s != null && !passed(s)) return (found: true, iso: s);
    return (found: true, iso: iso(today.year + (past ? -1 : 1), month, day));
  }
  final only = _dayOnly.firstMatch(t);
  if (only != null) {
    final day = int.parse(only.group(1) ?? only.group(2)!);
    // The next month that has this day ("31 tarikh" said in February).
    for (var i = 0; i < 3; i++) {
      final m = DhakaTime.at(today.year, today.month + (past ? -i : i), 1, 12);
      final s = iso(m.year, m.month, day);
      if (s != null && !passed(s)) return (found: true, iso: s);
    }
    return (found: true, iso: null);
  }
  return (found: false, iso: null);
}

/// How often, as said. [unsupported]: a rhythm Bolo can't keep (weekdays
/// only, monthly, every other day): it must be said, never turned into another.
({String repeat, bool unsupported}) repeatSaid(String t) {
  bool has(String p) => RegExp(p).hasMatch(t);
  if (has(r'week ?days?([^a-z]|$)|working days?|every (other|second|alternate) |every (month|year)|monthly|yearly|proti ?ma(sh|s)|protima(sh|s)|প্রতি ?মাস|প্রতি ?বছর|ek din por ?por|একদিন পর ?পর|এক দিন পর ?পর')) {
    return (repeat: 'none', unsupported: true);
  }
  if (has(r'(^|[^a-z])roj([^a-z]|$)|রোজ|protidin|প্রতিদিন|proti din|every ?day|daily|every (morning|night|evening|afternoon)|প্রতি (রাত|সকাল)|proti (rat|sokal|shokal)')) {
    return (repeat: 'daily', unsupported: false);
  }
  if (has('protisoptah|proti (soptah|shoptah)|প্রতি ?সপ্তাহ|every week(?!day|end)|weekly|(every|proti|প্রতি) ?($_anyWeekday)')) {
    return (repeat: 'weekly', unsupported: false);
  }
  return (repeat: 'none', unsupported: false);
}

/// "sokal" → 9, "dupur" → 13, "bikal" → 16, "shondha" → 18, "rat" → 21.
int? dayPartHour(String t) {
  if (RegExp(r'sokal|shokal|সকাল|morning|bhor|ভোর').hasMatch(t)) return 9;
  if (RegExp(r'dupur|দুপুর|(?<!after)noon').hasMatch(t)) return 13;
  if (RegExp(r'bikal|bikel|বিকাল|বিকেল|afternoon').hasMatch(t)) return 16;
  if (RegExp(r'shondha|sondha|সন্ধ্যা|evening').hasMatch(t)) return 18;
  if (RegExp(r'(^|[^a-z])rat(e|er)?(?![a-z])|রাত|night|tonight').hasMatch(t)) return 21;
  return null;
}

/// English clock times without "am"/"pm": "at 10", "by 5", "8 in the
/// morning". Only for reminders and tasks, where a bare number after "at" is
/// a time. Never an amount, a duration or a day of the month.
final bareClock = RegExp(
  '(?:^|\\s)(?:(?:at|by|around|about|before|after) (\\d{1,2})(?:[:.](\\d{2}))?(?!\\d|[:.]\\d|(?:st|nd|rd|th)| ?(?:%|taka|tk|৳|k(?![a-z])|minutes?|mins?|hours?|hrs?|days?|weeks?|$_anyMonth))'
  '|(\\d{1,2})(?:[:.](\\d{2}))? (?=in the (?:morning|afternoon|evening)|at night))',
);

/// "don't remind me", "মনে করিয়ে দিও না": asks for no reminder. ("Don't
/// forget to remind me" and "remind me not to be late" do ask for one.)
bool isNegatedReminder(String t) =>
    RegExp(r"(don.?t|do not|never|no need to|stop) (need to |have to )?remind|(remind|reminder) (koro|korio|diyo|dio|dao|lagbe|dorkar) ?(na|nai|nei)([^a-z]|$)"
            r'|mone kor(iye|ie|ay|aye)? ?(dio|diyo|dite hobe|dewa lagbe|dewar dorkar|dibe|diben|deben) (na|nai|nei)([^a-z]|$)'
            r'|মনে কর(িয়ে|িয়ে|ায়ে)? ?(দিও|দিয়ো|দিও|দিতে হবে|দেওয়া লাগবে|দেওয়ার দরকার|দিবে|দেবেন) (না|নাই|নেই)(?![ঀ-৿])|রিমাইন্ডার? (দিও|দিতে হবে|লাগবে|দরকার) (না|নাই|নেই)(?![ঀ-৿])')
        .hasMatch(t) &&
    !RegExp(r"(don.?t|do not|never) forget|bhule|vule|ভুলে|ভুলো").hasMatch(t);

/// Days, dates and rhythms, to leave out of a reminder's or task's title.
List<String> get dateWordPatterns => [
      '(?<![a-z0-9০-৯])(on )?[0-9০-৯]{1,2}(st|nd|rd|th|ই|শে|লা|রা|ঠা)?( of)? ?($_anyMonth)(?![a-zঀ-৿])(,? ?[2২][0০][0-9০-৯]{2})?(( e| te)(?![a-z]))?',
      '(?<![a-zঀ-৿])(on )?($_anyMonth) [0-9০-৯]{1,2}(st|nd|rd|th)?(?![0-9০-৯:])(,? ?[2২][0০][0-9০-৯]{2})?',
      r'(?<![0-9০-৯])[0-9০-৯]{1,2} ?(tarikhe?|তারিখে|তারিখ)(?![a-zঀ-৿])|(?<![a-z])on the \d{1,2}(st|nd|rd|th)(?![a-z])',
      '(?<![a-zঀ-৿])(on |by |every |proti ?|next |this |agami |porer |ei |প্রতি ?|আগামী |পরের |এই )?($_anyWeekday)(ে|এ| e(?![a-z]))?(?![a-zঀ-৿])',
      r'\b(every ?day|every (week ?day|week|month|year)|daily|weekly|monthly|protidin|proti (din|soptah|shoptah|mash|mas)|roj)\b( e(?![a-z]))?',
      r'(প্রতি ?(দিন|সপ্তাহে|মাসে|বছর)|রোজ)(?![ঀ-৿])',
    ];
