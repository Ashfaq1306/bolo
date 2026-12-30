import '../../core/bangla_digits.dart';
import '../../core/dhaka_time.dart';
import 'date_words.dart';
import 'debt_direction.dart';

/// A free, offline, rule-based parser that runs on the phone.
///
/// It is the **fallback** for when the AI (the `parseCommand` Cloud Function)
/// can't be used: the function isn't deployed yet, or the server failed. It
/// understands common Bangla / Banglish / English patterns, but it is much
/// less clever than the AI, so it always reports a modest confidence and the
/// user reviews everything on the confirmation card (money still needs an
/// explicit Confirm).
///
/// It returns the same JSON shape as the server (functions/src/parse/validate.ts)
/// so it plugs into `ParsedCommand.fromServer`.
Map<String, dynamic> parseOnDevice(String input, DateTime now) {
  final raw = normalizeBangla(input);
  final text = toAsciiDigits(raw).toLowerCase().replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
  final today = DhakaTime.toDhaka(now);

  String dayOffset(int days) => DhakaTime.isoDate(DhakaTime.at(today.year, today.month, today.day + days, 12));

  bool has(String pattern) => RegExp(pattern).hasMatch(text);

  // ---------- intent ----------
  var amount = _amount(text);
  // Debts and repayments: who owes whom is read from subject/object, never
  // guessed (debt_direction.dart). Questions ("koto taka pabe?") aren't debts.
  final question = has(r'(^|[^a-z])(koto|how much|how many|who|kar|ke ke)([^a-z]|$)|(?<![ঀ-৿])(কত|কার|কে কে)(?![ঀ-৿])|\?');
  final debt = question ? null : classifyDebt(text, hasAmount: amount != null);
  var intent = 'unknown';
  if (isNegatedReminder(text)) {
    // "don't remind me": the router answers it; nothing is proposed.
  } else if (has(r'remind|mone kor|mone koriye|মনে কর|মনে করি|alarm|reminder|যেন ভুলে না')) {
    intent = 'create_reminder';
  } else if (has(_callPattern)) {
    // Assistant actions. ("Remind me to call X" stays a reminder: checked above.)
    intent = 'call_contact';
  } else if (has(_playPattern)) {
    intent = 'play_media';
  } else if (has(_openPattern)) {
    intent = 'open_app';
  } else if (debt != null) {
    // A negated debt ("hasn't returned it") stays 'unknown': nothing is
    // recorded, and unknownFallback answers it (no empty card).
    intent = switch (debt) {
      DebtKind.receivable => 'add_receivable',
      DebtKind.payable => 'add_payable',
      DebtKind.settle => 'settle_ledger',
      DebtKind.unclear => 'add_ledger',
      DebtKind.negated => 'unknown',
    };
    if (debt == DebtKind.settle) amount = partialRepaymentAmount(text) ?? amount;
  } else if (amount != null && !question && _isIncome(text)) {
    // Finance v2: money received ("beton pelam 30000", "বোনাস পেয়েছি").
    // After debts, so "ferot dilo" / "dhar nilam" keep their meaning.
    intent = 'add_income';
  } else if (amount != null && !question && gavePerson(raw, text) != null && _category(text) == 'other' && !_paidForSomething(text)) {
    // "Kamal ke 500 taka diyechilam": lent or spent? The user says which.
    intent = 'add_ledger';
  } else if (amount != null && has(r'khoroch|খরচ|spent|spend|kinlam|কিনলাম|kinsi|কিনেছি|dilam|দিলাম|bill|বিল|recharge|রিচার্জ|vara|ভাড়া|paid|kharach')) {
    intent = 'add_expense';
  } else if (has(r'summary|hisab|হিসাব|koto khoroch|কত খরচ|ajke ki|আজকে কী|আজ কী|koto (taka )?(pabo|dibo|debo|dite hobe|baki)|কত (টাকা )?(পাব|দেব|দিব|দিতে হবে|বাকি)')) {
    // (before tasks: "kar kache koto taka dite hobe" is a question, not a to-do)
    intent = 'query_summary';
  } else if (has(r'korte hobe|করতে হবে|submit|deadline|task|jama dite|জমা দিতে|শেষ করতে|shesh korte|porte hobe|পড়তে হবে|[a-z]{2,}te hobe|[ঀ-৿]{2,}তে হবে')) {
    // "doodh kinte hobe", "ঔষধ আনতে হবে": "-te hobe" = something to do.
    intent = 'create_task';
  } else if (amount != null && has(r'taka|টাকা|tk|৳')) {
    // "lunch 350 taka" with no verb: most likely an expense.
    intent = 'add_expense';
  } else if (amount != null && amount >= 10 && !question && _barePurchase(text)) {
    // "lunch 250", "uber e 320 gelo": something bought and a number.
    intent = 'add_expense';
  }

  // ---------- date ----------
  String? date;
  var ambiguity = 'none';
  if (has(r'gotokal|গতকাল|yesterday')) {
    date = dayOffset(-1);
  } else if (has(r'porshu|পরশু|day after tomorrow')) {
    date = dayOffset(2);
  } else if (has(r'(^|[^a-z])(kal|kalke|tomorrow)([^a-z]|$)|আগামীকাল|(?<![ঀ-৿])কাল')) {
    // "kal" means yesterday OR tomorrow. Money already spent -> yesterday.
    // After midnight and before 5 AM people haven't slept yet: "kal sokal"
    // / "tomorrow morning" means the morning that is coming, i.e. today.
    date = intent == 'add_expense' || intent == 'add_income' ? dayOffset(-1) : (today.hour < 5 ? dayOffset(0) : dayOffset(1));
  } else if (has(r'(^|[^a-z])(aaj|aj|ajke|aajke|today|tonight)([^a-z]|$)|আজ')) {
    date = dayOffset(0);
  }
  // A named day or date. One that doesn't exist stays empty: the card asks.
  final past = intent == 'add_expense' || intent == 'add_income' || intent == 'settle_ledger';
  final named = calendarDate(text, now, past: past);
  if (named.found) {
    date = named.iso;
  } else {
    date ??= weekdayDate(text, now, past: past);
  }
  final daySaid = date != null || named.found;

  // ---------- time ----------
  String? time;
  final alternatives = <Map<String, dynamic>>[];
  final tm = RegExp(r'(?<![\d.])(\d{1,2})(?:[:.](\d{2}))?\s*(?:tay|tai|tar(?!ikh)|ta(?!ka|rikh)|টায়|টায়|টার|টা(?!কা)|am(?![a-z])|pm(?![a-z])|baje|বাজে|o.?clock)').firstMatch(text) ??
      (intent == 'create_reminder' || intent == 'create_task' ? bareClock.firstMatch(text) : null);
  if (tm != null) {
    final bare = tm.groupCount > 2;
    var h = int.parse(tm.group(1) ?? tm.group(3)!);
    final m = int.tryParse(tm.group(2) ?? (bare ? tm.group(4) : null) ?? '') ?? 0;
    final after = text.substring(tm.start, (tm.end + 3).clamp(0, text.length));
    final pm = after.contains('pm') || has(r'bikal|bikel|বিকাল|বিকেল|shondha|sondha|সন্ধ্যা|evening|afternoon');
    final night = has(r'(^|[^a-z])rat|রাত|night|tonight');
    final noon = has(r'dupur|দুপুর|(?<!after)noon');
    final morning = after.contains('am') || has(r'sokal|shokal|সকাল|morning|bhor|ভোর');
    if (h <= 23 && m < 60) {
      if (pm && h < 12) {
        h += 12;
      } else if (night && h >= 6 && h < 12) {
        h += 12;
      } else if (noon && h <= 4) {
        h += 12;
      } else if (after.contains('am') && h == 12) {
        h = 0;
      } else if (!morning && !night && !noon && h >= 1 && h <= 11) {
        // "5 tay" with no day-part: AM or PM? Guess the likelier one and
        // offer the other as a one-tap alternative on the card.
        ambiguity = 'am_pm';
        final guess = h <= 6 ? h + 12 : h;
        final other = h <= 6 ? h : h + 12;
        final d = date ?? dayOffset(0);
        // The card shows our main guess first; list only the other reading.
        alternatives.add({'date': d, 'time': _hm(other, m)});
        h = guess;
      }
      time = _hm(h, m);
    }
  }
  // No day said and the time has passed today: the next time it comes. For
  // "9 tay" that is tonight at 9, with the morning offered as well.
  if (intent == 'create_reminder' && time != null && !daySaid && '${dayOffset(0)} $time'.compareTo('${dayOffset(0)} ${_hm(today.hour, today.minute)}') <= 0) {
    final other = alternatives.isEmpty ? null : alternatives.first['time'] as String?;
    if (other != null && other.compareTo(_hm(today.hour, today.minute)) > 0) {
      alternatives
        ..clear()
        ..add({'date': dayOffset(1), 'time': time});
      time = other;
    } else {
      date = dayOffset(1);
      if (alternatives.isNotEmpty) alternatives.first['date'] = dayOffset(1);
    }
  }

  // "10 minute pore", "in 2 hours", "আধা ঘণ্টা পরে": relative to now.
  final rel = relativeMinutes(text);
  if (rel != null && (intent == 'create_reminder' || intent == 'create_task')) {
    final at = today.add(Duration(minutes: rel));
    date = DhakaTime.isoDate(at);
    time = _hm(at.hour, at.minute);
    ambiguity = 'none';
    alternatives.clear();
  }

  var timeGuessed = false;
  if (intent == 'create_reminder' && !(named.found && named.iso == null)) {
    date ??= dayOffset(0);
    if (time == null) {
      timeGuessed = true;
      // No time said: the part of the day if one was ("kal rate" -> 9 PM),
      // else tomorrow/later -> 9 AM and today -> one hour from now.
      final part = dayPartHour(text);
      if (part != null && (date != dayOffset(0) || part > today.hour)) {
        time = _hm(part, 0);
      } else if (date == dayOffset(0)) {
        final inAnHour = today.add(const Duration(hours: 1));
        time = _hm(inAnHour.hour, 0);
        if (inAnHour.day != today.day) date = dayOffset(1);
      } else {
        time = '09:00';
      }
    }
  }
  if (intent == 'add_expense' || intent == 'add_income') date ??= dayOffset(0);

  final language = _language(raw, text);
  final rhythm = repeatSaid(text);
  final en = language == 'en';
  final clarification = named.found && named.iso == null
      ? (en ? "That date doesn't exist. Please pick the day." : 'এই তারিখটা নেই। দিনটা বেছে দিন।')
      : rhythm.unsupported && intent == 'create_reminder'
          ? (en
              ? 'Bolo can repeat a reminder daily or weekly only. This one will ring once unless you change it.'
              : 'বলো শুধু প্রতিদিন বা প্রতি সপ্তাহে মনে করাতে পারে। না বদলালে এটা একবারই বাজবে।')
          : intent == 'add_ledger' && gavePerson(raw, text) != null
              ? (en ? 'Will they pay it back, or was it spending? Please choose above.' : 'টাকাটা ফেরত পাবেন, নাকি এটা খরচ? উপরে বেছে দিন।')
              : timeGuessed
                  ? (en ? "You didn't say a time, so I filled one in. Please check it." : 'সময় বলেননি, তাই একটা বসিয়ে দিয়েছি। দেখে নিন।')
                  : null;

  return {
    'intent': intent,
    // Modest on purpose: this is a rules engine, not the AI.
    'confidence': intent == 'unknown' ? 0.2 : 0.6,
    'title': switch (intent) {
      'play_media' => _mediaQuery(raw),
      'open_app' => _appName(raw),
      'call_contact' => '',
      _ => _title(raw, intent),
    },
    'amount': const {'add_expense', 'add_income', 'add_receivable', 'add_payable', 'settle_ledger', 'add_ledger'}.contains(intent) ? amount : null,
    'person': switch (intent) {
      'call_contact' => _callee(raw, text),
      'add_expense' || 'add_income' || 'create_reminder' || 'create_task' || 'query_summary' || 'play_media' || 'open_app' => null,
      'add_receivable' || 'add_payable' || 'settle_ledger' || 'add_ledger' => gavePerson(raw, text) ?? debtPerson(raw, text) ?? _person(raw, text),
      _ => _person(raw, text),
    },
    'category': intent == 'add_expense' ? _category(text) : null,
    'incomeCategory': intent == 'add_income' ? _incomeCategory(text) : null,
    'date': date,
    'time': time,
    'ambiguity': ambiguity,
    'alternatives': alternatives,
    'reminderOffsetMinutes': null,
    'repeat': rhythm.repeat,
    'clarification': clarification,
    'language': language,
  };
}

