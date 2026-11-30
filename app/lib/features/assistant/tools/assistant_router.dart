import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../command/on_device_parser.dart';
import 'tool_catalog.dart';
import 'tool_types.dart';

/// The offline, deterministic part of Bolo's "brain".
///
/// [routeCommand] recognises phone actions in Bangla, Banglish and English
/// and returns a [ToolCall] (possibly with missing details, which the
/// conversation then asks for). It returns null for everything else:
/// records (expenses, reminders, tasks…) keep going through the AI / the
/// on-device record parser exactly as before.
///
/// Order matters: specific patterns are checked before generic ones (an
/// "alarm" before a reminder, "camera kholo" before "open app", "gaan
/// thamao" before "play").
ToolCall? routeCommand(String raw, DateTime now) {
  final clean = normalizeBangla(raw).trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) return null;
  final t = toAsciiDigits(clean).toLowerCase();
  final lang = replyLanguage(clean);
  bool has(String pattern) => RegExp(pattern).hasMatch(t);
  ToolCall tool(String id, [Map<String, Object?> args = const {}]) => ToolCall(id, args, lang: lang, transcript: clean);

  // ---- never: money transfers, passwords, OTPs (Level 3) ----
  if (_isSensitive(t)) return tool(Tools.sensitiveRequest);

  // ---- memory: "whenever I say Mom, I mean this contact" ----
  final alias = _aliasToRemember(t);
  if (alias != null) return tool(Tools.rememberContact, {'alias': alias});

  // ---- alarm / timer (before reminders: "alarm" used to mean a reminder) ----
  if (has(r'alarm|এলার্ম|অ্যালার্ম|অ্যালার্ম|এ্যালার্ম|এলাম দাও')) {
    final alarm = _alarm(clean, t, now);
    if (alarm != null) return tool(Tools.setAlarm, {...alarm, 'label': 'Bolo'});
    // A date further away than the next HH:MM, or a repeating alarm: the
    // Clock intent can't express it, so it becomes a Bolo reminder instead.
    return null;
  }
  if (has(r'timer|টাইমার|count ?down')) {
    return tool(Tools.setTimer, {'seconds': durationSeconds(t)});
  }

  // Reminders, tasks and money stay with the record parser.
  if (has(r'remind|reminder|mone kor|mone koriye|মনে কর|মনে করি|যেন ভুলে না|ভুলে না যাই')) return null;

  // ---- media buttons (before "play") ----
  final media = _mediaAction(t);
  if (media != null) return tool(Tools.mediaControl, {'action': media});

  // ---- flashlight ----
  if (has(r'torch|টর্চ|flash ?light|ফ্ল্যাশ ?লাইট|ফ্লাশ ?লাইট|(^|[^a-z])flash([^a-z]|$)|ফ্ল্যাশ|ফ্লাশ|(^|[^a-z])(light|bati)([^a-z]|$)|লাইট|বাতি') &&
      !has(r'brightness|ব্রাইটনেস|screen|স্ক্রিন|display')) {
    final off = has(r'(^|[^a-z])(off|bondho|bondo|nibhao|nevao|nivao|nibao)([^a-z]|$)|turn off|switch off|নিভাও|নেভাও|নিভিয়ে|বন্ধ|অফ');
    final on = has(r'(^|[^a-z])(on|jalao|jalaw|jwalao|jalo|chalu|dao|lagao)([^a-z]|$)|turn on|switch on|জ্বালাও|জ্বালো|জ্বালিয়ে|চালু|অন|দাও');
    if (off || on) return tool(Tools.flashlight, {'on': !off});
  }

  // ---- ringer mode ----
  if (has(r'silent|সাইলেন্ট|vibrat|ভাইব্রেট|ভাইব্রেশন|(ring|normal|general|sound) mode|রিং মোড|নরমাল মোড')) {
    if (has(r'(silent|সাইলেন্ট).{0,15}(off|bondho|বন্ধ|theke|থেকে|tule|তুলে|hatao|সরাও)|(ring|normal|general|sound) mode|রিং মোড|নরমাল মোড|unsilent')) {
      return tool(Tools.ringerMode, {'mode': 'normal'});
    }
    if (has(r'vibrat|ভাইব্রেট|ভাইব্রেশন')) return tool(Tools.ringerMode, {'mode': 'vibrate'});
    return tool(Tools.ringerMode, {'mode': 'silent'});
  }

  // ---- volume ----
  if (has(r'volume|bhalium|valium|ভলিউম|ভল্যুম|(^|[^a-z])(sound|awaj|awaz|shobdo)([^a-z]|$)|সাউন্ড|আওয়াজ|আওয়াজ|শব্দ')) {
    final pct = RegExp(r'(\d{1,3})\s*(%|percent|parsent|পার্সেন্ট|শতাংশ)?').firstMatch(t);
    if (has(r'unmute|আনমিউট')) return tool(Tools.volume, {'action': 'unmute'});
    if (has(r'mute|মিউট|(^|[^a-z])(off|bondho|bondo)([^a-z]|$)|বন্ধ|অফ')) return tool(Tools.volume, {'action': 'mute'});
    if (has(r'(^|[^a-z])(full|max|maximum|purata)([^a-z]|$)|ফুল|সবচেয়ে বেশি|পুরো')) return tool(Tools.volume, {'action': 'max'});
    if (pct != null && int.parse(pct.group(1)!) <= 100) {
      return tool(Tools.volume, {'action': 'set', 'percent': int.parse(pct.group(1)!)});
    }
    if (has(r'barao|baraw|bariye|baran|baro|(^|[^a-z])up([^a-z]|$)|increase|raise|louder|joure|jore|বাড়াও|বাড়াও|বাড়িয়ে|বাড়িয়ে|বাড়া|জোরে')) {
      return tool(Tools.volume, {'action': 'up'});
    }
    if (has(r'komao|kamao|komiye|(^|[^a-z])kom([^a-z]|$)|down|decrease|lower|quieter|aste|asthe|কমাও|কমিয়ে|আস্তে')) {
      return tool(Tools.volume, {'action': 'down'});
    }
  }

  // ---- questions about the phone ----
  if (has(r'battery|batari|ব্যাটারি|ব্যাটারী|(^|[^a-z])(charge|charj)([^a-z]|$)|চার্জ') &&
      has(r'koto|কত|kmn|level|percent|how much|status|ache|ase|আছে|baki|বাকি|left|hocche|hoche|হচ্ছে|charging|is my|কেমন|ki obostha')) {
    return tool(Tools.deviceStatus, {'what': 'battery'});
  }
  if (has(r'storage|স্টোরেজ|(^|[^a-z])(space|jayga|jaiga|memory)([^a-z]|$)|জায়গা|জায়গা|মেমোরি') &&
      has(r'koto|কত|free|baki|বাকি|left|available|ache|ase|আছে|khali|খালি|how much')) {
    return tool(Tools.deviceStatus, {'what': 'storage'});
  }
  if (has(r'(koyta|koita|kotay|kota) baje|কয়টা বাজে|কয়টা বাজে|কটা বাজে|what time|time koto|somoy koto|সময় কত|এখন কয়টা')) {
    return tool(Tools.timeDate, {'what': 'time'});
  }
  if (has(r'tarikh|তারিখ|what(.s| is) (the |today.?s )?date|which date|today.?s date')) {
    return tool(Tools.timeDate, {'what': 'date'});
  }
  if (has(r'(aj|aaj|ajke|আজ|আজকে|today).{0,12}(ki|kon|কী|কি|কোন|what) ?(bar|বার|day)|what day')) {
    return tool(Tools.timeDate, {'what': 'day'});
  }
  final expr = calcExpression(t);
  if (expr != null) return tool(Tools.calculate, {'expression': expr});

  // ---- settings (Android 10+ apps can't toggle these; Bolo opens them) ----
  final target = _settingsTarget(t);
  if (target != null) {
    final state = has(r'(^|[^a-z])(off|bondho|bondo|disable)([^a-z]|$)|turn off|বন্ধ|অফ')
        ? 'off'
        : has(r'(^|[^a-z])(on|chalu|enable|connect)([^a-z]|$)|turn on|চালু|অন|কানেক্ট')
            ? 'on'
            : null;
    return tool(Tools.openSettings, {'target': target, 'state': ?state});
  }

  // ---- camera ----
  if (has(r'camera|ক্যামেরা|ক্যামেরা') && has(r'kholo|khulo|open|chalu|খোলো|খুলো|চালু|অন') ||
      has(r'(chobi|chhobi|ছবি|photo|picture|selfie|সেলফি).{0,15}(tolo|tulo|tule|তোলো|তুলো|তুলে|take|nao|নাও|uthao)|take a (photo|picture|selfie)')) {
    return tool(Tools.openCamera, {'video': false});
  }
  if (has(r'(video|ভিডিও).{0,10}(record|রেকর্ড|koro|করো)') && !has(r'gaan|song|গান|play|chalao|চালাও|youtube')) {
    return tool(Tools.openCamera, {'video': true});
  }

  // ---- directions ----
  if (has(r'navigat|direction|rasta|রাস্তা|niye (jao|cholo|chalo)|নিয়ে চলো|নিয়ে যাও|kivabe jabo|kibhabe jabo|kemne jabo|কিভাবে যাব|কীভাবে যাব|কেমনে যাব|how (do i|to|can i) (get|go) to|take me to|map e |ম্যাপে|on the map')) {
    return tool(Tools.navigate, {'query': _strip(clean, _navigateWords)});
  }

  // ---- email (before messages: "mail" vs "message") ----
  final opening = has(_openWords);
  if (has(r'(^|[^a-z])(email|e-mail|mail|gmail)([^a-z]|$)|ইমেইল|ইমেল|ই-মেইল|মেইল|জিমেইল') &&
      !opening &&
      has(r'lekho|likho|lekh|likhe|pathao|send|write|draft|compose|koro|dao|লিখে|লিখো|লেখো|লিখ|পাঠাও|দাও|করো|^(email|mail)\s')) {
    return tool(Tools.sendEmail, {'recipient': recipientIn(clean), 'about': _emailAbout(clean)});
  }

  // ---- messages (WhatsApp / SMS) ----
  final whatsapp = has(r'whats ?app|watsapp|হোয়াটসঅ্যাপ|হোয়াটসঅ্যাপ|হোয়াটস অ্যাপ|হোয়াটসঅ্যাপ');
  final sms = has(r'(^|[^a-z])sms([^a-z]|$)|এসএমএস');
  final messageWord = has(r'(^|[^a-z])(message|msg|massage|text|sms)([^a-z]|$)|মেসেজ|ম্যাসেজ|মেসেজে|এসএমএস|টেক্সট');
  final tellThat = has(r'(ke|k)\s+(bolo|janao|janiye dao)\s+(je|j)\s|কে\s*(বলো|জানাও|জানিয়ে দাও)\s*যে|^tell [a-z]+ (that|to)');
  if (tellThat ||
      (messageWord || whatsapp) &&
          has(r'(^|[^a-z])(dao|daw|pathao|patha|koro|send|lekho|likho|dite)([^a-z]|$)|দাও|দিন|পাঠাও|করো|লেখো|লিখে|^(send|text|message|whatsapp)\s|^(send|write) (a |an )?(message|text|whatsapp|sms)')) {
    return tool(Tools.sendMessage, {
      'person': recipientIn(clean),
      'text': _messageText(clean),
      'channel': whatsapp ? 'whatsapp' : (sms ? 'sms' : null),
    });
  }

  // ---- save a contact ----
  final number = RegExp(r'(\+?\d[\d\s-]{6,}\d)').firstMatch(t);
  if (number != null && has(r'(contact|কন্টাক্ট|কনট্যাক্ট|number|nombor|nambar|নম্বর|নাম্বার).{0,30}(save|সেভ|add|rakho|রাখো|যোগ)|(save|সেভ) .{0,20}(as|নামে|name e)|(add|save|সেভ).{0,40}(contact|কন্টাক্ট)')) {
    return tool(Tools.saveContact, {
      'phone': number.group(1)!.replaceAll(RegExp(r'[\s-]'), ''),
      'name': _contactName(clean),
    });
  }

  // ---- web search ----
  if (has(r'(^|[^a-z])(search|google|khojo|khujo|khuje|look up)([^a-z]|$)|সার্চ|গুগল|খোঁজো|খুঁজে|খোঁজ|weather|আবহাওয়া|আবহাওয়া|abhawa|wikipedia')) {
    var q = _strip(clean, _searchWords);
    if (has(r'weather|আবহাওয়া|আবহাওয়া|abhawa') && !RegExp('weather|আবহাওয়া|আবহাওয়া|abhawa', caseSensitive: false).hasMatch(q)) {
      q = 'weather $q'.trim();
    }
    return tool(Tools.webSearch, {'query': q});
  }

  // ---- call / play / open: the existing on-device patterns ----
  final p = parseOnDevice(clean, now);
  final youtube = has(r'youtube|ইউটিউব');
  if (p['intent'] == 'unknown' && !opening && has(r'(^|[^a-z])(bajao|chalao|shunao|play koro)\s*$|(বাজাও|চালাও|শোনাও|চালিয়ে দাও)\s*$')) {
    final q = _strip(clean, const [
      r'(^|\s)(bajao|chalao|shunao|play|koro|youtube|e|te|ekta|kichu)(?=\s|$)',
      r'(বাজাও|চালাও|শোনাও|চালিয়ে|দাও|ইউটিউবে|ইউটিউব|একটা|কিছু)(?![ঀ-৿])',
    ]);
    return tool(Tools.playMedia, {'query': q, 'where': youtube ? 'youtube' : null});
  }
  final music = has(r'gaan|(^|[^a-z])gan([^a-z]|$)|song|music|গান|মিউজিক');
  switch (p['intent']) {
    case 'call_contact':
      var person = (p['person'] as String?)?.replaceFirst(RegExp(r'^(my|amar)\s+', caseSensitive: false), '');
      // "রহিম ভাইকে কল করো": keep both words of a Bangla name.
      final bn = RegExp(r'[ঀ-৿]').hasMatch(clean) ? recipientIn(clean) : null;
      if (person != null && bn != null && bn.endsWith(person)) person = bn;
      return tool(Tools.call, {'person': person});
    case 'play_media' when opening && !music:
      // "play store kholo" opens the Play Store, it doesn't play music.
      return tool(Tools.openApp, {'name': _strip(clean, const [_openWords])});
    case 'play_media':
      return tool(Tools.playMedia, {'query': p['title'], 'where': youtube ? 'youtube' : null});
    case 'open_app':
      final name = p['title'] as String?;
      return tool(Tools.openApp, {'name': name});
  }
  return null;
}

