import '../../../core/bangla_digits.dart';

/// Unit conversions and numbers in words (v1.5), on the phone, no internet.
///
/// Includes the units people in Bangladesh use every day: land (কাঠা,
/// বিঘা, শতাংশ/ডেসিমাল), weight (মণ, সের, ছটাক, ভরি/তোলা), length (হাত,
/// গজ), next to metric and imperial units. Land units use the standard
/// Bangladesh values (1 কাঠা = 720 sq ft, 1 বিঘা = 20 কাঠা, 1 শতাংশ =
/// 435.6 sq ft); some districts use other local sizes, which the answer says.

enum UnitKind { length, area, weight, volume, temperature, data }

class UnitDef {
  const UnitDef(this.id, this.kind, this.factor, this.en, this.bn, this.pattern);

  final String id;
  final UnitKind kind;

  /// How many base units one of this is (m, sq ft, g, ml, MB). Unused for temperature.
  final double factor;
  final String en;
  final String bn;

  /// Names people say (Bangla, Banglish, English), as a regex alternation.
  final String pattern;
}

/// Longer names first inside each pattern, so "square feet" wins over "feet".
const units = <UnitDef>[
  // ---- area (base: square foot) ----
  UnitDef('sqft', UnitKind.area, 1, 'square feet', 'বর্গফুট',
      r'square ?(?:feet|foot|fit)|sq\.? ?(?:ft|feet)|sqft|sft|বর্গ ?ফুট|স্কয়ার ?(?:ফিট|ফুট)|স্কোয়ার ?(?:ফিট|ফুট)'),
  UnitDef('sqm', UnitKind.area, 10.7639104, 'square metres', 'বর্গমিটার',
      r'square ?(?:meters?|metres?|mitar)|sq\.? ?m(?![a-z])|বর্গ ?মিটার|স্কয়ার ?মিটার'),
  UnitDef('acre', UnitKind.area, 43560, 'acres', 'একর', r'acres?|একর'),
  UnitDef('hectare', UnitKind.area, 107639.104, 'hectares', 'হেক্টর', r'hectares?|hektor|হেক্টর'),
  UnitDef('decimal', UnitKind.area, 435.6, 'decimals', 'শতাংশ',
      r'decimals?|shotok|shotangsho|shotangso|শতাংশ|শতক|ডেসিমাল|ডেসিমেল'),
  UnitDef('katha', UnitKind.area, 720, 'katha', 'কাঠা', r'kathas?|kattha|কাঠা'),
  UnitDef('bigha', UnitKind.area, 14400, 'bigha', 'বিঘা', r'bighas?|bigah|বিঘা'),
  // ---- length (base: metre) ----
  UnitDef('mm', UnitKind.length, 0.001, 'millimetres', 'মিলিমিটার', r'millimet(?:er|re)s?|mm|মিলিমিটার|মিমি'),
  UnitDef('cm', UnitKind.length, 0.01, 'centimetres', 'সেন্টিমিটার', r'centimet(?:er|re)s?|cm|সেন্টিমিটার|সেমি'),
  UnitDef('km', UnitKind.length, 1000, 'kilometres', 'কিলোমিটার', r'kilomet(?:er|re)s?|kilo ?mitar|km|কিলোমিটার|কিমি'),
  UnitDef('m', UnitKind.length, 1, 'metres', 'মিটার', r'met(?:er|re)s?|mitar|মিটার'),
  UnitDef('inch', UnitKind.length, 0.0254, 'inches', 'ইঞ্চি', r'inch(?:es)?|inchi|ইঞ্চি'),
  UnitDef('ft', UnitKind.length, 0.3048, 'feet', 'ফুট', r'feet|foot|fut|ft|ফুট|ফিট'),
  UnitDef('yard', UnitKind.length, 0.9144, 'yards', 'গজ', r'yards?|goj|gaj|গজ'),
  UnitDef('mile', UnitKind.length, 1609.344, 'miles', 'মাইল', r'miles?|mail|মাইল'),
  UnitDef('hath', UnitKind.length, 0.4572, 'haat (cubits)', 'হাত', r'haath?|hath|হাত'),
  // ---- weight (base: gram) ----
  UnitDef('kg', UnitKind.weight, 1000, 'kilograms', 'কেজি', r'kilograms?|kilo ?gram|kilos?|kgs?|kezi|kg|কেজি|কিলোগ্রাম|কিলো'),
  UnitDef('g', UnitKind.weight, 1, 'grams', 'গ্রাম', r'grams?|grammes?|gm|gms|gram|গ্রাম'),
  UnitDef('ton', UnitKind.weight, 1000000, 'tonnes', 'টন', r'tonnes?|tons?|টন'),
  UnitDef('lb', UnitKind.weight, 453.59237, 'pounds', 'পাউন্ড', r'pounds?|lbs?|পাউন্ড'),
  UnitDef('oz', UnitKind.weight, 28.349523125, 'ounces', 'আউন্স', r'ounces?|oz|আউন্স'),
  UnitDef('maund', UnitKind.weight, 37324.2, 'maunds (mon)', 'মণ', r'maunds?|mon|mone|monn|মণ|মন'),
  UnitDef('seer', UnitKind.weight, 933.1, 'seers', 'সের', r'seers?|sher|ser|সের'),
  UnitDef('chatak', UnitKind.weight, 58.32, 'chatak', 'ছটাক', r'chatak|chotak|chhatak|ছটাক'),
  UnitDef('tola', UnitKind.weight, 11.664, 'tola (bhori)', 'ভরি', r'tolas?|bhori|vori|bhori|ভরি|তোলা'),
  // ---- volume (base: millilitre) ----
  UnitDef('ml', UnitKind.volume, 1, 'millilitres', 'মিলিলিটার', r'millilit(?:er|re)s?|ml|মিলিলিটার|মিলি'),
  UnitDef('l', UnitKind.volume, 1000, 'litres', 'লিটার', r'lit(?:er|re)s?|litar|লিটার'),
  UnitDef('gallon', UnitKind.volume, 3785.411784, 'US gallons', 'গ্যালন', r'gallons?|gelon|গ্যালন'),
  // ---- temperature ----
  UnitDef('c', UnitKind.temperature, 1, '°C', '°সে', r'celsius|celcius|centigrade|selsius|সেলসিয়াস|সেন্টিগ্রেড|°c'),
  UnitDef('f', UnitKind.temperature, 1, '°F', '°ফা', r'fahrenheit|farenheit|fahrenhite|farenhait|ফারেনহাইট|°f'),
  // ---- data (base: megabyte, 1 GB = 1024 MB) ----
  UnitDef('mb', UnitKind.data, 1, 'MB', 'এমবি', r'megabytes?|mb|এমবি|মেগাবাইট'),
  UnitDef('gb', UnitKind.data, 1024, 'GB', 'জিবি', r'gigabytes?|gb|জিবি|গিগাবাইট'),
  UnitDef('tb', UnitKind.data, 1048576, 'TB', 'টিবি', r'terabytes?|tb|টিবি|টেরাবাইট'),
];

