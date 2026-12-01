import '../../../core/bangla_digits.dart';

/// A short answer from Wikipedia.
class WikiAnswer {
  const WikiAnswer({required this.title, required this.text, required this.lang});
  final String title;

  /// The first sentence or two of the article, cleaned for speaking.
  final String text;

  /// The language of [text] ('bn' or 'en'); Bolo speaks it in that language.
  final String lang;
}

/// One search hit, as read from the Wikipedia API.
class WikiPage {
  const WikiPage({required this.title, required this.extract, this.rank = 0, this.disambiguation = false, this.otherLangTitle});
  final String title;
  final String extract;
  final int rank;
  final bool disambiguation;

  /// The same article in the other language (bn ↔ en), if there is one.
  final String? otherLangTitle;
}

/// Words that say a question is about the user, the phone or now, not an
/// encyclopedia topic ("what is my name", "what is the time").
final _personal = RegExp(normalizeBangla(
  r'(^|[^a-z])(my|your|our|me|you|i|it|this|that|today|tomorrow|now|time|date|weather|name|ami|amar|amake|tumi|tomar|tomake|apni|apnar|apnake|eta|ota|eita|oita|aj|aaj|ajke|aajke|kal|somoy|tarikh|nam|naam|abohawa)([^a-z]|$)'
  r'|(?<![ঀ-৿])(আমার|আমাকে|আমি|তুমি|তোমার|তোমাকে|আপনি|আপনার|আপনাকে|এটা|ওটা|কাল|নাম)(?![ঀ-৿])|আজ|সময়|তারিখ|আবহাওয়া',
));