const _openWords = r'(^|[^a-z])(open|kholo|khulo|launch)([^a-z]|$)|খোলো|খুলো|খুলুন';

/// Uses the user's answer to a question ("কী লিখব?") to fill [slot].
/// Returns the call unchanged if the answer didn't contain the detail.
ToolCall fillSlot(ToolCall call, String slot, String answer, DateTime now) {
  final a = normalizeBangla(answer).trim();
  if (a.isEmpty) return call;
  final t = toAsciiDigits(a).toLowerCase();
  switch ((call.id, slot)) {
    case (Tools.setAlarm, _):
      final at = _alarm('alarm $a', 'alarm $t', now, ignoreDate: true);
      if (at == null) return call;
      return call.withArg('hour', at['hour']).withArg('minute', at['minute']);
    case (Tools.setTimer, 'seconds'):
      final s = durationSeconds(t);
      return s == null ? call : call.withArg('seconds', s);
    case (Tools.sendMessage, 'channel'):
      if (RegExp(r'whats ?app|watsapp|হোয়াটস|হোয়াটস').hasMatch(t)) return call.withArg('channel', 'whatsapp');
      if (RegExp(r'sms|এসএমএস|message|মেসেজ|text|টেক্সট|normal|নরমাল').hasMatch(t)) return call.withArg('channel', 'sms');
      return call;
    case (_, 'person' || 'recipient'):
      return call.withArg(slot, recipientIn(a) ?? _strip(a, const [r'(^|\s)(amar|my|আমার)(?=\s|$)']));
    case (Tools.saveContact, 'phone'):
      final n = RegExp(r'(\+?\d[\d\s-]{6,}\d)').firstMatch(t);
      return n == null ? call : call.withArg('phone', n.group(1)!.replaceAll(RegExp(r'[\s-]'), ''));
    case (Tools.calculate, _):
      final e = calcExpression(t, requireQuestion: false);
      return e == null ? call : call.withArg('expression', e);
    default:
      // Free text: the message, the email topic, a place, an app name…
      return call.withArg(slot, a.length > 1000 ? a.substring(0, 1000) : a);
  }
}