String _hm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

/// Finds the money amount in taka. Prefers a number next to "taka"/"tk"/"৳",
/// then one with a multiplier (k, hajar, lakh), and skips clock times.
double? _amount(String text) {
  final number = RegExp(r'(?<![\d.:])(\d+(?:\.\d+)?)\s*(k(?![a-z])|hajar|hazar|হাজার|lakh|lac|লাখ|লক্ষ)?(?![\d])');
  double? withTaka;
  double? withMultiplier;
  double? plain;
  for (final m in number.allMatches(text)) {
    final rest = text.substring(m.end).trimLeft();
    if (RegExp(r'^(tay|tai|tar(?!ikh)|ta(?!ka|rikh)|টা(?!কা)|টায়|টায়|am(?![a-z])|pm(?![a-z])|baje|বাজে|[:.]\d)').hasMatch(rest) && m.group(2) == null) continue;
    var value = double.parse(m.group(1)!);
    final mult = m.group(2);
    if (mult != null) value *= RegExp(r'lakh|lac|লাখ|লক্ষ').hasMatch(mult) ? 100000 : 1000;
    final before = text.substring(0, m.start).trimRight();
    final nearTaka = RegExp(r'^(taka|tk|টাকা|৳|/-)').hasMatch(rest) || before.endsWith('৳') || before.endsWith('tk');
    if (nearTaka) {
      withTaka ??= value;
    } else if (mult != null) {
      withMultiplier ??= value;
    } else {
      plain ??= value;
    }
  }
  final v = withTaka ?? withMultiplier ?? plain;
  if (v == null || v <= 0 || v > 1e9) return null;
  return v;
}

