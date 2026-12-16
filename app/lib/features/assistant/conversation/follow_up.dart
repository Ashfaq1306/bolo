import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/money.dart';
import '../../command/debt_direction.dart';
import '../../command/on_device_parser.dart';
import '../../command/parsed_command.dart';
import '../../command/transcript_normalizer.dart';

/// Follow-ups to a record proposal, decided on the phone (no AI):
///
/// - **Corrections**: "Remind me to call Rahim tomorrow at 10" → card →
///   "actually, make it 11" → a new card at 11:00 (same day, same AM/PM).
/// - **One missing detail**: "add a task to finish my assignment" → "When
///   does it need to be done by?" → "Friday" → the card, due Friday.
///
/// Both only *change the proposal*. Nothing is saved until the user taps
/// Save on the card (CommandSaver(userConfirmed: true)), exactly as before.

enum RecordSlot {
  due,
  time,

  /// Who owes whom, for a debt whose direction was unclear (never guessed).
  direction,
}

class RecordQuestion {
  const RecordQuestion({required this.draft, required this.slot, required this.lang, required this.askedAt, this.attempts = 0});
  final ParsedCommand draft;
  final RecordSlot slot;

  /// When Bolo (last) asked. After [questionExpiry] the question is dropped
  /// and the next request is treated as new (docs/14 F9).
  final DateTime askedAt;

  /// The language to ask in ('bn' or 'en'): the one the user spoke.
  final String lang;
  final int attempts;
}

/// The detail worth asking for before showing the card, or null.
/// Asked only for voice requests (typed ones open the card directly).
RecordSlot? missingDetail(ParsedCommand p, String heard) {
  final t = toAsciiDigits(normalizeBangla(heard)).toLowerCase();
  if (p.intent == CommandIntent.addLedger) return RecordSlot.direction;
  if (p.intent == CommandIntent.createTask && p.date == null) return RecordSlot.due;
  if (p.intent == CommandIntent.createReminder) {
    final saidTime = mentionsClockTime(heard) || relativeMinutes(t) != null || _dayPartHour(t) != null;
    if (!saidTime) return RecordSlot.time;
  }
  return null;
}

/// "no", "skip", "no deadline", "থাক", "লাগবে না": go on without it.
bool isSkipAnswer(String text) => RegExp(
  r'^\s*(no|nope|nah|na|naa|skip|none|no deadline|no need|not needed|any ?time|thak|thaak|lagbe na|dorkar nai|dorkar nei|na thak|না|নাহ|থাক|লাগবে না|দরকার নেই|দরকার নাই|যেকোনো সময়)[\s.!।]*$',
  caseSensitive: false,
).hasMatch(normalizeBangla(text));

/// "actually…", "no, make it…", "change it to…", "না, ১১টায়", "বরং কাল".
bool isCorrection(String text) {
  final t = normalizeBangla(text).trim().toLowerCase();
  return RegExp(
    r'^(actually|no|nope|nah|na|naa|wait|sorry|instead|rather|oops|make it|make that|change (it|that|the time|the date)|move it|na na|না|নাহ|না না|উঁহু|উহু|আসলে|বরং|ওহ না|ও না)(?=[\s,.!।]|$)'
    r'|make it|change it to|change the time|instead|bodle|bodlay|bodlao|বদলে|বদলাও|পরিবর্তন',
  ).hasMatch(t);
}

/// Applies a correction to [last]: a new time/date (reminders, tasks) or a
/// new amount (money). Null when [text] isn't a correction of it.
///
/// [explicit]: the user tapped "correct by voice" on the card, so whatever
/// they say next is meant as a change (no cue word needed).
ParsedCommand? amendProposal(ParsedCommand last, String text, DateTime now, {bool explicit = false}) {
  final cue = explicit || isCorrection(text);
  // Without "actually/no/make it…", only a bare time or day counts
  // ("11 tay", "kal"): "lunch 250" after an expense is a new expense.
  if (!cue && !_onlyWhen(text)) return null;
  if (last.intent.isFinancial) {
    if (!cue) return null;
    final amount = _amount(text);
    if (amount == null) return null;
    return _with(last, text, amountPoisha: amount);
  }
  if (last.intent != CommandIntent.createReminder && last.intent != CommandIntent.createTask) return null;
  final d = extractWhen(text, now, previousTime: last.time, explicit: explicit);
  if (d.date == null && d.time == null) return null;
  return _with(last, text, date: d.date ?? last.date ?? (d.time != null ? DhakaTime.isoDate(now) : null), time: d.time ?? last.time);
}