// ---------------------------------------------------------------------------

bool _isSensitive(String t) {
  final wallet = RegExp(r'bkash|bikash|nagad|(^|[^a-z])rocket([^a-z]|$)|upay|বিকাশ|নগদ|রকেট').hasMatch(t);
  final move = RegExp(r'(^|[^a-z])(pathao|patha|send|transfer|cash ?out|cashout)([^a-z]|$)|পাঠাও|পাঠান|ট্রান্সফার|ক্যাশ ?আউট').hasMatch(t);
  if (wallet && move) return true;
  if (RegExp(r'(send|transfer) (the |some )?money|(taka|টাকা)\s*(pathao|পাঠাও|পাঠিয়ে দাও|transfer|ট্রান্সফার)').hasMatch(t)) return true;
  if (RegExp(r'(password|পাসওয়ার্ড|পাসওয়ার্ড|passcode|(^|[^a-z])otp|ওটিপি|pin code|পিন কোড).{0,25}(change|bodlao|বদলাও|bolo|বলো|dao|দাও|share|পাঠাও|pathao|reset|tell|forward)').hasMatch(t)) {
    return true;
  }
  return RegExp(r'(change|reset|tell me|share|forward) (my |the )?(password|otp|pin)').hasMatch(t);
}

String? _aliasToRemember(String t) {
  final patterns = [
    RegExp(r'when(?:ever)? i say ([a-z][a-z ]{0,20}?),? i mean'),
    RegExp(r'remember (?:that )?([a-z][a-z ]{0,20}?) (?:is|means) '),
    RegExp(r'ami ([a-z]{2,20}) bolle .{0,40}(bujh|mane|means|dhorbe)'),
    RegExp(r'আমি ([ঀ-৿]{2,20}) বললে .{0,40}(বুঝ|মানে|ধরবে)'),
    RegExp(r'([ঀ-৿]{2,20}) মানে .{0,40}মনে রাখ'),
    RegExp(r'([a-z]{2,20}) mane .{0,40}mone rakh'),
  ];
  for (final re in patterns) {
    final m = re.firstMatch(t);
    final a = m?.group(1)?.trim();
    if (a != null && a.isNotEmpty) return a;
  }
  return null;
}