/// "rahim ke 500 dite hobe" -> Rahim; "রহিমকে" -> রহিম; "karim er kache" -> Karim.
String? _person(String raw, String text) {
  const stop = {'borrowed', 'lent', 'loaned', 'owes', 'gave', 'ami', 'amake', 'amar', 'tomake', 'take', 'ke', 'kal', 'aaj', 'ajke', 'office', 'bari', 'basa', 'shob', 'sob', 'or', 'oke', 'ma', 'baba'};
  final latin = [
    RegExp(r'([a-z]{3,})\s+(?:ke|k)(?:\s|$)'),
    RegExp(r'([a-z]{3,})\s+(?:er|r)\s+(?:kache|kase|theke)'),
    RegExp(r'(?:to|from|with)\s+([a-z]{3,})'),
    RegExp(r'([a-z]{3,})\s+(?:amake|amk)(?:\s|$)'),
    RegExp(r'([a-z]{3,})\s+owes'),
    RegExp(r'^([a-z]{3,})\s+(?:taka|tk|ferot|shodh|amar)'),
  ];
  for (final re in latin) {
    final m = re.firstMatch(text);
    final name = m?.group(1);
    if (name != null && !stop.contains(name) && !RegExp(r'^(taka|tk|bill|rent|lunch|dinner|office|class|exam|kaj)$').hasMatch(name)) {
      return name[0].toUpperCase() + name.substring(1);
    }
  }
  final bn = [
    RegExp(r'([ঀ-৿]{2,})কে(?=\s|$)'),
    RegExp(r'([ঀ-৿]{2,}?)(?:এর|র) কাছে'),
    RegExp(r'([ঀ-৿]{2,}) আমাকে'),
    RegExp(r'^([ঀ-৿]{2,}) (?:টাকা|ফেরত|শোধ)'),
  ];
  const bnStop = {'আমা', 'তোমা', 'তা', 'ও', 'আমি', 'সবাই', 'আম'};
  for (final re in bn) {
    final m = re.firstMatch(raw);
    final name = m?.group(1);
    if (name != null && !bnStop.contains(name)) return name;
  }
  return null;
}

