import '../../core/bangla_digits.dart';

/// Prepares a recognised (or typed) sentence for Bolo's understanding layer.
///
/// Rules (docs/14 § Transcript handling):
/// - The **original transcript is always kept** ([PreparedTranscript.original])
///   and is what the user sees on cards ("Heard: …").
/// - Only meaning-preserving rewrites: number words that are clearly a time
///   or an amount ("দশটায়" → "10টায়", "পঞ্চাশ টাকা" → "50 টাকা"),
///   "10 a.m." → "10 am", and the assistant's name said in front
///   ("Bolo, …"). Names and other words are never changed.
/// - English said to a Bangla recognizer comes back in Bangla letters
///   ("রিমাইন্ড মি টু কল রহিম টুমরো"). [englishFromBanglaScript] can spell
///   such words in English again, but it is only used when the sentence is
///   mostly made of them **and** the normal reading understood nothing.
class PreparedTranscript {
  const PreparedTranscript({required this.original, required this.text, this.englishReading});

  /// Exactly what the recognizer (or keyboard) produced, trimmed.
  final String original;

  /// [original] with the safe rewrites applied. Used for understanding.
  final String text;

  /// An English reading of Bangla-script English, or null when the sentence
  /// isn't mostly English words (then it must not be used).
  final String? englishReading;
}

PreparedTranscript prepareTranscript(String raw, {String? assistantName}) {
  final original = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  var text = normalizeBangla(original);
  text = stripAssistantName(text, assistantName: assistantName);
  text = dottedMeridiem(text);
  text = numberWordsToDigits(text);
  final english = englishFromBanglaScript(text);
  return PreparedTranscript(
    original: original,
    text: text.isEmpty ? original : text,
    englishReading: english == null ? null : numberWordsToDigits(dottedMeridiem(english)),
  );
}

// ---------------------------------------------------------------------------
// The assistant's name in front of a request.

/// "Bolo, remind me…" / "hey Bolo remind me…" / "বলো, কাল…" → the request.
///
/// "বলো"/"bolo" is also the verb "say", so a bare leading "bolo" is removed
/// only when a comma follows it or a greeting ("hey", "ok") comes before it.
String stripAssistantName(String text, {String? assistantName}) {
  final names = <String>{'bolo', 'বলো', if (assistantName != null && assistantName.trim().isNotEmpty) assistantName.trim().toLowerCase()};
  final alt = names.map(RegExp.escape).join('|');
  final greeted = RegExp('^(?:hey|hi|hello|ok|okay|হে|হেই|ওকে|হ্যালো)\\s+(?:$alt)(?=[\\s,.!।]|\$)[\\s,.!।]*', caseSensitive: false, unicode: true);
  final comma = RegExp('^(?:$alt)\\s*[,.!।]+\\s*', caseSensitive: false, unicode: true);
  for (final re in [greeted, comma]) {
    final m = re.firstMatch(text);
    if (m != null && m.end < text.length) return text.substring(m.end).trim();
  }
  return text;
}

// ---------------------------------------------------------------------------
// "10 a.m." (how Google's English recognizer writes it) → "10 am".

String dottedMeridiem(String text) => text
    .replaceAllMapped(RegExp(r'(?<=\d\s?)([ap])\.\s?m\.?(?![a-z])', caseSensitive: false), (m) => '${m[1]!.toLowerCase()}m')
    .replaceAll(RegExp(r"o['’]\s?clock", caseSensitive: false), 'oclock');

// ---------------------------------------------------------------------------
// Number words → digits, only in front of a time or money unit.

const _bnNumbers = <String, num>{
  'এক': 1,
  'দুই': 2,
  'দু': 2,
  'তিন': 3,
  'চার': 4,
  'পাঁচ': 5,
  'ছয়': 6,
  'ছ': 6,
  'সাত': 7,
  'আট': 8,
  'নয়': 9,
  'দশ': 10,
  'এগারো': 11,
  'এগার': 11,
  'বারো': 12,
  'বার': 12,
  'তেরো': 13,
  'চৌদ্দ': 14,
  'পনেরো': 15,
  'পনের': 15,
  'ষোলো': 16,
  'ষোল': 16,
  'সতেরো': 17,
  'আঠারো': 18,
  'উনিশ': 19,
  'বিশ': 20,
  'কুড়ি': 20,
  'পঁচিশ': 25,
  'ত্রিশ': 30,
  'তিরিশ': 30,
  'পঁয়ত্রিশ': 35,
  'চল্লিশ': 40,
  'পঁয়তাল্লিশ': 45,
  'পঞ্চাশ': 50,
  'ষাট': 60,
  'সত্তর': 70,
  'আশি': 80,
  'নব্বই': 90,
  'দেড়': 1.5,
  'আড়াই': 2.5,
};