/// The next HH:MM for an alarm, or null when the Clock app can't express it.
Map<String, Object?>? _alarm(String clean, String t, DateTime now, {bool ignoreDate = false}) {
  if (RegExp(r'roj|রোজ|protidin|প্রতিদিন|every ?day|daily|protisoptah|প্রতি সপ্তাহে|every week|weekly').hasMatch(t)) {
    return null; // repeating: a Bolo reminder handles daily/weekly
  }
  final today = DhakaTime.toDhaka(now);
  final rel = relativeMinutes(t);
  int hour;
  int minute;
  if (rel != null) {
    final at = today.add(Duration(minutes: rel));
    if (at.difference(today).inHours >= 24) return null;
    return {'hour': at.hour, 'minute': at.minute};
  } else if (mentionsClockTime(clean)) {
    final p = parseOnDevice(clean, now);
    final hm = DhakaTime.parseHm(p['time'] as String?);
    if (hm == null) return {};
    hour = hm.hour;
    minute = hm.minute;
    if (p['ambiguity'] == 'am_pm') {
      // Alarms are usually for waking up: 4–11 means morning, 12–3 afternoon.
      final h12 = hour % 12 == 0 ? 12 : hour % 12;
      hour = (h12 >= 4 && h12 <= 11) ? h12 : (h12 == 12 ? 12 : h12 + 12);
    }
    if (!ignoreDate && RegExp(r'(^|[^a-z])(kal|kalke|tomorrow|porshu|aj|aaj|ajke|today|tonight)([^a-z]|$)|(?<![ঀ-৿])(আজ|কাল|আগামীকাল|পরশু)').hasMatch(t)) {
      // The Clock app rings at the NEXT hour:minute. Fine only if that is the day the user said.
      final date = p['date'] as String?;
      final wanted = DhakaTime.combine(date, '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}');
      var next = DhakaTime.at(today.year, today.month, today.day, hour, minute);
      if (!next.isAfter(today)) next = next.add(const Duration(days: 1));
      if (wanted == null || wanted.difference(next).inMinutes.abs() > 1) return null;
    }
  } else if (RegExp(r'(?<![\d.])(\d{1,2})[:.](\d{2})(?![\d])').firstMatch(t) case final m?) {
    // "5:30 e alarm": a clock time without "tay"/"am".
    final h = int.parse(m.group(1)!), mm = int.parse(m.group(2)!);
    if (h > 23 || mm > 59) return {};
    hour = h > 12 || h == 0 ? h : ((h >= 4 && h <= 11) ? h : (h == 12 ? 12 : h + 12));
    minute = mm;
  } else {
    return {}; // no time yet: the conversation asks "কয়টায়?"
  }
  return {'hour': hour, 'minute': minute};
}