/// "beton", "vara", "bill": money that was paid for something, not lent.
bool _paidForSomething(String text) => RegExp(
      r'khoroch|kharach|খরচ|spent|spend|kinlam|kinsi|কিন|(^|[^a-z])(beton|betan|salary|tip|tips|bokshish|gift|upohar|eidi|salami|donation|dan|zakat|jakat|fee|tax|jonno|for|dam|bill|deposit|savings?|bksash|bkash|nagad)([^a-z]|$)|বেতন|বকশিশ|উপহার|সালামি|ঈদি|দান|যাকাত|জন্য|দাম|বাবদ',
    ).hasMatch(text);

/// A few words naming food, a ride, a bill or a recharge, and one number.
bool _barePurchase(String text) =>
    text.trim().split(RegExp(r'\s+')).length <= 5 &&
    RegExp(r'\d+').allMatches(text).length == 1 &&
    const {'food', 'transport', 'bills', 'mobile_recharge'}.contains(_category(text)) &&
    !RegExp(r'\d\s*(%|am|pm|kg|km|gb|mb|minute|min|ta(?!ka|rikh)|ti|jon|টা|টি|জন|কেজি|মিনিট)|(^|[^a-z])(at|number|no|route|class|ache|asche|kobe|kokhon|na)([^a-z]|$)|নম্বর|(?<![ঀ-৿])না(?![ঀ-৿])').hasMatch(text);