/// A correction of the open card's **title or person** (docs/20 Phase 3):
///
///   "call Ashfaq" → "no, call Karim instead" / "no, Karim" → "call Karim"
///   "আশফাককে ফোন" → "না, রহিমকে" → "রহিমকে ফোন"
///   "Karim owes me 500" → "no, Rahim" → Rahim owes me 500
///   anything → "make it 'buy milk'" / "call it buy milk" / "নাম দাও দুধ কেনা"
///
/// Only changes the proposal (a new card that still needs Save/Confirm);
/// never the debt's direction or the amount. Null when [text] isn't such a
/// correction. Like [amendProposal], it only applies to a proposal that is
/// still open ([ConversationContext.correctable]), so after a save nothing
/// changes and no second record can be made.
ParsedCommand? amendTitleOrPerson(ParsedCommand last, String text, {bool explicit = false}) {
  if (last.intent == CommandIntent.unknown) return null;
  final said = normalizeBangla(text).trim().replaceAll(RegExp(r'[.!।]+$'), '').trim();
  if (said.isEmpty) return null;
  const open = '["“\'‘]?';
  const close = '["”\'’]?';
  final titled = RegExp(
        '^(?:(?:no|nope|actually|sorry|wait)[,!]?\\s+)?(?:make it|call it|name it|title it|change (?:it|the title|the name) to|rename it(?: to)?|the title is|title)\\s*:?\\s+$open(.+?)$close\$',
        caseSensitive: false,
      ).firstMatch(said) ??
      RegExp('^(?:না,?\\s+)?(?:নাম|শিরোনাম|টাইটেল)(?:টা)?\\s+(?:দাও|দিন|হবে|করো)\\s*:?\\s*$open(.+?)$close\$').firstMatch(said) ??
      RegExp('^$open(.+?)$close\\s+(?:নাম দাও|নাম দিন|নাম হবে)\$').firstMatch(said) ??
      RegExp('^(?:na,?\\s+)?(?:naam|nam|title)(?: ta)?\\s+(?:dao|den|hobe|koro)\\s*:?\\s*$open(.+?)$close\$', caseSensitive: false).firstMatch(said);
  if (titled != null) {
    final title = titled.group(1)!.trim();
    // "make it 11" / "make it 500" are handled by amendProposal first; a
    // bare number or time is never a title.
    if (title.isEmpty || title.length > 120 || RegExp(r'^[\d০-৯.,:]+\s*(am|pm|tk|taka|টাকা|টায়|টা)?$', caseSensitive: false).hasMatch(title)) return null;
    return _with(last, text, title: title);
  }

  // A person: "no, Karim", "no, call Karim instead", "না, রহিমকে".
  final cue = RegExp(r'^(?:no|nope|not|actually|na|naa|না|নাহ|উঁহু|আসলে)[,!]?\s+(.+)$', caseSensitive: false).firstMatch(said);
  if (cue == null && !explicit) return null;
  var rest = (cue?.group(1) ?? said).trim();
  rest = rest.replaceAll(RegExp(r'\s+(instead|bodole|er bodole|বদলে|এর বদলে)$', caseSensitive: false), '').trim();
  if (rest.isEmpty || RegExp(r'[\d০-৯]').hasMatch(rest)) return null;
  final words = rest.split(RegExp(r'\s+'));
  final oldWords = last.title.trim().split(RegExp(r'\s+'));

  // "call Karim" after "call Ashfaq": the same verb, a new object.
  if (words.length >= 2 && words.length <= 6 && oldWords.length >= 2 && words.first.toLowerCase() == oldWords.first.toLowerCase()) {
    return _with(last, text, title: rest);
  }
  if (words.length > 3 || !_looksLikeName(rest)) return null;

  final person = last.person;
  if (person.trim().isNotEmpty) {
    final bare = _stripCase(rest);
    final title = last.title.contains(person) ? last.title.replaceAll(person, bare) : last.title;
    return _with(last, text, person: bare, title: title);
  }
  // A reminder or task without a person: swap the name in its title.
  final i = _nameIndex(oldWords, rest);
  if (i == null) return null;
  final replaced = [...oldWords]..[i] = rest;
  return _with(last, text, title: replaced.join(' '));
}