/// "5 minute", "১০ মিনিট", "2 ghonta 30 min", "adha ghonta", "30 sec" -> seconds.
int? durationSeconds(String t) {
  if (RegExp(r'(adha|half an?) (ghonta|hour)|আধা ঘণ্টা|আধ ঘণ্টা').hasMatch(t)) return 1800;
  if (RegExp(r'(dedh|der) ghonta|দেড় ঘণ্টা|one and a half hours?').hasMatch(t)) return 5400;
  const num = r'(\d{1,4}|[a-zঀ-৿]+)';
  var total = 0;
  var found = false;
  for (final (unit, mult) in [
    (r'(?:hours?|hrs?|ghonta|ghonta|ঘণ্টা|ঘন্টা)', 3600),
    (r'(?:minutes?|mins?|minit|মিনিট)', 60),
    (r'(?:seconds?|secs?|sekend|second|সেকেন্ড)', 1),
  ]) {
    final m = RegExp('$num\\s*$unit').firstMatch(t);
    if (m == null) continue;
    final n = int.tryParse(m.group(1)!) ?? _wordNumbers[m.group(1)!];
    if (n == null) continue;
    total += n * mult;
    found = true;
  }
  return found && total > 0 && total <= 86400 ? total : null;
}

const _wordNumbers = <String, int>{
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
  'fifteen': 15, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50, 'sixty': 60, 'a': 1, 'an': 1,
  'ek': 1, 'dui': 2, 'tin': 3, 'char': 4, 'pach': 5, 'panch': 5, 'choy': 6, 'chhoy': 6, 'sat': 7, 'shat': 7,
  'at': 8, 'aat': 8, 'noy': 9, 'dosh': 10, 'dos': 10, 'ponero': 15, 'bish': 20, 'tirish': 30, 'trish': 30,
  'এক': 1, 'দুই': 2, 'তিন': 3, 'চার': 4, 'পাঁচ': 5, 'ছয়': 6, 'সাত': 7, 'আট': 8, 'নয়': 9,
  'দশ': 10, 'পনেরো': 15, 'পনের': 15, 'বিশ': 20, 'ত্রিশ': 30, 'চল্লিশ': 40, 'পঁয়তাল্লিশ': 45,
};