String _category(String text) {
  const rules = <String, String>{
    'mobile_recharge': r'recharge|রিচার্জ|flexi|ফ্লেক্সি|mb kinlam|internet pack|gp |robi|banglalink|airtel|teletalk',
    'transport': r'rickshaw|riksha|rikshaw|রিকশা|uber|pathao|পাঠাও|bus|বাস|cng|সিএনজি|train|ট্রেন|taxi|launch|লঞ্চ|metro|মেট্রো|vara diye|bike',
    'food': r'lunch|dinner|breakfast|nasta|nashta|নাস্তা|khabar|খাবার|cha|চা|coffee|restaurant|biriyani|বিরিয়ানি|bazar|বাজার|fuchka|ফুচকা|snacks|kacchi|খাওয়া|khawa',
    'bills': r'bill|বিল|electricity|current|বিদ্যুৎ|gas|গ্যাস|wifi|internet|rent|ভাড়া|vara|water|পানি',
    'health': r'doctor|ডাক্তার|medicine|oshudh|osudh|ওষুধ|hospital|হাসপাতাল|pharmacy|test',
    'education': r'book|boi|বই|tuition|টিউশন|fee|school|college|university|coaching|exam|পরীক্ষা|class',
    'shopping': r'shirt|jama|জামা|kapor|কাপড়|shopping|daraz|shoe|juta|জুতা|panjabi|পাঞ্জাবি|saree|শাড়ি',
    'family': r'ammu|abbu|ammake|abbuke|আম্মু|আব্বু|family|পরিবার|bhai|bon|ভাই|বোন|bari pathalam',
  };
  for (final e in rules.entries) {
    if (RegExp(e.value).hasMatch(text)) return e.key;
  }
  return 'other';
}

