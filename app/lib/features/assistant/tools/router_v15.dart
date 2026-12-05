import '../../../core/bangla_digits.dart';

/// Recognisers for the v1.5 commands: routines ("ghumate jacchi"), find my
/// phone, typing into the app in front, backup/restore, and splitting one
/// sentence into several phone actions. Pure functions used by
/// `routeCommand`; each returns null when the sentence isn't one.

String _plain(String raw) => toAsciiDigits(normalizeBangla(raw))
    .toLowerCase()
    .replaceAll(RegExp(r'[!?.,।;"“”()]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool _has(String t, String pattern) => RegExp(normalizeBangla(pattern)).hasMatch(t);

/// Routine names (`RoutineIds` in routines.dart).
const routineNames = {'night', 'morning', 'meeting', 'focus', 'normal'};

/// "ঘুমাতে যাচ্ছি" → night, "ghum theke uthlam" → morning, "মিটিংয়ে আছি" /
/// "class e dhukchi" / "namaz e jacchi" → meeting, "porte boshchi" / "focus
/// mode" → focus, "meeting sesh" / "back to normal" → normal.
///
/// Never with a number, an amount or a reminder: "রাত ১১টায় ঘুমাতে যাওয়ার
/// কথা মনে করিয়ে দিও" is a reminder, "meeting er jonno 2000 taka dilam" an
/// expense, "ghumate jacchi, 6 tay uthiye dio" an alarm.
String? routineRequest(String raw) {
  final t = _plain(raw);
  if (t.isEmpty || RegExp(r'\d').hasMatch(t)) return null;
  if (_has(t, r'remind|mone kor|মনে কর|মনে করি|taka|টাকা|খরচ|khoroch|kinlam|কিনলাম|dilam|দিলাম')) return null;
  bool has(String p) => _has(t, p);

  // Back to normal first: "meeting sesh" also names the meeting.
  if (has(r'(meeting|class|namaz|namaj|focus|study|porashona|মিটিং|ক্লাস|নামাজ|ফোকাস|পড়াশোনা)(er|এর)? ?(sesh|shesh|shes|ses|শেষ|over|done|is over|ended|off|bondho|বন্ধ)|(focus|meeting|class|ফোকাস|মিটিং|ক্লাস) (mode|মোড) (off|bondho|bondo|বন্ধ|অফ)|(?:^|\s)normal mode|নরমাল মোড|back to normal|phone (ke |ta )?(ager moto|aager moto|normal) (koro|kore dao)|ফোন(টা|কে)? আগের মতো (করো|করে দাও)|out of (the |my )?(meeting|class)|^(i.?m |i am )?(done|finished) (with )?(the |my )?(meeting|class|studying)')) {
    return 'normal';
  }
  if (has(r'(?:^|\s)(ghumate|ghumaite|ghumote|ghumaye) (jacchi|jachchi|jassi|jaitesi|jaitechi|gelam|jabo ekhon)|^(ami )?(ekhon )?(ghumabo|ghumai|ghumacchi|ghumassi)( ekhon)?$|ঘুমাতে (যাচ্ছি|গেলাম|যাই)|ঘুমোতে (যাচ্ছি|যাই)|(আমি )?(এখন )?ঘুমাব(ো)?$|^(আমি )?(এখন )?ঘুমাই$|ঘুমের রুটিন|ghumer routine|(going|go|off|heading) to (sleep|bed)|bed ?time|night routine|sleep mode|i.?m (going )?(to )?sleep(ing)?( now)?$|রাতের রুটিন|rater routine')) {
    return 'night';
  }
  if (has(r'morning routine|sokaler routine|সকালের রুটিন|ghum theke (uthlam|uthechi|uthsi|uthlam ekhon)|ঘুম থেকে (উঠলাম|উঠেছি)|i.?m (awake|up)( now)?$|i (just )?woke up|just woke up|start (my|the) day')) {
    return 'morning';
  }
  if (has(r'focus mode|ফোকাস মোড|study mode|পড়ার মোড|(porte|porhte|pornte) (boshchi|bosechi|boslam|bosbo|bossi|bostechi)|পড়তে (বসছি|বসলাম|বসব|বসেছি)|i.?m (going to )?study(ing)?|let me (focus|study)|pomodoro|পোমোডোরো')) {
    return 'focus';
  }
  if (has(r'(meeting|class|namaz|namaj|mosjid|masjid)(?: ?(?:e|ey|a|te))? (achi|asi|aci|dhukchi|dhuklam|dhukbo ekhon|jacchi|jachchi|jassi|shuru)|(মিটিং|ক্লাস|নামাজ|মসজিদ)(য়ে|ে|এ|তে)? (আছি|ঢুকছি|ঢুকলাম|যাচ্ছি|শুরু)|(in|into|going into|heading into|joining) (a |the |my )?(meeting|class|lecture)|meeting mode|class mode|মিটিং মোড|ক্লাস মোড|prayer time|namaz er somoy|নামাজের সময়')) {
    return 'meeting';
  }
  return null;
}

/// "আমার ফোন কোথায়", "phone ta bajao khuje pacchi na", "where is my phone",
/// "ring my phone". Not "phone e gaan bajao" (music) or "Rahim's phone".
bool isFindPhoneRequest(String raw) {
  final t = _plain(raw);
  bool has(String p) => _has(t, p);
  if (has(r'gaan|(?:^|\s)gan(?:\s|$)|song|music|গান|মিউজিক|number|nombor|নম্বর|নাম্বার|\d')) return false;
  const phone = r'(phone|fon|mobile|ফোন|মোবাইল)(?: ?(?:ta|টা|টি))?';
  return has('$phone (kothay|kothai|koi|কোথায়|কই)( (gelo|গেল|ache|আছে|rakhlam|রাখলাম))?\$'
      r'|where(.s| is| did i (put|leave)) my (phone|mobile)|find my (phone|mobile)|(ring|call) my (phone|mobile)|make (my |the )?phone ring|(can.?t|cannot|can not) find my (phone|mobile)'
      '|$phone (khuje|khuja|খুঁজে) (pacchi na|passi na|paitesi na|pai na|পাচ্ছি না|পাই না)|$phone (bajao|bajaw|বাজাও|বাজিয়ে দাও)');
}

/// The text to type into the app in front: "type koro happy birthday",
/// "এখানে লেখো আমি আসছি", "Type: see you at five", "write on my way in this
/// box". Only at the start of the sentence (or "… in this box"), so "rahim
/// ke likho je…" stays a message and "note e likho…" a note.
String? typeTextRequest(String clean) {
  final s = normalizeBangla(clean).trim();
  final patterns = [
    RegExp(r'^(?:please\s+)?type(?:\s+(?:koro|kor|kore dao|this|it|here))?\s*[:\-]?\s+(.+)$', caseSensitive: false),
    RegExp(r'^(?:please\s+)?(?:write|type)\s+(.+?)\s+(?:in|into|on)\s+(?:this|the)\s+(?:box|field|text ?box|search ?box|search bar|chat ?box|message box)$', caseSensitive: false),
    RegExp(r'^(?:please\s+)?(?:write|type)\s+here\s*[:\-]?\s+(.+)$', caseSensitive: false),
    RegExp(r'^(?:ekhane|akhane|box ?e|boxe|ghore)\s+(?:lekho|likho|likhe dao|lekh|type koro)\s*[:\-]?\s+(.+)$', caseSensitive: false),
    RegExp(normalizeBangla(r'^টাইপ\s*(?:করো|কর|করে দাও)\s*[:\-]?\s+(.+)$')),
    RegExp(normalizeBangla(r'^(?:এখানে|বক্সে|ঘরে)\s+(?:লেখো|লিখো|লিখে দাও|টাইপ করো)\s*[:\-]?\s+(.+)$')),
  ];
  for (final re in patterns) {
    final m = re.firstMatch(s);
    if (m == null) continue;
    final text = m.group(1)!.trim().replaceAll(RegExp(r'''^["'“‘]+|["'”’]+$'''), '').trim();
    if (text.isEmpty) return null;
    return text.length > 500 ? text.substring(0, 500) : text;
  }
  // "happy birthday type koro" / "শুভ জন্মদিন টাইপ করো"
  final trailing = RegExp(normalizeBangla(r'^(.{1,200}?)\s+(?:type koro|type kore dao|টাইপ করো|টাইপ করে দাও)$'), caseSensitive: false).firstMatch(s);
  if (trailing != null) {
    final text = trailing.group(1)!.trim();
    if (text.isNotEmpty && !RegExp(r'^(?:ki|কী|কি|kon|what)\b').hasMatch(text)) return text;
  }
  return null;
}

/// "ব্যাকআপ নাও", "data backup koro", "backup my data" → backup;
/// "restore my backup", "ডাটা ফিরিয়ে আনো" → restore. Not other apps'
/// backups ("whatsapp backup", "google photos backup").
String? backupRequest(String raw) {
  final t = _plain(raw);
  bool has(String p) => _has(t, p);
  if (has(r'whats ?app|google|photos?|drive|gmail|facebook|হোয়াটসঅ্যাপ|গুগল|ড্রাইভ|ফটো')) return null;
  final backup = has(r'back ?up|ব্যাক ?আপ');
  final restore = has(r'restore|রিস্টোর|রিস্টোর|(data|ডাটা|ডেটা|তথ্য)(gulo|গুলো)? (firiye|ferot) (ano|anon|দাও|আনো)|(ফিরিয়ে|ফেরত) আনো');
  if (restore && (backup || has(r'data|ডাটা|ডেটা|তথ্য|records?|file|ফাইল'))) return 'restore';
  if (backup && has(r'data|ডাটা|ডেটা|তথ্য|records?|(?:^|\s)(nao|koro|kore rakho|rakho|make|create|take|everything|all|sob|shob)(?:\s|$)|নাও|করো|করে রাখো|রাখো|সব')) return 'backup';
  return null;
}

/// The parts of a sentence that may hold several actions: "torch jalao
/// tarpor volume barao", "set an alarm for 7 and turn off the torch",
/// "সাইলেন্ট করো আর সকাল ৬টায় এলার্ম দাও". Split on "then/and/তারপর/আর/
/// ar/,"; null when there is nothing to split. Whether every part really is
/// an action is checked by the caller.
List<String>? splitActions(String clean) {
  final parts = clean
      .split(RegExp(
        normalizeBangla(r'\s*,?\s+(?:and then|after that|then|and|tarpore|tarpor|tar por|erpor|ebong|aar|ar)\s+|\s*,?\s*(?<![ঀ-৿])(?:তারপরে|তারপর|এরপর|এবং|আর)(?![ঀ-৿])\s*|\s*,\s+'),
        caseSensitive: false,
      ))
      .map((p) => p.trim().replaceAll(RegExp(r'^[,।.\s]+|[,।.\s]+$'), ''))
      .where((p) => p.isNotEmpty)
      .toList();
  return parts.length < 2 || parts.length > 3 ? null : parts;
}