/// "25 gun 4 koto" -> "25*4"; "100 plus 200" -> "100+200"; "15% of 200" -> "15%200".
/// Needs a question word ("koto", "কত", "what is", "=") unless the operator is a word.
String? calcExpression(String t, {bool requireQuestion = true}) {
  final pct = RegExp(r'(\d+(?:\.\d+)?)\s*(?:%|percent|parsent|পার্সেন্ট|শতাংশ)\s*(?:of|er|এর)?\s*(\d+(?:\.\d+)?)').firstMatch(t);
  final pct2 = RegExp(r'(\d+(?:\.\d+)?)\s*(?:er|এর)\s*(\d+(?:\.\d+)?)\s*(?:%|percent|parsent|পার্সেন্ট|শতাংশ)').firstMatch(t);
  final question = RegExp(r'koto|কত|what(.s| is)|calculate|hisab koro|হিসাব করো|=|equals|how much is').hasMatch(t);
  if (pct != null && question) return '${pct.group(1)}%${pct.group(2)}';
  if (pct2 != null && question) return '${pct2.group(2)}%${pct2.group(1)}';
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*(\+|plus|jog|যোগ|-|minus|biyog|বিয়োগ|বিয়োগ|x|\*|×|gun|goon|গুণ|times|into|multiplied by|/|÷|bhag|ভাগ|divided by)\s*(\d+(?:\.\d+)?)').firstMatch(t);
  if (m == null) return null;
  final opWord = m.group(2)!;
  final wordOp = RegExp(r'[a-zঀ-৿]').hasMatch(opWord) && opWord != 'x';
  if (requireQuestion && !question && !wordOp) return null;
  final op = switch (opWord) {
    '+' || 'plus' || 'jog' || 'যোগ' => '+',
    '-' || 'minus' || 'biyog' || 'বিয়োগ' || 'বিয়োগ' => '-',
    '/' || '÷' || 'bhag' || 'ভাগ' || 'divided by' => '/',
    _ => '*',
  };
  return '${m.group(1)}$op${m.group(3)}';
}