/// Makes a short title: drops the "remind me" part, dates, times, money and
/// filler, so "kal sokal 10 tay rent dite hobe mone koriye dio" becomes
/// "rent dite hobe" and "aaj lunch e 350 taka khoroch holo" becomes "lunch".
String _title(String raw, String intent) {
  var t = ' ${raw.trim().replaceAll(RegExp(r'\s+'), ' ')} ';
  RegExp ci(String p) => RegExp(p, caseSensitive: false);
  const d = '[0-9০-৯]';
  final drop = <RegExp>[
    // "remind me" phrases
    ci(r'\b(mone koriye dio|mone koriye dao|mone koriye diyo|mone koro|remind me( to)?|reminder|alarm dao)\b'),
    // "… remind koro" / "রিমাইন্ড করো": the title kept these words before v1.5.
    ci(r'\bremind (koro|korio|koriyo|kore dio|kore diyo|kore dao|kore diben|korben|dio|diyo|dao|den)\b'),
    ci(r'রিমাইন্ড (করো|করিও|করে দিও|করে দাও|করে দিবেন|দিও|দাও)'),
    ci(r'মনে করিয়ে দিও|মনে করিয়ে দাও|মনে করিয়ে দিবে|মনে করিয়ে দিয়ো|মনে কর(ো|িও)?'),
    // relative times
    ci('\\b(in )?$d+ ?(minute|minutes|min|mins|ghonta|hour|hours)( pore| por| later)?\\b'),
    ci('$d+ ?(মিনিট|ঘণ্টা) ?(পরে|পর)?'),
    ci(r'\b(in )?(adha|half an?) (ghonta|hour)( pore)?\b|আধা ঘণ্টা (পরে|পর)?'),
    // days and dates (v1.9.2)
    if (intent == 'create_reminder' || intent == 'create_task') ...[
      for (final p in dateWordPatterns) ci(p),
      ci('\\b(at|by|around|about|before|after) $d{1,2}([:.]$d{2})?(?! ?(taka|tk|minute|min|hour|$d))\\b(?!\\s*(am|pm|tay|baje))'),
      ci('$d{1,2}([:.]$d{2})?(?= (in the (morning|afternoon|evening)|at night))'),
      ci(r'\b(in the (morning|afternoon|evening)|at night|this (morning|afternoon|evening))\b'),
      ci(r"\b(please|plz|amake|amk|(don.?t|do not|never) forget to)\b|(আমাকে|প্লিজ)(?![ঀ-৿])"),
    ],
    // clock times
    ci('\\b(at )?$d{1,2}([:.]$d{2})? ?(tay|tai|tar(?!ikh)|ta(?!ka|rikh)|am|pm|baje|o.?clock)\\b( e(?![a-z])| dike)?'),
    ci('$d{1,2}([:.]$d{2})? ?(টায়|টায়|টার|টা(?!কা)|বাজে)'),
    // day parts and dates
    ci(r'\b(aaj|aj|ajke|aajke|today|tonight|kal|kalke|tomorrow|porshu|gotokal|yesterday|sokal|shokal|bikal|bikel|dupur|rate|rat|shondha|sondha|bhor|morning|evening|afternoon|night)\b( e(?![a-z]))?'),
    ci(r'(আজকে|আজ|আগামীকাল|গতকাল|পরশু|কাল|সকালে|সকাল|বিকালে|বিকাল|বিকেলে|দুপুরে|দুপুর|রাতে|রাত|সন্ধ্যায়|সন্ধ্যা|ভোরে)(?![ঀ-৿])'),
  ];
  if (intent == 'add_income') {
    drop.addAll([
      ci(r'\b(pelam|paisi|peyechi|pailam|received|got|credited|came in|holo|hoise|hoyeche)\b'),
      ci(r'(পেলাম|পেয়েছি|পেয়েছি|পাইছি|হলো|হয়েছে|হয়েছে)(?![ঀ-৿])'),
    ]);
  }
  if (intent == 'add_expense' || intent == 'add_income' || intent == 'add_receivable' || intent == 'add_payable' || intent == 'settle_ledger' || intent == 'add_ledger') {
    drop.addAll([
      ci('(৳ ?)?$d+(\\.$d+)? ?(k|hajar|hazar|lakh|হাজার|লাখ)? ?(taka|tk|টাকা|/-)?'),
      ci(r'\b(khoroch|kharach|holo|hoise|hoyeche|korlam|dilam|disi|kinlam|kinsi|spent|spend|on|for|e)\b'),
      ci(r'(খরচ|হলো|হয়েছে|করলাম|দিলাম|কিনলাম)(?![ঀ-৿])'),
    ]);
  }
  for (final re in drop) {
    t = t.replaceAll(re, ' ');
  }
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  // Leftover particles at the edges ("e", "te", "-").
  t = t.replaceAll(RegExp(r'^(e|te|ke|-|,)\s+|\s+(e|te|-|,)$', caseSensitive: false), '').trim();
  if (intent == 'create_reminder' || intent == 'create_task') {
    t = t.replaceAll(RegExp(r'^[\s,.!?।-]+|[\s,.!?।-]+$'), '').replaceFirst(RegExp(r'^to (?=[a-z])', caseSensitive: false), '');
    // "Remind me tomorrow at 8": of what? Left empty, so Bolo asks.
    if (intent == 'create_reminder' && RegExp(r'^(to|for|about|on|at|and|me|it|this|that|kotha|er kotha|কথা|এর কথা)?$', caseSensitive: false).hasMatch(t)) return '';
  }
  if (t.isEmpty) t = raw.trim();
  return t.length > 80 ? t.substring(0, 80) : t;
}

// ---------- income (Finance v2) ----------

/// Money received: an income word, and no word for paying it out
/// ("bua ke 2500 taka beton dilam" is an expense; "income tax" too).
bool _isIncome(String text) {
  bool has(String p) => RegExp(p).hasMatch(text);
  final incomeWord = has(
    r'salary|(^|[^a-z])(beton|betan|bonus|income|inkam|aay|aai|commission|salami|bikri|sales?|sold|earned|earn|kamai|credited|tuition|tution|tutoring|gift|upohar|clients?|customers?)([^a-z]|$)|freelanc'
    r'|বেতন|মাইনে|ইনকাম|(?<![ঀ-৿])আয়(?![ঀ-৿])|বোনাস|কমিশন|ফ্রিল্যান্স|টিউশন|টিউশনি|সালামি|বিক্রি|কামাই|উপহার|ক্লায়েন্ট|কাস্টমার',
  );
  if (!incomeWord) return false;
  final paidOut = has(
    r'(^|[^a-z])(dilam|disi|diyechi|dichi|paid|pay|paying|khoroch|kharach|spent|spend|kinlam|tax)([^a-z]|$)|দিলাম|দিয়েছি|দিয়েছি|দিছি|খরচ|কিনলাম|ট্যাক্স|কর বাবদ',
  );
  return !paidOut;
}

