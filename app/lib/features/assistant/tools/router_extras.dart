import '../../../core/bangla_digits.dart';
import '../online/weather.dart';
import '../profile/user_profile.dart';

/// Recognisers for the v1.3 assistant features (briefing, weather, the
/// user's name, coin/dice/random number, the Bangla date). Pure functions,
/// used by `routeCommand`; each returns null when the sentence isn't one.

String _plain(String raw) => toAsciiDigits(normalizeBangla(raw))
    .toLowerCase()
    .replaceAll(RegExp(r'[!?.,।;:"“”()]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// "good morning", "শুভ সকাল", "brief me", "aajker update dao".
bool isBriefingRequest(String raw) {
  final t = _plain(raw);
  if (t.isEmpty) return false;
  final words = t.split(' ').length;
  if (RegExp(normalizeBangla(
    r'^(?:good morning|morning|(?:shuvo|shubho|subho|suvo|shubo) (?:sokal|shokal|sakal|shakal)|suprovat|suprobhat|শুভ সকাল|সুপ্রভাত)(?: \S+)?$',
  )).hasMatch(t)) {
    return true;
  }
  return words <= 8 &&
      RegExp(normalizeBangla(
        r'briefing|brief me|morning update|daily update|update me|(?:aajker|ajker|ajkar|aaj er|today.?s) (?:update|briefing|khobor)|update dao|আজকের (?:আপডেট|খবর)|দিনের (?:আপডেট|খবর)|আপডেট দাও|how does my day look|what.?s my day like',
      )).hasMatch(t);
}

/// The user's name: "my name is Rafi" (set), "আমার নাম কী" (get),
/// "forget my name" (forget). Null when it isn't about that.
({String action, String? name})? userNameRequest(String raw) {
  final t = _plain(raw);
  if (RegExp(normalizeBangla(r'forget my name|(?:amar|আমার) (?:nam|naam|নাম) (?:bhule jao|vule jao|muche dao|ভুলে যাও|মুছে দাও)')).hasMatch(t)) {
    return (action: 'forget', name: null);
  }
  if (RegExp(normalizeBangla(
    r'^(?:amar|আমার) (?:nam|naam|নাম) (?:ki|kী|কী|কি)(?: (?:bolo|bolo to|jano|janen|বলো|বলো তো|জানো|জানেন))?$|what.?s my name|what is my name|do you know my name|tell me my name|^who am i$',
  )).hasMatch(t)) {
    return (action: 'get', name: null);
  }
  final m = RegExp(normalizeBangla(
    r'^(?:my name is|my name.?s|i am called|i.?m called|call me|amar nam|amar naam|আমার নাম) (.+?)(?: (?:hoy|holo|হয়|হলো|বলো))?$',
  )).firstMatch(t);
  if (m == null) return null;
  final said = m.group(1)!.trim();
  if (RegExp(r'\d').hasMatch(said)) return null;
  // "call me later", "amar nam ki" (handled above), "আমার নাম দিয়ে…".
  if (RegExp(normalizeBangla(
    r'^(?:later|back|tomorrow|now|soon|again|at|in|after|when|ki|kী|কী|কি|ke|diye|দিয়ে|e|a|the|an|please)(?: |$)',
  )).hasMatch(said)) {
    return null;
  }
  // Keep the name as the user wrote it (capitals, Bangla letters).
  final original = normalizeBangla(raw).trim().replaceAll(RegExp(r'[!?.,।]+$'), '');
  final start = original.toLowerCase().lastIndexOf(said);
  final name = normalizeUserName(start >= 0 ? original.substring(start, start + said.length) : said);
  return name == null ? null : (action: 'set', name: name);
}

/// Coin, dice or a random number (with an optional range).
Map<String, Object?>? funRequest(String raw) {
  final t = _plain(raw);
  if (RegExp(normalizeBangla(r'(?:flip|toss) (?:a |the )?coin|coin (?:flip|toss)|heads or tails|(?:^|\s)toss (?:koro|korো|dao)|কয়েন টস|টস করো|টস কর')).hasMatch(t)) {
    return {'kind': 'coin'};
  }
  if (RegExp(normalizeBangla(r'roll (?:a |the )?(?:dice|die)|dice (?:ghurao|ghorao|roll|chalao|felo|maro)|(?:^|\s)dice$|ছক্কা (?:ঘোরাও|ফেলো|চালো|চালাও|দাও)|লুডুর ছক্কা')).hasMatch(t)) {
    return {'kind': 'dice'};
  }
  if (RegExp(normalizeBangla(r'random (?:number|nombor|nambar|sonkha|songkha)|(?:pick|choose|give me) a number|র‍্যান্ডম (?:নাম্বার|সংখ্যা)|র্যান্ডম (?:নাম্বার|সংখ্যা)|যেকোনো একটা সংখ্যা|jekono ekta (?:number|sonkha)')).hasMatch(t)) {
    final range = RegExp(normalizeBangla(r'(-?\d+) ?(?:and|to|theke|থেকে|-|till|porjonto) ?(-?\d+)')).firstMatch(t);
    final upTo = RegExp(r'(?:up to|upto|under|below|max) (\d+)|(\d+) (?:porjonto|পর্যন্ত|er moddhe|এর মধ্যে)').firstMatch(t);
    if (range != null) return {'kind': 'number', 'min': int.parse(range.group(1)!), 'max': int.parse(range.group(2)!)};
    if (upTo != null) return {'kind': 'number', 'min': 1, 'max': int.parse(upTo.group(1) ?? upTo.group(2)!)};
    return {'kind': 'number'};
  }
  return null;
}

/// "আজ বাংলা কত তারিখ", "bangla mash er koto tarikh", "what's the Bangla date".
bool isBanglaDateQuestion(String raw) {
  final t = _plain(raw);
  return RegExp(normalizeBangla(
    r'bangla (?:tarikh|date|mash|mas|month|calendar|son|shon|year)|bengali (?:date|month|calendar)|বাংলা .{0,6}(?:তারিখ|মাস|সন|সাল|ক্যালেন্ডার)|বঙ্গাব্দ|bongabdo|bangabda|কোন মাস চলছে বাংলায়',
  )).hasMatch(t);
}

/// Weather questions: {'city': id?, 'day': 'today'|'tomorrow'}.
Map<String, Object?>? weatherRequest(String raw) {
  final t = _plain(raw);
  // A record that mentions rain or an umbrella ("chhata 300 taka") isn't one.
  if (RegExp(normalizeBangla(r'taka|টাকা|(?:^|\s)tk(?:\s|$)|৳|remind|mone kor|মনে কর')).hasMatch(t)) return null;
  final strong = RegExp(normalizeBangla(
    r'weather|abohawa|abhawa|abhaowa|আবহাওয়া|temperature|temp koto|tapmatra|তাপমাত্রা|forecast|degree|ডিগ্রি|humidity|আর্দ্রতা',
  )).hasMatch(t);
  final asks = RegExp(normalizeBangla(
    r'(?:^|\s)(?:hobe|will|is it|ki|kি|naki|chance|sombhabona|porbe|hocche|hoche|ache|kemon|koto|khub|how|what)(?:\s|$)|হবে|কি|কী|নাকি|সম্ভাবনা|পড়বে|হচ্ছে|আছে|কেমন|কত|খুব',
  )).hasMatch(t);
  final rain = RegExp(normalizeBangla(r'brishti|bristi|brishty|বৃষ্টি|(?:^|\s)rain|raining|ছাতা|umbrella')).hasMatch(t);
  final heat = RegExp(normalizeBangla(r'(?:how|is it) (?:hot|cold|warm)|(?:^|\s)(?:gorom|garam|thanda|tanda)(?:\s|$)|গরম|ঠান্ডা|ঠাণ্ডা|শীত')).hasMatch(t);
  if (!strong && !((rain || heat) && asks)) return null;
  final tomorrow = RegExp(normalizeBangla(r'(?:^|\s)(?:kal|kalke|kaal|tomorrow|agamikal)(?:\s|$)|আগামীকাল|(?<![ঀ-৿])কাল(?:কে)?(?![ঀ-৿])')).hasMatch(t);
  return {'city': findCity(raw), 'day': tomorrow ? 'tomorrow' : 'today'};
}

/// Plan v2 notes by voice: "take a note: buy milk", "নোট করো, গ্যাসের বিল
/// বৃহস্পতিবার", "note koro dudh kinte hobe" → add (with the words after the
/// trigger, as said; null when nothing followed, so Bolo asks), and "show my
/// notes" / "আমার নোটগুলো দেখাও" → show. Null for anything else
/// ("notebook 120 taka" is an expense; "remind me to bring my notes" never
/// reaches this, routeCommand leaves reminders to the record parser).
({String action, String? text})? noteRequest(String raw) {
  final clean = normalizeBangla(raw).trim().replaceAll(RegExp(r'\s+'), ' ');
  final plain = _plain(raw);
  if (RegExp(
    r'^(please )?(show|open|see|read)( me)?( all)? my notes?$|^(amar )?notes? ?(gula|gulo|guli)? ?(dekhao|dekhaw|kholo|dekhte chai)$|^(আমার )?নোট(গুলো|গুলি|গুলা)? ?(দেখাও|খোলো|দেখতে চাই)$',
  ).hasMatch(plain)) {
    return (action: 'show', text: null);
  }
  const sep = r'(\s+(that|je|যে))?\s*[:,\-।]?\s*';
  final leading = [
    r'^(please\s+)?(take|make)\s+(a\s+)?note(\s+of)?' + sep,
    r'^(please\s+)?note(\s+(this|it))?(\s+down)?(\s*[:,\-]\s*|\s+that\s+)',
    r'^(please\s+)?(write|jot|put)\s+((this|that|it)\s+)?down' + sep,
    r'^(please\s+)?add\s+(this\s+)?(to|in)\s+my\s+notes?' + sep,
    r'^(একটা\s+)?নোট\s*(করো|করে রাখো|করে রাখ|নাও|লেখো|লিখো|লিখে রাখো|লিখে রাখ)' + sep,
    r'^(আমার\s+)?নোটে\s+(লিখে রাখো|লিখে রাখ|যোগ করো|রাখো)' + sep,
    r'^(ekta\s+)?note\s+(koro|kore rakho|kore rakh|nao|lekho|likho|likhe rakho|likhe rakh)' + sep,
    r'^(amar\s+)?note\s*e\s+(add koro|jog koro|likhe rakho|likhe rakh|rakho)' + sep,
  ];
  const trailing = r'\s*[,।.]?\s*(নোট করে রাখো|নোট করো|নোটে লিখে রাখো|note kore rakho|note koro|add (it|this) to my notes)\s*[.!।]?$';
  for (final p in leading) {
    final m = RegExp(p, caseSensitive: false).firstMatch(clean);
    if (m != null) return (action: 'add', text: _noteText(clean.substring(m.end)));
  }
  final m = RegExp(trailing, caseSensitive: false).firstMatch(clean);
  if (m != null && m.start > 0) return (action: 'add', text: _noteText(clean.substring(0, m.start)));
  return null;
}

/// The note as said, without edge punctuation; null when nothing is left.
String? _noteText(String s) {
  final t = s.replaceAll(RegExp(r'^[\s:,\-।]+|[\s,\-।]+$'), '');
  if (t.isEmpty) return null;
  return t.length > 1000 ? t.substring(0, 1000) : t;
}

/// Budgets and savings goals: "set a food budget of 6000 taka", "আমার বাজেট
/// দেখাও", "I want to save for a laptop", "amar savings goal gula dekhao".
/// Returns the tool and its args, or null. Anything with a spending word
/// ("budget hotel e 2500 taka khoroch", "spent 1500 from my savings") stays
/// an expense; reminders never reach this (routeCommand returns earlier).
({String tool, Map<String, Object?> args})? budgetOrSavingsRequest(String raw) {
  final t = _plain(raw);
  bool has(String p) => RegExp(p).hasMatch(t);
  if (has(
    r'(^|[^a-z])(khoroch|kharach|spent|spend|bought|buy|kinlam|kinsi|kinechi|dilam|paid|hotel|meeting)([^a-z]|$)|খরচ|কিনলাম|কিনেছি|দিলাম|দিয়ে|হোটেল|মিটিং|(^|[^a-z])diye([^a-z]|$)',
  )) {
    return null;
  }
  if (has(r'budget|বাজেট|bajet')) {
    final args = <String, Object?>{};
    final category = _budgetCategory(t);
    if (category != null) args['category'] = category;
    final m = RegExp(r'(\d[\d,]*)').firstMatch(t);
    final amount = m == null ? null : int.tryParse(m.group(1)!.replaceAll(',', ''));
    if (amount != null && amount > 0) args['amount'] = amount;
    return (tool: 'show_budgets', args: args);
  }
  final saving = has(r'(^|[^a-z])(saving|savings|save korbo|save for|jomate|jomabo|jomano)([^a-z]|$)|save for|সঞ্চয়|জমাতে|জমাব|টাকা জমানো');
  final wantOrShow = has(
    r'goal|লক্ষ্য|(^|[^a-z])(show|open|see|want|start|dekhao|dekhaw|kholo|chai|banabo|korbo)([^a-z]|$)|দেখাও|খোলো|চাই|বানাব|শুরু| for (a|an|my) ',
  );
  if (saving && wantOrShow && !has(r'(^|[^a-z])(koto|how much|total)([^a-z]|$)|কত')) {
    return (tool: 'show_savings', args: const {});
  }
  return null;
}

/// The expense category a spending question names ("on food", "khabare"),
/// as an ExpenseCategory wire name; null for none or "all".
String? spendingCategoryIn(String t) {
  final c = _budgetCategory(t);
  return c == 'all' ? null : c;
}

/// The expense category a budget sentence names (ExpenseCategory wire).
String? _budgetCategory(String t) {
  bool has(String p) => RegExp(p).hasMatch(t);
  if (has(r'(^|[^a-z])(food|khabar|khabarer|bazar|grocer\w*|meal)([^a-z]|$)|খাবার|বাজার')) return 'food';
  if (has(r'(^|[^a-z])(transport|travel|rickshaw|bus|cng|uber|pathao|jatayat|gari)([^a-z]|$)|যাতায়াত|যাতায়াত|রিকশা|বাস ভাড়া|গাড়ি')) return 'transport';
  if (has(r'(^|[^a-z])(bills?|utility|utilities|electricity|biddut|gas)([^a-z]|$)|বিল|বিদ্যুৎ')) return 'bills';
  if (has(r'(^|[^a-z])(shopping|kenakata)([^a-z]|$)|কেনাকাটা|শপিং')) return 'shopping';
  if (has(r'(^|[^a-z])(health|medicine|medical|doctor|oshudh|osudh)([^a-z]|$)|স্বাস্থ্য|ওষুধ|ঔষধ|ডাক্তার')) return 'health';
  if (has(r'(^|[^a-z])(education|study|school|college|porashona)([^a-z]|$)|শিক্ষা|পড়াশোনা')) return 'education';
  if (has(r'(^|[^a-z])(recharge|mobile|internet|data)([^a-z]|$)|রিচার্জ|মোবাইল')) return 'mobile_recharge';
  if (has(r'(^|[^a-z])(family|poribar)([^a-z]|$)|পরিবার')) return 'family';
  if (has(r'(^|[^a-z])(total|overall|all|sob|shob)([^a-z]|$)|সব খরচ|মোট')) return 'all';
  return null;
}