/// Evaluates what [calcExpression] produced. Null for division by zero.
double? evaluateExpression(String expr) {
  final m = RegExp(r'^(\d+(?:\.\d+)?)([+\-*/%])(\d+(?:\.\d+)?)$').firstMatch(expr);
  if (m == null) return null;
  final a = double.parse(m.group(1)!);
  final b = double.parse(m.group(3)!);
  return switch (m.group(2)) {
    '+' => a + b,
    '-' => a - b,
    '*' => a * b,
    '/' => b == 0 ? null : a / b,
    '%' => a * b / 100,
    _ => null,
  };
}

String? _mediaAction(String t) {
  const media = r'(gaan|gan|song|music|track|gana|গান|মিউজিক|video|ভিডিও|youtube|ইউটিউব)';
  if (RegExp('$media.{0,20}(thamao|thamaw|bondho|bondo|stop|pause|থামাও|থামান|বন্ধ)|^(pause|pause it)\$|^(pause|stop)( the| this)? (music|song|video|gaan)').hasMatch(t)) {
    return 'pause';
  }
  if (RegExp('(next|porer|পরের|skip)\\s*$media|$media\\s*(skip|next)|^(next|skip)\$').hasMatch(t)) return 'next';
  if (RegExp('(previous|ager|আগের|last)\\s*$media|^previous\$').hasMatch(t)) return 'previous';
  if (RegExp('$media.{0,15}(abar|আবার)\\s*(chalao|চালাও|shuru|শুরু)|^(resume|continue)( music| the music| song)?\$|resume (the )?(music|song)').hasMatch(t)) {
    return 'play';
  }
  return null;
}

String? _settingsTarget(String t) {
  final verb = RegExp(r'(^|[^a-z])(on|off|chalu|bondho|bondo|kholo|khulo|open|setting|settings|turn|switch|enable|disable|connect)([^a-z]|$)|অন|অফ|চালু|বন্ধ|খোলো|খুলো|সেটিং|কানেক্ট').hasMatch(t);
  if (!verb) return null;
  const map = <String, String>{
    r'wi-?fi|wi fi|wifi|ওয়াইফাই|ওয়াইফাই|ওয়াই-ফাই|ওয়াই ফাই': 'wifi',
    r'bluetooth|blutooth|bluetuth|ব্লুটুথ|ব্লু টুথ': 'bluetooth',
    r'hotspot|hot spot|হটস্পট': 'hotspot',
    r'(mobile |cellular )?data(?! ?base)|ডাটা|ডেটা|(^|[^a-z])internet([^a-z]|$)|ইন্টারনেট': 'internet',
    r'brightness|ব্রাইটনেস|উজ্জ্বলতা|display|ডিসপ্লে': 'display',
    r'location|লোকেশন|(^|[^a-z])gps([^a-z]|$)|জিপিএস': 'location',
    r'airplane|aeroplane|aero plane|flight mode|বিমান মোড|এয়ারপ্লেন|ফ্লাইট মোড': 'airplane',
    r'do not disturb|(^|[^a-z])dnd([^a-z]|$)|ডু নট ডিস্টার্ব': 'dnd',
    r'battery saver|power sav|ব্যাটারি সেভার': 'battery_saver',
    r'(^|[^a-z])nfc([^a-z]|$)': 'nfc',
    r'default assistant|digital assistant|ডিফল্ট অ্যাসিস্ট্যান্ট': 'assistant',
    r'^(settings?|setting kholo|settings kholo|open settings)$|^সেটিংস( খোলো)?$': 'settings',
  };
  for (final e in map.entries) {
    if (RegExp(e.key).hasMatch(t)) return e.value;
  }
  return null;
}

const _navigateWords = [
  r'(^|\s)(navigate|navigation|directions?|to|the|how (do i|to|can i) (get|go)|take me|show( me)?|on the map|map e|google maps?|please)(?=\s|$)',
  r'(^|\s)(kivabe|kibhabe|kemne|kibabe|jabo|jaabo|rasta|dekhao|niye|jao|cholo|chalo|er|r|e)(?=\s|$)',
  r'(কিভাবে|কীভাবে|কেমনে|যাব|যাবো|রাস্তা|দেখাও|নিয়ে|চলো|যাও|ম্যাপে|ম্যাপ)(?![ঀ-৿])',
  r'(^|\s)(এর)(?=\s|$)',
  r'(?<=[ঀ-৿])(ের)(?=\s|$)',
];

const _searchWords = [
  r'(^|\s)(google|search|for|on|in|the|look up|please|koro|kore|dao|e|te|khojo|khujo|khuje|wikipedia)(?=\s|$)',
  r'(গুগলে|গুগল|সার্চ|করো|করে|দাও|খোঁজো|খুঁজে|খোঁজ)(?![ঀ-৿])',
];