/// The topic of an encyclopedia question ("who is Kazi Nazrul Islam",
/// "পদ্মা সেতু সম্পর্কে বলো", "sheikh mujibur rahman ke"), or null.
/// [loose]: also accept "X ki" / "X কী" / "X ke" (used only after nothing
/// else understood the sentence).
String? lookupTopic(String raw, {bool loose = false}) {
  final clean = normalizeBangla(raw)
      .trim()
      .replaceAll(RegExp(r'[?？!।.]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ');
  final t = clean.toLowerCase();
  const strict = [
    r'^(?:hey |ok |bolo |please )?(?:who|what) (?:is|are|was|were) (?:a |an |the )?(.+)$',
    r"^(?:who|what)'s (?:a |an |the )?(.+)$",
    r'^(?:please )?(?:tell me|tell us) (?:something |a bit |more )?about (?:the )?(.+)$',
    r'^(?:what do you know about|explain|define|describe) (?:the )?(.+)$',
    r'^(.+?) (?:somporke|shomporke|somporkey|sompork|niye) (?:kichu )?(?:bolo|bolen|bolun|janao|janan|bolo to|jante chai)$',
    r'^(.+?) (?:ke|k) (?:chilen|chhilen|silen|chilo|chhilo|silo)$',
    r'^(.+?) (?:er|r) (?:itihash|itihas|jiboni|biography|history)$',
    r'^(.+?) সম্পর্কে (?:কিছু )?(?:বলো|বলুন|বলেন|জানাও|জানান|জানতে চাই)$',
    r'^(.+?) কে ছিলেন$|^(.+?) কে ছিল$',
    r'^(.+?) (?:কী|কি) (?:জিনিস|জিনিষ)$',
    r'^(.+?)(?:এর|র) (?:ইতিহাস|জীবনী)$',
  ];
  const looseOnes = [
    r'^(.+?) (?:ke|kara)$',
    r'^(.+?) (?:ki|kii|ki jinish|ki jinis)$',
    r'^(.+?) (?:কে|কারা)$',
    r'^(.+?) (?:কী|কি)$',
  ];
  for (final p in [...strict, if (loose) ...looseOnes]) {
    final m = RegExp(p).firstMatch(t);
    if (m == null) continue;
    final g = (m.group(1) ?? (m.groupCount > 1 ? m.group(2) : null))?.trim();
    if (g == null || g.isEmpty) continue;
    // Take the topic from the original text (keeps its capitals).
    final start = t.indexOf(g);
    final topic = (start >= 0 ? clean.substring(start, start + g.length) : g).trim();
    if (topic.length < 2 || topic.length > 60 || topic.split(' ').length > 6) return null;
    if (RegExp(r'\d').hasMatch(toAsciiDigits(topic))) return null; // "what is 5 + 5"
    if (_personal.hasMatch(topic.toLowerCase())) return null;
    return topic;
  }
  return null;
}

const _stop = {
  'the', 'a', 'an', 'of', 'in', 'on', 'and', 'or', 'to', 'for', 'is', 'er', 'ar', 'r', 'e', 'te', 'ki', 'ke',
  'এর', 'র', 'ও', 'এবং', 'কী', 'কি', 'কে',
};

List<String> _tokens(String s) => normalizeBangla(s)
    .toLowerCase()
    .replaceAll(RegExp(r'\([^)]*\)'), ' ')
    .replaceAll(RegExp(r'''[,.;:!?'"“”‘’()\[\]–—\-]'''), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty && !_stop.contains(w))
    .toList();

/// "mujib" ~ "mujibur", "সুন্দরবনের" ~ "সুন্দরবন": the same word with an ending.
bool _sameWord(String a, String b) {
  if (a == b) return true;
  final short = a.length <= b.length ? a : b;
  final long = a.length <= b.length ? b : a;
  return short.runes.length >= 3 && long.startsWith(short) && long.runes.length - short.runes.length <= 4;
}

/// True when [page] is really about [topic]: most of the title's words are
/// in the question, or the article's first sentence contains every word of
/// the question ("বাংলাদেশের রাজধানী" → "ঢাকা বাংলাদেশের রাজধানী …").
/// Otherwise Bolo says it didn't find it rather than reading a wrong article.
bool pageAnswers(String topic, WikiPage page) {
  if (page.disambiguation || page.extract.trim().isEmpty) return false;
  final q = _tokens(topic);
  if (q.isEmpty) return false;
  final title = _tokens(page.title);
  if (title.isNotEmpty) {
    final hits = title.where((w) => q.any((x) => _sameWord(w, x))).length;
    final asked = q.where((x) => title.any((w) => _sameWord(w, x))).length;
    // Every word asked (or 2 of 3 for long questions), and most of the title.
    final enough = asked == q.length || (q.length >= 3 && asked * 3 >= q.length * 2);
    if (hits > 0 && hits * 2 >= title.length && enough) return true;
  }
  final first = _tokens(firstSentences(page.extract, 1));
  return q.every((x) => first.any((w) => _sameWord(w, x)));
}

/// The first [n] sentences of [text], without parentheses (pronunciations,
/// dates and alternative names read badly aloud), at most [maxChars].
String firstSentences(String text, int n, {int maxChars = 360}) {
  var t = text;
  // Nested parentheses: remove the innermost first.
  for (var i = 0; i < 3; i++) {
    t = t.replaceAll(RegExp(r'\s*\([^()]*\)'), '');
  }
  t = t.replaceAll(RegExp(r'\s+'), ' ').replaceAll(' ,', ',').trim();
  final out = StringBuffer();
  var count = 0;
  for (final m in RegExp(r'[^।.!?]+[।.!?]+(?=\s|$)|[^।.!?]+$').allMatches(t)) {
    final s = m.group(0)!.trim();
    if (s.isEmpty) continue;
    if (out.isNotEmpty && out.length + s.length + 1 > maxChars) break;
    if (out.isNotEmpty) out.write(' ');
    out.write(s);
    count++;
    if (count >= n) break;
  }
  var r = out.toString();
  if (r.length > maxChars) {
    final cut = r.lastIndexOf(' ', maxChars);
    r = '${r.substring(0, cut > 0 ? cut : maxChars)}…';
  }
  return r;
}

/// Picks the best hit for [topic] from [pages] (search order), or null.
WikiPage? bestPage(String topic, List<WikiPage> pages) {
  final sorted = [...pages]..sort((a, b) => a.rank.compareTo(b.rank));
  for (final p in sorted) {
    if (pageAnswers(topic, p)) return p;
  }
  return null;
}