/// Capitalised Latin words, or Bangla words; never time, date or yes/no words.
bool _looksLikeName(String s) {
  final t = s.toLowerCase();
  if (RegExp(r'^(today|tomorrow|tonight|morning|evening|night|yes|ok|okay|cancel|stop|aj|kal|sokal|bikal|rat|ha|thik ache|আজ|কাল|সকাল|বিকাল|রাত|হ্যাঁ|ঠিক আছে|বাতিল|থাক)$').hasMatch(t)) return false;
  return s.split(RegExp(r'\s+')).every((w) => RegExp(r'^[A-Z][a-zA-Z.\-]*$').hasMatch(w) || RegExp(r'^[ঀ-৿]+$').hasMatch(w));
}

String _stripCase(String name) => name.replaceAll(RegExp(r'(-?কে|ের|এর|[\s-]ke|\s+er)$'), '').trim();

/// Which word of the old title is the name: a Bangla word with the same
/// case ending ("আশফাককে" for "রহিমকে"), or a capitalised Latin word other
/// than the first.
int? _nameIndex(List<String> words, String name) {
  final bnCase = RegExp(r'(কে|ের|এর)$').firstMatch(name)?.group(1);
  for (var i = words.length - 1; i >= 0; i--) {
    final w = words[i];
    if (bnCase != null && w.endsWith(bnCase) && RegExp(r'^[ঀ-৿]+$').hasMatch(w)) return i;
    if (bnCase == null && i > 0 && RegExp(r'^[A-Z][a-zA-Z.\-]*$').hasMatch(w) && RegExp(r'^[A-Z]').hasMatch(name)) return i;
  }
  return null;
}

/// The user's answer to "when?" for [q]. Null when it held no date/time.
ParsedCommand? fillRecordSlot(RecordQuestion q, String answer, DateTime now) {
  if (q.slot == RecordSlot.direction) {
    final kind = answerDirection(toAsciiDigits(normalizeBangla(answer)).toLowerCase());
    return switch (kind) {
      DebtKind.receivable => _with(q.draft, answer, intent: CommandIntent.addReceivable),
      DebtKind.payable => _with(q.draft, answer, intent: CommandIntent.addPayable),
      _ => null, // still unclear: ask once more, then the card (nothing chosen)
    };
  }
  final d = extractWhen(answer, now, previousTime: q.draft.time, dayPartDefaults: q.slot == RecordSlot.time);
  switch (q.slot) {
    case RecordSlot.due:
      if (d.date == null) return null;
      return _with(q.draft, answer, date: d.date, time: d.time);
    case RecordSlot.time:
      if (d.time == null) return null;
      return _with(q.draft, answer, date: d.date ?? q.draft.date ?? DhakaTime.isoDate(now), time: d.time);
    case RecordSlot.direction:
      return null; // handled above
  }
}

ParsedCommand _with(ParsedCommand p, String said, {String? date, String? time, int? amountPoisha, CommandIntent? intent, String? title, String? person}) => ParsedCommand(
  intent: intent ?? p.intent,
  confidence: p.confidence,
  title: title ?? p.title,
  amountPoisha: amountPoisha ?? p.amountPoisha,
  person: person ?? p.person,
  category: p.category,
  date: date ?? p.date,
  time: time ?? p.time,
  // The user said it explicitly: no more AM/PM guessing.
  ambiguity: Ambiguity.none,
  reminderOffsetMinutes: p.reminderOffsetMinutes,
  repeat: p.repeat,
  clarification: p.clarification,
  transcript: '${p.transcript} → ${said.trim()}',
  source: p.source,
  onDevice: p.onDevice,
);