String _strip(String raw, List<String> patterns) {
  var s = ' $raw ';
  for (final p in patterns) {
    s = s.replaceAll(RegExp(p, caseSensitive: false), ' ');
  }
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

const _notNames = {
  'ekta', 'akta', 'ek', 'amar', 'my', 'the', 'a', 'an', 'message', 'msg', 'text', 'sms', 'whatsapp', 'email', 'mail',
  'please', 'call', 'phone', 'e', 'te', 'ke', 'k', 'je', 'that', 'send', 'write', 'and', 'tell', 'ami',
  'dao', 'daw', 'de', 'din', 'dite', 'pathao', 'koro', 'kor', 'lekho', 'likho', 'kore', 'now', 'ekhon',
};

/// Who a message, email or call is for: "ammu ke…" -> ammu, "আম্মুকে…" -> আম্মু,
/// "to my professor" -> professor, "message rahim…" -> rahim.
String? recipientIn(String raw) {
  final t = toAsciiDigits(raw).toLowerCase().trim();
  final latin = [
    RegExp(r'(?:^|\s)((?:[a-z]+\s)?[a-z]+)\s+(?:ke|k|re)\s'),
    RegExp(r'(?:^|\s)(?:to|for)\s+(?:my\s+|the\s+)?([a-z]+(?:\s(?!that|saying|about|requesting|asking|because|on|via|in|by|using|je|and)[a-z]+)?)'),
    RegExp(r'^(?:send\s+)?(?:a\s+)?(?:message|text|whatsapp|sms|email|mail|tell)\s+(?:to\s+)?(?:my\s+)?([a-z]+)'),
  ];
  for (final re in latin) {
    final m = re.firstMatch(t);
    final name = m?.group(1)?.split(' ').where((w) => !_notNames.contains(w)).join(' ').trim();
    if (name != null && name.isNotEmpty) return name;
  }
  final bn = RegExp(r'((?:[ঀ-৿]+\s)?[ঀ-৿]+?)(?:কে|রে)(?=\s|$)').firstMatch(raw);
  final name = bn?.group(1)?.split(' ').where((w) => w != 'আমার' && w != 'একটা').join(' ').trim();
  return name == null || name.isEmpty ? null : name;
}

/// The message itself: what comes after "je"/"যে"/"that"/"saying"/":".
String? _messageText(String raw) {
  final m = RegExp(r'(?:^|\s)(?:je|j|ye|that|saying|bolo je|likho je)\s+(.+)$|(?:যে|:)\s*(.+)$', caseSensitive: false).firstMatch(raw.trim());
  final text = (m?.group(1) ?? m?.group(2))?.trim();
  return text == null || text.isEmpty ? null : text;
}

/// The topic of an email: after "je"/"যে"/"that"/"about", or the request itself.
String? _emailAbout(String raw) {
  final s = raw.trim();
  final keep = RegExp(r'\s((?:requesting|asking|regarding)\s.+)$', caseSensitive: false).firstMatch(s);
  if (keep != null) return keep.group(1)!.trim();
  final m = RegExp(r'(?:^|\s)(?:je|that|about|saying)\s+(.+)$|(?:যে|বিষয়ে|ব্যাপারে)\s*(.+)$', caseSensitive: false).firstMatch(s);
  final about = (m?.group(1) ?? m?.group(2))?.trim();
  return about == null || about.isEmpty ? null : about;
}

/// "rahim er number … save koro" -> Rahim; "save … as karim" -> Karim.
String? _contactName(String raw) {
  final t = toAsciiDigits(raw).trim();
  final m = RegExp(r'([A-Za-z]+(?:\s[A-Za-z]+)?)\s+(?:er|r)\s+(?:number|nombor|nambar)', caseSensitive: false).firstMatch(t) ??
      RegExp(r'\bas\s+([A-Za-z]+(?:\s[A-Za-z]+)?)', caseSensitive: false).firstMatch(t) ??
      RegExp(r'([ঀ-৿]+?)(?:এর|র)\s+(?:নম্বর|নাম্বার)').firstMatch(t) ??
      RegExp(r'([ঀ-৿]+)\s+নামে').firstMatch(t);
  final n = m?.group(1)?.trim();
  if (n == null || n.isEmpty) return null;
  return RegExp(r'^[a-z]').hasMatch(n) ? n[0].toUpperCase() + n.substring(1) : n;
}