const _enNumbers = <String, num>{
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
  'eleven': 11, 'twelve': 12, 'fifteen': 15, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
  'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
  // Banglish
  'ek': 1, 'dui': 2, 'tin': 3, 'char': 4, 'panch': 5, 'pach': 5, 'choy': 6, 'chhoy': 6, 'saat': 7, 'sat': 7,
  'aat': 8, 'noy': 9, 'dosh': 10, 'dos': 10, 'egaro': 11, 'baro': 12, 'ponero': 15, 'bish': 20, 'pochish': 25,
  'tirish': 30, 'trish': 30, 'chollish': 40, 'ponchash': 50, 'panchash': 50, 'shat': 60, 'sottor': 70, 'ashi': 80,
  'nobboi': 90, 'der': 1.5, 'arai': 2.5,
};

/// "সাড়ে দশটায়" = 10:30, "সোয়া" = quarter past, "পৌনে" = quarter to.
const _bnFraction = {'সাড়ে': 30, 'সোয়া': 15, 'পৌনে': -15};
const _enFraction = {'share': 30, 'sare': 30, 'saare': 30, 'shoa': 15, 'poune': -15};

/// Units after which a number word really is a number. "একটা" (= "a") and
/// "দুইটা" (= "two of") are left alone: only "টায়", "টার", "টা বাজে" count.
final _bnUnit = RegExp(r'^(?:টায়|টায়|টার|টা বাজে|টা বাজে|বাজে|টাকা|ঘণ্টা|ঘন্টা|মিনিট|শো|শ|হাজার|লাখ|লক্ষ)');
final _enUnit = RegExp(
  r'^(?:tay|tar|ta baje|baje|taka|tk|am|pm|oclock|minutes?|mins?|hours?|ghonta|sho|hajar|hazar|thousand|hundred|lakh)(?![a-z])',
  caseSensitive: false,
);

final _spent = RegExp(r'\b(?:spent|paid|bought|cost)\b', caseSensitive: false);
final _big = RegExp(r'hundred|thousand|hajar|hazar|\d*sho\b', caseSensitive: false);

/// Converts number words to digits where a unit follows, and adds up
/// compounds so money is never read wrongly ("পাঁচশ পঞ্চাশ টাকা" = 550,
/// "দেড় হাজার" = 1500, "সাড়ে দশটায়" = 10:30).
String numberWordsToDigits(String text) {
  var out = _convert(text, _bnNumbers, _bnFraction, _bnUnit, bangla: true);
  out = _convert(out, _enNumbers, _enFraction, _enUnit, bangla: false);
  return out;
}

String _convert(String text, Map<String, num> words, Map<String, int> fractions, RegExp unit, {required bool bangla}) {
  // Longest first, so "পঁচিশ" isn't read as "পঁ" + …, "দুই" before "দু".
  final keys = words.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  final numberWord = keys.map(RegExp.escape).join('|');
  final hundred = bangla ? '(?:\\s?(?:শো|শ)(?![ঀ-৿]))' : '(?:(?:\\s?sho|\\s?hundred)(?![a-z]))';
  final thousand = bangla ? '(?:\\s?হাজার|\\s?লাখ|\\s?লক্ষ)' : '(?:\\s?hajar|\\s?hazar|\\s?thousand|\\s?lakh)';
  final frac = fractions.keys.map(RegExp.escape).join('|');
  final boundary = bangla ? r'(?<![ঀ-৿])' : r'(?<![a-zA-Z])';
  // One number: [fraction] word [hundred] [thousand], repeated with spaces.
  final part = '(?:$numberWord)$hundred?$thousand?';
  final and = bangla ? '' : '(?:and\\s)?';
  final run = RegExp('$boundary(?:($frac)\\s?)?((?:$part)(?:\\s$and(?:$part))*)', caseSensitive: false, unicode: true);
  return text.replaceAllMapped(run, (m) {
    final rest = text.substring(m.end);
    final unitMatch = unit.firstMatch(rest.trimLeft());
    // "spent two hundred fifty on lunch": no unit, but clearly money.
    if (unitMatch == null && (bangla || !_spent.hasMatch(text) || !_big.hasMatch(m[2]!))) return m[0]!;
    // A word ending right before a unit that is itself a multiplier was
    // already folded in ("পাঁচশ" + "টাকা").
    final value = _value(m[2]!, words, bangla: bangla);
    if (value == null) return m[0]!;
    final fraction = m[1] == null ? null : fractions[m[1]!.toLowerCase()];
    if (fraction == 30 && value >= 100) {
      // Money: "সাড়ে তিন হাজার" = 3500, "সাড়ে পাঁচশ" = 550.
      final run = m[2]!.toLowerCase();
      final half = RegExp(r'লাখ|লক্ষ|lakh').hasMatch(run)
          ? 50000
          : RegExp(r'হাজার|hajar|hazar|thousand').hasMatch(run)
          ? 500
          : 50;
      return _fmt(value + half);
    }
    if (fraction != null) {
      // Only for clock times: "সাড়ে দশটায়" → "10:30টায়".
      if (value != value.roundToDouble() || value < 1 || value > 12) return m[0]!;
      var h = value.toInt();
      var min = fraction;
      if (min < 0) {
        h = h == 1 ? 12 : h - 1;
        min = 60 + min;
      }
      return '$h:${min.toString().padLeft(2, '0')}';
    }
    if (value != value.roundToDouble()) {
      // দেড়টায় / আড়াইটায় = 1:30 / 2:30. Anything else fractional ("দেড়
      // ঘণ্টা") stays as words: "1.5" would be misread as "5" later.
      final isClock = RegExp(bangla ? r'^(?:টায়|টায়|টার|টা বাজে|বাজে)' : r'^(?:tay|tar|baje|am|pm|oclock)').hasMatch(rest.trimLeft());
      return isClock ? '${value.floor()}:30' : m[0]!;
    }
    return _fmt(value);
  });
}