/// Every unit id (the `convert` tool's allowed values; a test checks it matches [units]).
const unitIds = {
  'sqft', 'sqm', 'acre', 'hectare', 'decimal', 'katha', 'bigha', 'mm', 'cm', 'km', 'm', 'inch', 'ft', 'yard', 'mile',
  'hath', 'kg', 'g', 'ton', 'lb', 'oz', 'maund', 'seer', 'chatak', 'tola', 'ml', 'l', 'gallon', 'c', 'f', 'mb', 'gb', 'tb',
};

final _byId = {for (final u in units) u.id: u};
UnitDef? unitById(String? id) => id == null ? null : _byId[id];

/// Number words that may stand where a number is: "এক বিঘা", "one acre", "a tola".
const _numberWords = <String, int>{
  'a': 1, 'an': 1, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
  'ek': 1, 'dui': 2, 'tin': 3, 'char': 4, 'pach': 5, 'panch': 5, 'choy': 6, 'sat': 7, 'at': 8, 'noy': 9, 'dosh': 10,
  'এক': 1, 'দুই': 2, 'তিন': 3, 'চার': 4, 'পাঁচ': 5, 'ছয়': 6, 'সাত': 7, 'আট': 8, 'নয়': 9, 'দশ': 10,
};

/// One unit mentioned in a sentence: where it is and the number before it.
class _Mention {
  _Mention(this.unit, this.start, this.end, this.value);
  final UnitDef unit;
  final int start;
  final int end;
  final double? value;
}