String _incomeCategory(String text) {
  bool has(String p) => RegExp(p).hasMatch(text);
  if (has(r'salary|beton|betan|bonus|বেতন|মাইনে|বোনাস')) return 'salary';
  if (has(r'freelanc|client|fiverr|upwork|tuition|tution|tutoring|ফ্রিল্যান্স|ক্লায়েন্ট|টিউশন')) return 'freelance';
  if (has(r'bikri|sale|sold|dokan|business|bebsa|biznes|বিক্রি|দোকান|ব্যবসা')) return 'business';
  if (has(r'salami|gift|upohar|সালামি|উপহার')) return 'gift';
  return 'other';
}

// ---------- assistant actions ----------

const _callPattern =
    r'(^|[^a-z])(call|kol|phone|fon|ring)\s*(koro|kor|dao|de|din|diye|daw|kore|dite|lagao)([^a-z]|$)|(^|[^a-z])call\s+[a-z0-9+]|(ফোন|কল)\s*(দাও|করো|কর|দিন|দে|লাগাও)';
const _playPattern =
    r'(gaan|gan|song|songs|music|গান|মিউজিক).{0,40}(bajao|chalao|shunao|play|charo|শোনাও|বাজাও|চালাও|ছাড়ো|ছাড়)|(^|[^a-z])play\s+\S';
const _openPattern = r'(^|[^a-z])(open|kholo|khulo|launch)([^a-z]|$)|খোলো|খুলো|খুলুন|চালু করো';

/// Who to call: "rahim ke call koro" -> Rahim, "call mom" -> Mom,
/// "মাকে ফোন দাও" -> মা, "01712345678 e call koro" -> the number.
String? _callee(String raw, String text) {
  final number = RegExp(r'(\+?\d[\d\s-]{5,}\d)').firstMatch(text);
  if (number != null) return number.group(1)!.replaceAll(RegExp(r'[\s-]'), '');
  final latin = [
    RegExp(r'([a-z]+(?:\s[a-z]+)?)\s+(?:ke|k|re)\s+(?:ekta\s+|akta\s+)?(?:call|kol|phone|fon|ring)'),
    // "ammake ekta phone dao": "ke" written onto the name.
    RegExp(r'(?:^|\s)([a-z]{3,}?)(?:ke|k)\s+(?:ekta\s+|akta\s+)?(?:call|kol|phone|fon|ring)'),
    RegExp(r'(?:call|ring|phone)\s+(?:to\s+)?([a-z]+(?:\s[a-z]+)?)'),
  ];
  const notNames = {
    'koro', 'kor', 'dao', 'de', 'din', 'diye', 'daw', 'kore', 'dite', 'lagao', 'me', 'please', 'now', 'ekhon', 'ekta', 'akta',
    // "amake", "tomake", "apnake": me / you, not a name
    'ama', 'toma', 'apna', 'tader', 'ta', 'o',
  };
  for (final re in latin) {
    final m = re.firstMatch(text);
    final name = m?.group(1)?.split(' ').where((w) => !notNames.contains(w)).join(' ');
    if (name != null && name.isNotEmpty) {
      return name.split(' ').map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
    }
  }
  final bn = RegExp(r'([ঀ-৿]{2,}?)(?:কে|রে)\s*(?:ফোন|কল)').firstMatch(raw);
  return bn?.group(1);
}