/// Adds up one run of number words: "পাঁচশ পঞ্চাশ" = 550,
/// "এক হাজার পাঁচশ" = 1500, "দেড় হাজার" = 1500.
num? _value(String run, Map<String, num> words, {required bool bangla}) {
  final keys = words.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  final token = RegExp(
    '(${keys.map(RegExp.escape).join('|')})'
    '${bangla ? r'(\s?(?:শো|শ)(?![ঀ-৿]))?' : r'(\s?sho|\s?hundred)?'}'
    '${bangla ? r'(\s?হাজার|\s?লাখ|\s?লক্ষ)?' : r'(\s?hajar|\s?hazar|\s?thousand|\s?lakh)?'}',
    caseSensitive: false,
  );
  num total = 0;
  num current = 0;
  var any = false;
  for (final t in token.allMatches(run)) {
    final n = words[t[1]!.toLowerCase()] ?? words[t[1]!];
    if (n == null) return null;
    any = true;
    var v = n;
    if (t[2] != null) v *= 100;
    current += v;
    final mult = t[3]?.trim().toLowerCase();
    if (mult != null) {
      final factor = RegExp(r'লাখ|লক্ষ|lakh').hasMatch(mult) ? 100000 : 1000;
      total += current * factor;
      current = 0;
    }
  }
  if (!any) return null;
  return total + current;
}