/// A date and/or time said in [text] ("kal", "Friday", "শুক্রবার",
/// "11 tay", "make it 11", "at 9 pm", "সকাল ১০টায়").
///
/// A bare hour keeps the AM/PM of [previousTime] (10:00 → "11" = 11:00,
/// 22:00 → "11" = 23:00). With [dayPartDefaults], "sokal"/"evening" alone
/// mean 9:00 / 18:00 etc.
({String? date, String? time}) extractWhen(String text, DateTime now, {String? previousTime, bool dayPartDefaults = false, bool explicit = false}) {
  final prepared = numberWordsToDigits(dottedMeridiem(normalizeBangla(text)));
  final t = toAsciiDigits(prepared).toLowerCase();
  final parsed = parseOnDevice(prepared, now);
  String? date = parsed['date'] as String?;
  String? time = parsed['time'] as String?;
  final prevHour = DhakaTime.parseHm(previousTime)?.hour;

  final weekday = weekdayDate(t, now);
  if (weekday != null) date = weekday;

  if (time != null && parsed['ambiguity'] == 'am_pm' && prevHour != null) {
    time = _sameHalf(time, prevHour);
  }
  if (time == null) {
    // "make it 11", "11 ta", "at 11:30": a bare clock number.
    final m = RegExp(r'(?<![\d.:])(\d{1,2})(?::(\d{2}))?(?![\d]|\s*(taka|tk|টাকা|%|minute|min|মিনিট|ghonta|hour|ঘণ্টা))').firstMatch(t);
    if (m != null && (explicit || isCorrection(text) || _onlyWhen(text))) {
      final h = int.parse(m.group(1)!), min = int.tryParse(m.group(2) ?? '') ?? 0;
      if (h <= 23 && min < 60) {
        final hm = '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
        final dp = _dayPartHour(t);
        if (dp != null && h < 12 && dp >= 12) {
          time = '${(h + 12).toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
        } else {
          time = prevHour != null && h <= 12 ? _sameHalf(hm, prevHour) : hm;
        }
      }
    }
  }
  if (time == null && dayPartDefaults) {
    final h = _dayPartHour(t);
    if (h != null) time = '${h.toString().padLeft(2, '0')}:00';
  }
  return (date: date, time: time);
}

String _sameHalf(String hm, int prevHour) {
  final p = DhakaTime.parseHm(hm)!;
  var h = p.hour;
  if (prevHour >= 12 && h < 12) h += 12;
  if (prevHour < 12 && h > 12) h -= 12;
  return '${h.toString().padLeft(2, '0')}:${p.minute.toString().padLeft(2, '0')}';
}

/// "friday", "shukrobar", "শুক্রবার", "next monday" → the next such day
/// (today if it is that day).
String? weekdayDate(String t, DateTime now) {
  const days = <int, String>{
    DateTime.monday: r'monday|sombar|shombar|সোমবার',
    DateTime.tuesday: r'tuesday|mongolbar|mongalbar|মঙ্গলবার',
    DateTime.wednesday: r'wednesday|budhbar|budhbar|বুধবার',
    DateTime.thursday: r'thursday|brihospotibar|brihoshpotibar|bishudbar|বৃহস্পতিবার',
    DateTime.friday: r'friday|shukrobar|sukrobar|jummabar|শুক্রবার',
    DateTime.saturday: r'saturday|shonibar|sonibar|শনিবার',
    DateTime.sunday: r'sunday|robibar|rabibar|রবিবার|রোববার',
  };
  final today = DhakaTime.toDhaka(now);
  for (final e in days.entries) {
    if (!RegExp('(^|[^a-z])(${e.value})([^a-z]|\$)').hasMatch(t)) continue;
    var ahead = (e.key - today.weekday) % 7;
    if (ahead == 0 && RegExp(r'next|porer|পরের|agami|আগামী').hasMatch(t)) ahead = 7;
    return DhakaTime.isoDate(DhakaTime.at(today.year, today.month, today.day + ahead, 12));
  }
  return null;
}

/// "sokal" → 9, "dupur" → 13, "bikal" → 16, "shondha" → 18, "rat" → 21.
int? _dayPartHour(String t) {
  if (RegExp(r'sokal|shokal|সকাল|morning|bhor|ভোর').hasMatch(t)) return 9;
  if (RegExp(r'dupur|দুপুর|noon').hasMatch(t)) return 13;
  if (RegExp(r'bikal|bikel|বিকাল|বিকেল|afternoon').hasMatch(t)) return 16;
  if (RegExp(r'shondha|sondha|সন্ধ্যা|evening').hasMatch(t)) return 18;
  if (RegExp(r'(^|[^a-z])rat|রাত|night|tonight').hasMatch(t)) return 21;
  return null;
}