final _unitRegexes = [
  for (final u in units)
    (
      u,
      // Not inside a longer word ("om" in "from", "ft" in "after"). Bangla
      // words may carry a case ending: "বিঘায়", "মণে", "কাঠাতে".
      RegExp(normalizeBangla('(?<![a-zঀ-৿])(?:${u.pattern})(?:e|te|য়|য়|ে|এ|তে|র|er)?(?![a-zঀ-৿])')),
    ),
];

final _numberBefore = RegExp(normalizeBangla(r'(\d+(?:[.,]\d+)*|[a-zঀ-৿]+)\s*(?:degrees?|degree|ডিগ্রি)?\s*$'));

/// A conversion request: "৫ কাঠা কত বর্গফুট", "1 mon e koto kg", "convert
/// 10 kg to pounds", "how many katha in one bigha", "what is 100 °F in
/// Celsius". Two units of the same kind, a number before the first, and a
/// question or "convert". Returns {value, from, to} or null.
///
/// Money sentences ("1 kg chal 80 taka") name one unit and a price, never
/// two units, so they stay expenses.
Map<String, Object?>? conversionRequest(String raw) {
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase().replaceAll(RegExp(r'[?!।]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.isEmpty) return null;
  if (RegExp(normalizeBangla(r'(?:^|\s)(?:taka|tk)(?:\s|$)|টাকা|৳|remind|মনে কর|mone kor')).hasMatch(t)) return null;
  final cue = RegExp(normalizeBangla(
    r'(?:^|\s)(?:koto|kto|koy|convert|in|to|into|equals?|soman|shoman|how many|how much|what is|what.s|is|are|hoy|hobe)(?:\s|$)|কত|কয়|সমান|=|হয়|হবে|রূপান্তর',
  )).hasMatch(t);
  if (!cue) return null;

  final found = <_Mention>[];
  for (final (u, re) in _unitRegexes) {
    for (final m in re.allMatches(t)) {
      // A longer unit already covers this spot ("square feet" vs "feet").
      if (found.any((f) => m.start < f.end && f.start < m.end)) continue;
      final before = _numberBefore.firstMatch(t.substring(0, m.start));
      double? value;
      if (before != null) {
        final word = before.group(1)!;
        value = double.tryParse(word.replaceAll(',', '')) ?? _numberWords[word]?.toDouble();
      }
      found.add(_Mention(u, m.start, m.end, value));
    }
  }
  if (found.length < 2) return null;
  found.sort((a, b) => a.start.compareTo(b.start));

  // "5 feet 6 inch koto cm": feet and inches together, in inches.
  if (found.length == 3 && found[0].unit.id == 'ft' && found[1].unit.id == 'inch' && found[0].value != null && found[1].value != null) {
    final to = found[2].unit;
    if (to.kind != UnitKind.length) return null;
    return {'value': _num(found[0].value! * 12 + found[1].value!), 'from': 'inch', 'to': to.id};
  }
  if (found.length != 2) return null;
  final a = found[0], b = found[1];
  if (a.unit.kind != b.unit.kind || a.unit.id == b.unit.id) return null;
  // The unit with a number is what to convert; "how many katha in one bigha" names the target first.
  final (from, to) = a.value != null ? (a, b) : (b.value != null ? (b, a) : (null, null));
  if (from == null || to == null) return null;
  // "a"/"an" counts only right before the unit ("in a tola"), not anywhere.
  return {'value': _num(from.value!), 'from': from.unit.id, 'to': to.unit.id};
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Converts [value] from one unit to another of the same kind. Null if they differ.
double? convertUnits(double value, String fromId, String toId) {
  final from = unitById(fromId), to = unitById(toId);
  if (from == null || to == null || from.kind != to.kind) return null;
  if (from.kind == UnitKind.temperature) {
    if (from.id == to.id) return value;
    return from.id == 'c' ? value * 9 / 5 + 32 : (value - 32) * 5 / 9;
  }
  return value * from.factor / to.factor;
}

/// A readable number: up to 2 decimals for normal sizes, more for tiny ones,
/// with thousands separated ("14,400", "0.0283", "37.32").
String formatAmount(double v, String lang) {
  String s;
  final a = v.abs();
  if (a != 0 && a < 0.01) {
    s = v.toStringAsPrecision(3);
  } else if (v == v.roundToDouble() && a < 1e15) {
    s = _group(v.toInt().toString());
  } else {
    final fixed = v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    final parts = fixed.split('.');
    s = parts.length == 2 ? '${_group(parts[0])}.${parts[1]}' : _group(parts[0]);
  }
  return lang == 'en' ? s : toBanglaDigits(s);
}

String _group(String digits) {
  final neg = digits.startsWith('-');
  final d = neg ? digits.substring(1) : digits;
  final out = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && (d.length - i) % 3 == 0) out.write(',');
    out.write(d[i]);
  }
  return '${neg ? '-' : ''}$out';
}

// ---------------------------------------------------------------------------
// Numbers in words ("১২৫০০ কথায় লেখো" → "বারো হাজার পাঁচশত টাকা মাত্র").

/// "১২৫০০ টাকা কথায় লিখে দাও", "write 2,450 in words", "15750 taka kothay
/// likhe dao". Returns {value, taka} or null. Banglish "kothay" (= কথায়)
/// counts only with "likho/lekho/bolo" after it, since it also means "where".
Map<String, Object?>? numberWordsRequest(String raw) {
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase().replaceAll(RegExp(r'[?!।]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final m = RegExp(normalizeBangla(
    r'(\d[\d,]*)\s*(taka|tk|টাকা)?\s*(?:(?:in|into) (?:bangla |bengali |english )?words|কথায়|কথায়|অক্ষরে|(?:kothay|kothai|kothae|kotha y) (?=likh|lekh|bol|lik))',
  )).firstMatch(t) ??
      RegExp(r'(?:write|spell|say)(?: out)? (\d[\d,]*) (taka |tk )?(?:in|as) words').firstMatch(t);
  if (m == null) return null;
  final value = int.tryParse(m.group(1)!.replaceAll(',', ''));
  if (value == null || value > 999999999999) return null;
  return {'value': '$value', 'taka': m.group(2) != null};
}

const _bnOnes = [
  'শূন্য', 'এক', 'দুই', 'তিন', 'চার', 'পাঁচ', 'ছয়', 'সাত', 'আট', 'নয়', 'দশ',
  'এগারো', 'বারো', 'তেরো', 'চৌদ্দ', 'পনেরো', 'ষোলো', 'সতেরো', 'আঠারো', 'উনিশ', 'বিশ',
  'একুশ', 'বাইশ', 'তেইশ', 'চব্বিশ', 'পঁচিশ', 'ছাব্বিশ', 'সাতাশ', 'আটাশ', 'ঊনত্রিশ', 'ত্রিশ',
  'একত্রিশ', 'বত্রিশ', 'তেত্রিশ', 'চৌত্রিশ', 'পঁয়ত্রিশ', 'ছত্রিশ', 'সাঁইত্রিশ', 'আটত্রিশ', 'ঊনচল্লিশ', 'চল্লিশ',
  'একচল্লিশ', 'বিয়াল্লিশ', 'তেতাল্লিশ', 'চুয়াল্লিশ', 'পঁয়তাল্লিশ', 'ছেচল্লিশ', 'সাতচল্লিশ', 'আটচল্লিশ', 'ঊনপঞ্চাশ', 'পঞ্চাশ',
  'একান্ন', 'বাহান্ন', 'তিপ্পান্ন', 'চুয়ান্ন', 'পঞ্চান্ন', 'ছাপ্পান্ন', 'সাতান্ন', 'আটান্ন', 'ঊনষাট', 'ষাট',
  'একষট্টি', 'বাষট্টি', 'তেষট্টি', 'চৌষট্টি', 'পঁয়ষট্টি', 'ছেষট্টি', 'সাতষট্টি', 'আটষট্টি', 'ঊনসত্তর', 'সত্তর',
  'একাত্তর', 'বাহাত্তর', 'তিয়াত্তর', 'চুয়াত্তর', 'পঁচাত্তর', 'ছিয়াত্তর', 'সাতাত্তর', 'আটাত্তর', 'ঊনআশি', 'আশি',
  'একাশি', 'বিরাশি', 'তিরাশি', 'চুরাশি', 'পঁচাশি', 'ছিয়াশি', 'সাতাশি', 'অষ্টাশি', 'ঊননব্বই', 'নব্বই',
  'একানব্বই', 'বিরানব্বই', 'তিরানব্বই', 'চুরানব্বই', 'পঁচানব্বই', 'ছিয়ানব্বই', 'সাতানব্বই', 'আটানব্বই', 'নিরানব্বই',
];

/// Bangla words in the Bangladeshi system (শত, হাজার, লক্ষ, কোটি), the way
/// amounts are written on cheques: 12500 → "বারো হাজার পাঁচশত".
String banglaNumberWords(int n) {
  if (n == 0) return _bnOnes[0];
  if (n < 0) return 'ঋণাত্মক ${banglaNumberWords(-n)}';
  final parts = <String>[];
  final crore = n ~/ 10000000;
  if (crore > 0) parts.add('${banglaNumberWords(crore)} কোটি');
  var rest = n % 10000000;
  final lakh = rest ~/ 100000;
  if (lakh > 0) parts.add('${_bnOnes[lakh]} লক্ষ');
  rest %= 100000;
  final thousand = rest ~/ 1000;
  if (thousand > 0) parts.add('${_bnOnes[thousand]} হাজার');
  rest %= 1000;
  final hundred = rest ~/ 100;
  if (hundred > 0) parts.add('${_bnOnes[hundred]}শত');
  rest %= 100;
  if (rest > 0) parts.add(_bnOnes[rest]);
  return parts.join(' ');
}

const _enOnes = [
  'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve',
  'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen',
];
const _enTens = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'];

String _enBelow100(int n) => n < 20 ? _enOnes[n] : '${_enTens[n ~/ 10]}${n % 10 == 0 ? '' : '-${_enOnes[n % 10]}'}';

/// English words in the same lakh/crore system Bangladeshi cheques use:
/// 2450 → "two thousand four hundred fifty", 150000 → "one lakh fifty thousand".
String englishNumberWords(int n) {
  if (n == 0) return 'zero';
  if (n < 0) return 'minus ${englishNumberWords(-n)}';
  final parts = <String>[];
  final crore = n ~/ 10000000;
  if (crore > 0) parts.add('${englishNumberWords(crore)} crore');
  var rest = n % 10000000;
  final lakh = rest ~/ 100000;
  if (lakh > 0) parts.add('${_enBelow100(lakh)} lakh');
  rest %= 100000;
  final thousand = rest ~/ 1000;
  if (thousand > 0) parts.add('${_enBelow100(thousand)} thousand');
  rest %= 1000;
  final hundred = rest ~/ 100;
  if (hundred > 0) parts.add('${_enOnes[hundred]} hundred');
  rest %= 100;
  if (rest > 0) parts.add(_enBelow100(rest));
  return parts.join(' ');
}