String _fmt(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

// ---------------------------------------------------------------------------
// English that a Bangla recognizer wrote in Bangla letters.

/// Common English words as Google's bn-BD recognizer spells them. Several
/// spellings per word. Only for understanding; never shown to the user.
const _banglaSpelledEnglish = <String, String>{
  'রিমাইন্ড': 'remind',
  'রিমাইন্ডার': 'reminder',
  'মি': 'me',
  'টু': 'to',
  'কল': 'call',
  'ফোন': 'phone',
  'টুমরো': 'tomorrow',
  'টুমোরো': 'tomorrow',
  'টুমরোও': 'tomorrow',
  'টুডে': 'today',
  'টুনাইট': 'tonight',
  'অ্যাট': 'at',
  'এট': 'at',
  'এএম': 'am',
  'পিএম': 'pm',
  'এ.এম': 'am',
  'পি.এম': 'pm',
  'অ্যাড': 'add',
  'এড': 'add',
  'টাস্ক': 'task',
  'সেট': 'set',
  'অ্যালার্ম': 'alarm',
  'এলার্ম': 'alarm',
  'প্লিজ': 'please',
  'দ্য': 'the',
  'দা': 'the',
  'মাই': 'my',
  'অ্যান': 'an',
  'অ্যান্ড': 'and',
  'এন্ড': 'and',
  'ফর': 'for',
  'ইন': 'in',
  'অফ': 'off',
  'অন': 'on',
  'হোয়াট': 'what',
  'ওয়াট': 'what',
  'হাউ': 'how',
  'মাচ': 'much',
  'মেনি': 'many',
  'মানি': 'money',
  'ডিড': 'did',
  'আই': 'i',
  'স্পেন্ড': 'spend',
  'স্পেন্ট': 'spent',
  'দিস': 'this',
  'মান্থ': 'month',
  'উইক': 'week',
  'টাইম': 'time',
  'ইজ': 'is',
  'ইট': 'it',
  'মেক': 'make',
  'চেঞ্জ': 'change',
  'ওপেন': 'open',
  'প্লে': 'play',
  'সং': 'song',
  'মিউজিক': 'music',
  'টার্ন': 'turn',
  'ফ্ল্যাশলাইট': 'flashlight',
  'টর্চ': 'torch',
  'ভলিউম': 'volume',
  'আপ': 'up',
  'ডাউন': 'down',
  'হ্যালো': 'hello',
  'হেলো': 'hello',
  'হাই': 'hi',
  'থ্যাংক': 'thank',
  'থ্যাঙ্ক': 'thank',
  'থ্যাংকস': 'thanks',
  'থ্যাঙ্কস': 'thanks',
  'ইউ': 'you',
  'বাই': 'bye',
  'এক্সপেন্স': 'expense',
  'এক্সপেন্সেস': 'expenses',
  'লাঞ্চ': 'lunch',
  'ডিনার': 'dinner',
  'ব্রেকফাস্ট': 'breakfast',
  'রেন্ট': 'rent',
  'বিল': 'bill',
  'পে': 'pay',
  'পেইড': 'paid',
  'মর্নিং': 'morning',
  'ইভনিং': 'evening',
  'নাইট': 'night',
  'আফটারনুন': 'afternoon',
  'ওয়ান': 'one',
  'থ্রি': 'three',
  'ফোর': 'four',
  'ফাইভ': 'five',
  'সিক্স': 'six',
  'সেভেন': 'seven',
  'এইট': 'eight',
  'নাইন': 'nine',
  'টেন': 'ten',
  'ইলেভেন': 'eleven',
  'টুয়েলভ': 'twelve',
  'ফিফটি': 'fifty',
  'হান্ড্রেড': 'hundred',
  'থাউজেন্ড': 'thousand',
  'মিনিট': 'minutes',
  'আওয়ার': 'hour',
  'নেক্সট': 'next',
  'মানডে': 'monday',
  'টিউসডে': 'tuesday',
  'ওয়েডনেসডে': 'wednesday',
  'থার্সডে': 'thursday',
  'ফ্রাইডে': 'friday',
  'স্যাটারডে': 'saturday',
  'সানডে': 'sunday',
  'ডু': 'do',
  'হ্যাভ': 'have',
  'নিড': 'need',
  'ওয়ান্ট': 'want',
  'শুড': 'should',
  'ফার্স্ট': 'first',
  'হুইচ': 'which',
  'বিগেস্ট': 'biggest',
  'লার্জেস্ট': 'largest',
  'টাস্কস': 'tasks',
  'রিমাইন্ডার্স': 'reminders',
  'শো': 'show',
  'লিস্ট': 'list',
  'ক্যানসেল': 'cancel',
  'ইয়েস': 'yes',
  'নো': 'no',
  'ওকে': 'ok',
  'সেন্ড': 'send',
  'মেসেজ': 'message',
  'ইমেইল': 'email',
  'মম': 'mom',
  'ড্যাড': 'dad',
  'উইথ': 'with',
  'অ্যাবাউট': 'about',
  'হোয়েন': 'when',
  'হোয়্যার': 'where',
  'ওয়াজ': 'was',
  'ক্যান': 'can',
  'উইল': 'will',
  'গ্রোসারিজ': 'groceries',
  'অ্যাসাইনমেন্ট': 'assignment',
  'সাবমিট': 'submit',
  'মিটিং': 'meeting',
  'ক্লাস': 'class',
  'অফিস': 'office',
  'হোম': 'home',
  'ওয়ার্ক': 'work',
  'ইয়োর': 'your',
  'ইওর': 'your',
  'আওয়ার্স': 'hours',
  'মিনিটস': 'minutes',
  'অ্যাম': 'am',
  'লেট': 'late',
};

/// Returns the sentence with English words spelled in English again, or
/// null when the sentence isn't mostly English (at least two such words and
/// at least 60 % of all words). Bangla words ("রহিম", "কাল") stay as they are.
String? englishFromBanglaScript(String text) {
  if (!RegExp(r'[ঀ-৿]').hasMatch(text)) return null;
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length < 2) return null;
  var english = 0;
  final out = <String>[];
  for (final w in words) {
    final bare = w.replaceAll(RegExp(r'[,.!?।]+$'), '');
    final tail = w.substring(bare.length);
    final mapped = _banglaSpelledEnglish[bare];
    if (mapped != null) {
      english++;
      out.add('$mapped$tail');
    } else if (RegExp(r'^[0-9০-৯:]+$').hasMatch(bare) || RegExp(r'^[A-Za-z]').hasMatch(bare)) {
      english++; // digits and words already in English count as English
      out.add(toAsciiDigits(w));
    } else {
      out.add(w);
    }
  }
  if (english < 2 || english / words.length < 0.6) return null;
  // "টু পিএম" is "two pm", not "to pm".
  return out.join(' ').replaceAllMapped(RegExp(r'\bto (am|pm|oclock)\b'), (m) => '2 ${m[1]}');
}