/// True when [text] says only *when* (a time, a day), nothing else.
bool _onlyWhen(String text) {
  var t = toAsciiDigits(numberWordsToDigits(dottedMeridiem(normalizeBangla(text)))).toLowerCase();
  for (final p in [
    r'\d{1,2}([:.]\d{2})?',
    r'(^|[^a-z])(am|pm|oclock|at|on|by|e|te|ta|tay|tar|baje|er|somoy|time|the|next|this|porer|agami|ei)(?=[^a-z]|$)',
    r'(^|[^a-z])(aaj|aj|ajke|aajke|today|tonight|kal|kalke|tomorrow|porshu|sokal|shokal|bikal|bikel|dupur|rat|rate|shondha|sondha|bhor|morning|evening|afternoon|night|noon)(?=[^a-z]|$)',
    r'(^|[^a-z])(monday|tuesday|wednesday|thursday|friday|saturday|sunday|sombar|shombar|mongolbar|mongalbar|budhbar|brihospotibar|bishudbar|shukrobar|sukrobar|shonibar|sonibar|robibar|rabibar)(?=[^a-z]|$)',
    r'টায়|টার|টা|বাজে|সময়|আজকে|আজ|আগামীকাল|কালকে|কাল|পরশু|সকালে|সকাল|দুপুরে|দুপুর|বিকালে|বিকাল|বিকেলে|বিকেল|সন্ধ্যায়|সন্ধ্যা|রাতে|রাত|ভোরে|ভোর|পরের|আগামী|এই|-এ|সোমবার|মঙ্গলবার|বুধবার|বৃহস্পতিবার|শুক্রবার|শনিবার|রবিবার|রোববার',
    r'[\s,.!?।:-]+',
  ]) {
    t = t.replaceAll(RegExp(p), ' ');
  }
  final rest = t.trim();
  return rest.isEmpty && RegExp(r'[0-9০-৯]|[a-zঀ-৿]').hasMatch(normalizeBangla(text));
}

int? _amount(String text) {
  final t = toAsciiDigits(numberWordsToDigits(normalizeBangla(text))).toLowerCase();
  final m = RegExp(r'(?<![\d.:])(\d+(?:\.\d+)?)\s*(k(?![a-z])|hajar|hazar|হাজার|thousand)?').firstMatch(t);
  if (m == null) return null;
  var v = double.parse(m.group(1)!);
  if (m.group(2) != null) v *= 1000;
  final p = Money.poishaFromTaka(v);
  return Money.isValid(p) ? p : null;
}

/// The user tapped "correct by voice" on a card: the next thing they say
/// changes this draft (the card as they last saw it, with their edits).
/// Open for one sentence only, and at most [questionExpiry] (capture_controller).
class PendingCorrection {
  const PendingCorrection({required this.draft, required this.lang, required this.askedAt});
  final ParsedCommand draft;
  final String lang;
  final DateTime askedAt;
}

/// Cards whose time, date or amount a spoken correction can change.
bool supportsVoiceCorrection(CommandIntent i) => i == CommandIntent.createReminder || i == CommandIntent.createTask || i.isFinancial;

/// What Bolo asks, in the user's language.
class FollowUpPhrases {
  const FollowUpPhrases(this.lang);
  final String lang;
  bool get en => lang == 'en';

  /// [person]: who the record is about, for the "who owes whom?" question.
  String ask(RecordSlot slot, {String person = ''}) => switch (slot) {
    RecordSlot.direction when person.trim().isNotEmpty =>
      en ? 'Does ${person.trim()} owe you, or do you owe ${person.trim()}?' : '${person.trim()} আপনাকে দেবে, নাকি আপনি ${person.trim()}-কে দেবেন?',
    RecordSlot.direction => en ? "Who owes whom? Say 'they owe me' or 'I owe them'." : "কে কাকে দেবে? বলুন 'ও আমাকে দেবে' বা 'আমি দেব'।",
    RecordSlot.due => en ? "When does it need to be done by? Say a day, or 'no deadline'." : "কবের মধ্যে করতে হবে? দিনটা বলুন, অথবা বলুন 'লাগবে না'।",
    RecordSlot.time => en ? 'What time should I remind you?' : 'কয়টায় মনে করিয়ে দেব?',
  };
  String get askAgain => en ? "Sorry, I didn't catch the time. " : 'দুঃখিত, সময়টা বুঝিনি। ';
  String get askCorrection => en
      ? "What should I change? For example: 'make it 11', 'Friday' or '300 taka'."
      : "কী বদলাব? যেমন: '১১টায়', 'শুক্রবার' বা '৩০০ টাকা'।";
}