/// "arijit singh er gaan bajao" -> "arijit singh"; "play shape of you" -> "shape of you".
String _mediaQuery(String raw) {
  var t = ' ${raw.trim()} ';
  for (final p in [
    r'\b(please|plz|ekta|akta|kichu|ektu)\b',
    r'\b(gaan|gan|song|songs|music)\b',
    r'\b(bajao|chalao|shunao|play|charo|koro|kore|dao|ta|er|r)\b',
    r'(একটা|কিছু|একটু|গান|মিউজিক|বাজাও|চালাও|শোনাও|ছাড়ো|করো|দাও)(?![ঀ-৿])',
    r'(?<=[ঀ-৿])(এর|র|টা)(?![ঀ-৿])',
  ]) {
    t = t.replaceAll(RegExp(p, caseSensitive: false), ' ');
  }
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// "youtube kholo" -> "youtube"; "open whatsapp" -> "whatsapp".
String _appName(String raw) {
  var t = ' ${raw.trim()} ';
  for (final p in [
    r'\b(open|kholo|khulo|launch|chalu|koro|app|apps|ta|please)\b',
    r'(খোলো|খুলো|খুলুন|চালু|করো|অ্যাপ|অ্যাপটা)(?![ঀ-৿])',
  ]) {
    t = t.replaceAll(RegExp(p, caseSensitive: false), ' ');
  }
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// 'bn' (Bangla script), 'mixed' (Banglish) or 'en'.
String _language(String raw, String text) =>
    RegExp(r'[ঀ-৿]').hasMatch(raw) ? 'bn' : (RegExp(r'[a-z]').hasMatch(text) && !_looksBanglish(text) ? 'en' : 'mixed');

/// The language Bolo should answer in: 'en' for English, otherwise 'bn'
/// (Bangla script and Banglish both get a Bangla reply).
String replyLanguage(String raw) {
  final text = toAsciiDigits(raw).toLowerCase();
  return _language(raw, text) == 'en' ? 'en' : 'bn';
}

/// True when the text names a clock time ("8 tay", "৮টায়", "7:30 pm", "6 am").
bool mentionsClockTime(String raw) => bareClock.hasMatch(toAsciiDigits(raw).toLowerCase()) || RegExp(
      r'(?<![\d.])(\d{1,2})(?:[:.](\d{2}))?\s*(?:tay|tai|tar(?!ikh)|ta(?!ka|rikh)|টায়|টায়|টার|টা(?!কা)|am(?![a-z])|pm(?![a-z])|baje|বাজে|o.?clock)',
    ).hasMatch(toAsciiDigits(raw).toLowerCase());

/// "10 minute pore" / "in 2 hours" / "১০ মিনিট পরে" / "adha ghonta pore" -> minutes.
int? relativeMinutes(String text) {
  if (RegExp(r'(adha|half an?) (ghonta|hour)|আধা ঘণ্টা').hasMatch(text)) return 30;
  final m = RegExp(r'(in\s+)?(\d{1,3})\s*(minutes|minute|mins|min|মিনিট|ghonta|hours|hour|hrs|hr|ঘণ্টা)\s*(pore|por|later|পরে|পর)?')
      .firstMatch(text);
  if (m == null || (m.group(1) == null && m.group(4) == null)) return null;
  final n = int.parse(m.group(2)!);
  final minutes = RegExp(r'ghonta|hour|hr|ঘণ্টা').hasMatch(m.group(3)!) ? n * 60 : n;
  return minutes > 0 && minutes <= 7 * 24 * 60 ? minutes : null;
}

bool _looksBanglish(String text) => RegExp(
      r'(^|[^a-z])(ami|amar|amake|taka|kal|aaj|ajke|hobe|korte|dite|khoroch|kinlam|dilam|pabo|mone|koriye|dio|ta|tay|ke|er|kache|sokal|bikal|rat'
      r'|koro|kor|dao|daw|kholo|khulo|jalao|nibhao|barao|komao|bajao|chalao|thamao|shunao|bolo|lekho|likho|pathao|koto|koyta|baje|ache|ase|baki|hocche|kivabe|jabo|tolo|ekta|akta|bondho|chalu|tumi|kemon|ki|e|te'
      r'|dhonnobad|dhonyobad|dhonnyobad|donnobad|khobor|acho|achen|bhalo|valo|achi|accha|achha|thik|assalamu|alaikum|assalamualaikum|salam|apni|tomar|apnar|nam|naam|paro|shuvo|subho|allah|hafez|khoda|gula|gulo|guli|pore|poro|porho|shonao|sunao|dekhao|dekhaw|dise|disilo|dicchilo|diyechilo|korechilo|aschhe|asche|esheche|eseche|nao|niye|jao|kothay|kothai|kar|kara|ei|oi|shob|sob|notun|shesh|ekhon|akhon|koi'
      // v1.5: routines, find my phone, typing ("ghumate jacchi", "class e dhukchi", "porte boshchi").
      r'|jacchi|jachchi|jassi|ghumate|ghumabo|ghumai|dhukchi|dhuklam|uthlam|uthechi|sesh|boshchi|bosbo|porte|likhe|pacchi|khuje|bisleshon|jomi|vori|bhori)([^a-z]|$)',
    ).hasMatch(text);
