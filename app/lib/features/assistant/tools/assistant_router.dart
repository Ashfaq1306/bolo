import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../command/date_words.dart';
import '../../command/debt_direction.dart';
import '../../command/on_device_parser.dart';
import '../../shell/planned_requests.dart';
import '../online/wiki.dart';
import 'records_period.dart';
import 'records_query.dart';
import 'router_extras.dart';
import 'conversions.dart';
import 'router_phone.dart';
import 'router_v15.dart';
import 'router_v194.dart';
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
ToolCall? routeCommand(String raw, DateTime now, {bool split = true}) {
  final clean = normalizeBangla(raw).trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) return null;
  final t = toAsciiDigits(clean).toLowerCase();
  final lang = replyLanguage(clean);
  bool has(String pattern) => RegExp(pattern).hasMatch(t);
  ToolCall tool(String id, [Map<String, Object?> args = const {}]) => ToolCall(id, args, lang: lang, transcript: clean);

  // ---- never: money transfers, passwords, OTPs (Level 3) ----
  if (_isSensitive(t)) return tool(Tools.sensitiveRequest);

  // ---- "don't call Rahim", "cancel my reminder": never the opposite ----
  if (isNegatedAction(t)) return tool(Tools.chat, {'kind': 'action_negated'});
  if (isReminderRemoval(t)) return tool(Tools.chat, {'kind': 'reminder_off'});

  // ---- v1.5: several phone actions in one sentence ("torch jalao tarpor
  // volume barao"). Only when every part is a complete phone action on its own.
  if (split) {
    final steps = sequenceSteps(clean, now);
    if (steps != null) return tool(Tools.sequence, {'count': steps.length});
  }

  // ---- v1.5: numbers in words, unit conversions, find my phone, typing
  // into the app in front, backup, routines ----
  final words = numberWordsRequest(clean);
  if (words != null) return tool(Tools.numberWords, words);
  final conversion = conversionRequest(clean);
  if (conversion != null) return tool(Tools.convert, conversion);
  if (isFindPhoneRequest(clean)) return tool(Tools.findPhone);
  final typed = typeTextRequest(clean);
  if (typed != null) return tool(Tools.screenControl, {'action': 'type', 'text': typed});
  final backup = backupRequest(clean);
  if (backup != null) return tool(Tools.dataBackup, {'action': backup});
  final routine = isRoutineEnd(t) ? 'normal' : routineRequest(clean);
  if (routine != null) return tool(Tools.routine, {'name': routine});

  // ---- memory: "whenever I say Mom, I mean this contact" ----
  final alias = _aliasToRemember(t);
  if (alias != null) return tool(Tools.rememberContact, {'alias': alias});

  // ---- "good morning" / "brief me": the daily briefing ----
  if (isBriefingRequest(clean)) return tool(Tools.briefing);

  // ---- the user's name ("my name is Rafi", "আমার নাম কী") ----
  final name = userNameRequest(clean);
  if (name != null) return tool(Tools.userName, {'action': name.action, 'name': ?name.name});

  // ---- coin, dice, random number ----
  final fun = funRequest(clean);
  if (fun != null) return tool(Tools.fun, fun);

  // ---- phone access (v1.4): location, calendar, calls, notifications, SMS,
  // screen control, brightness. Before small talk ("screenshot nao").
  final phone = phoneRequest(clean);
  if (phone != null) return tool(phone.tool, phone.args);

  // ---- talking to Bolo: hello, how are you, who are you, thanks… ----
  final talk = smallTalkKind(clean);
  if (talk != null) return tool(Tools.chat, {'kind': talk});

  // ---- questions about the user's own records (answered from local data) ----
  final query = recordQuery(t);
  if (query != null) return tool(Tools.queryRecords, recordQueryArgs(query, t, now, category: spendingCategoryIn(t)));

  // ---- alarm / timer (before reminders: "alarm" used to mean a reminder) ----
  // "kal sokal 8 tay uthiye dio" / "wake me up at 6": an alarm.
  final wakeMe = has(r'uthiye (dio|diyo|dao|diben|deben)|jagiye (dio|diyo|dao|diben)|dheke (dio|diyo)|wake me|উঠিয়ে দিও|উঠিয়ে দিয়ো|জাগিয়ে দিও|জাগিয়ে দিয়ো|ডেকে দিও|ডেকে দিয়ো|ঘুম থেকে তুলে দিও');
  if (has(r'alarm|এলার্ম|অ্যালার্ম|অ্যালার্ম|এ্যালার্ম|এলাম দাও') || (wakeMe && mentionsClockTime(clean))) {
    // "alarm bondho koro" / "cancel my alarm": apps can't delete the Clock
    // app's alarms, so Bolo opens the alarm list.
    if (has(r'(^|[^a-z])(bondho|bondo|off|cancel|delete|remove|muche|mucho|baad|stop|dismiss|kete)([^a-z]|$)|বন্ধ|অফ|বাতিল|মুছে|মুছো|বাদ দাও|কেটে')) {
      return tool(Tools.showAlarms, {'reason': 'off'});
    }
    if (has(r'(^|[^a-z])(dekhao|show|list|koyta deya|koyta dewa)([^a-z]|$)|দেখাও|কয়টা দেওয়া|my alarms') && !mentionsClockTime(clean)) {
      return tool(Tools.showAlarms, {'reason': 'show'});
    }
    final alarm = _alarm(clean, t, now);
    if (alarm != null) return tool(Tools.setAlarm, {...alarm, 'label': 'Bolo'});
    // A date further away than the next HH:MM, or a repeating alarm: the
    // Clock intent can't express it, so it becomes a Bolo reminder instead.
    return null;
  }
  // Not when it is only mentioned: "text Rahim turn off the timer", "remind
  // me to stop the timer", "timer er awaj komao", "what is a timer".
  if (has(r'timer|টাইমার|count ?down') &&
      !has(r"^(send|text|message|whatsapp|tell|what is|what.s) |(^|[^a-z])(remind|message|sms|volume|awaj|sound)([^a-z]|$)|mone kor|মনে কর|মেসেজ|এসএমএস|ভলিউম|আওয়াজ|আওয়াজ")) {
    final what = timerRequest(t);
    if (what != null) return tool(Tools.timerControl, {'action': what, 'seconds': ?durationSeconds(t)});
    return tool(Tools.setTimer, {'seconds': durationSeconds(t)});
  }

  // "don't remind me": nothing is set, and Bolo says so (v1.9.2).
  if (isNegatedReminder(t)) return tool(Tools.chat, {'kind': 'reminder_negated'});

  // Reminders, tasks and money stay with the record parser.
  if (has(r'remind|reminder|mone kor|mone koriye|মনে কর|মনে করি|যেন ভুলে না|ভুলে না যাই')) return null;

  // ---- budgets and savings goals: open the screen (pre-filled) ----
  final money = budgetOrSavingsRequest(clean);
  if (money != null) return tool(money.tool, money.args);

  // ---- notes (Plan v2): "take a note: …", "show my notes" ----
  final note = noteRequest(clean);
  if (note != null) {
    return note.action == 'show' ? tool(Tools.showNotes) : tool(Tools.addNote, {'text': ?note.text});
  }

  // ---- weather (Open-Meteo, after the user allowed online answers) ----
  final weather = weatherRequest(clean);
  if (weather != null) return tool(Tools.weather, weather);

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
  if (isRingerBack(t)) return tool(Tools.ringerMode, {'mode': 'normal'});
  if (has(r'silent|সাইলেন্ট|vibrat|ভাইব্রেট|ভাইব্রেশন|(ring|normal|general|sound) mode|রিং মোড|নরমাল মোড')) {
    if (has(r'(silent|সাইলেন্ট).{0,15}(off|bondho|বন্ধ|theke|থেকে|tule|তুলে|hatao|সরাও)|(ring|normal|general|sound) mode|রিং মোড|নরমাল মোড|unsilent')) {
      return tool(Tools.ringerMode, {'mode': 'normal'});
    }
    if (has(r'vibrat|ভাইব্রেট|ভাইব্রেশন')) return tool(Tools.ringerMode, {'mode': 'vibrate'});
    return tool(Tools.ringerMode, {'mode': 'silent'});
  }

  // ---- volume ----
  final mute = muteRequest(t);
  if (mute != null) return tool(Tools.volume, {'action': mute});
  if (has(r'volume|bhalium|valium|ভলিউম|ভল্যুম|(^|[^a-z])(sound|awaj|awaz|shobdo)([^a-z]|$)|সাউন্ড|আওয়াজ|আওয়াজ|শব্দ')) {
    final pct = RegExp(r'(\d{1,3})\s*(%|percent|parsent|পার্সেন্ট|শতাংশ)?').firstMatch(t);
    if (has(r'unmute|আনমিউট')) return tool(Tools.volume, {'action': 'unmute'});
    if (has(r'mute|মিউট|(^|[^a-z])(off|bondho|bondo)([^a-z]|$)|বন্ধ|অফ')) return tool(Tools.volume, {'action': 'mute'});
    if (has(r'(^|[^a-z])(full|max|maximum|purata)([^a-z]|$)|ফুল|সবচেয়ে বেশি|পুরো')) return tool(Tools.volume, {'action': 'max'});
    if (pct != null && int.parse(pct.group(1)!) <= 100) {
      return tool(Tools.volume, {'action': 'set', 'percent': int.parse(pct.group(1)!)});
    }
    if (has(r'barao|baraw|bariye|barai|barhao|baran|baro|(^|[^a-z])up([^a-z]|$)|increase|raise|louder|joure|jore|বাড়াও|বাড়াও|বাড়িয়ে|বাড়িয়ে|বাড়া|জোরে')) {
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
  // "namaz er time koto", "train kokhon": questions about something else's
  // time go to the web, not the clock.
  final otherTime = has(r'namaz|namaj|নামাজ|nama?z|prayer|azan|ajan|আজান|iftar|ইফতার|sehri|seheri|সেহরি|train|ট্রেন|bus|বাস|flight|ফ্লাইট|match|ম্যাচ|khela|খেলা|exam|পরীক্ষা|office|অফিস|class|ক্লাস|sunrise|sunset|surjo|সূর্য');
  if (!otherTime && has(r'(koyta|koita|kotay|kota) baje|কয়টা বাজে|কয়টা বাজে|কটা বাজে|what time|what(.s| is) the time|time koto|somoy koto|সময় কত|এখন কয়টা')) {
    return tool(Tools.timeDate, {'what': 'time'});
  }
  if (isBanglaDateQuestion(clean)) return tool(Tools.timeDate, {'what': 'bangla_date'});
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
      has(r'(chobi|chhobi|ছবি|photo|picture|selfie|সেলফি).{0,15}(tolo|tulo|tule|tulbo|tulte|তোলো|তুলো|তুলে|তুলব|তুলবো|তুলতে|take|nao|নাও|uthao)|take a (photo|picture|selfie)')) {
    return tool(Tools.openCamera, {'video': false});
  }
  if (has(r'(video|ভিডিও).{0,10}(record|রেকর্ড|koro|করো)') && !has(r'gaan|song|গান|play|chalao|চালাও|youtube')) {
    return tool(Tools.openCamera, {'video': true});
  }

  // ---- directions ----
  if (!has(r'^(stop|end|cancel|exit) (the )?(navigat|direction)|(navigation|direction)s? (off|bondho|stop)') &&
      has(r'navigat|direction|rasta|রাস্তা|niye (jao|cholo|chalo)|নিয়ে চলো|নিয়ে যাও|kivabe jabo|kibhabe jabo|kemne jabo|কিভাবে যাব|কীভাবে যাব|কেমনে যাব|how (do i|to|can i) (get|go) to|take me to|(the )?way to |route to |map e |ম্যাপে|on the map')) {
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
  final tellThat = has(r'(ke|k)\s+((whatsapp|sms|message|msg|text) (e|a|te) )?(bolo|janao|janiye dao)\s+(je|j)\s|কে\s*((হোয়াটসঅ্যাপে|এসএমএসে|মেসেজে)\s*)?(বলো|জানাও|জানিয়ে দাও)\s*যে|^tell [a-z]+ (that|to)');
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
  if (has(r'(^|[^a-z])(search|google|khojo|khujo|khuje|look up)([^a-z]|$)|সার্চ|গুগল|খোঁজো|খুঁজে|খোঁজ|wikipedia')) {
    return tool(Tools.webSearch, {'query': _strip(clean, _searchWords)});
  }

  // ---- "who is …", "tell me about …", "… সম্পর্কে বলো": Wikipedia ----
  final topic = lookupTopic(clean);
  if (topic != null) return tool(Tools.lookup, {'topic': topic});

  // ---- "facebook e jao", "ইউটিউবে যাও": go to an app ----
  final goTo = RegExp(r'^(?:amake\s+)?([a-z][a-z ]{0,18}?)\s*(?:e|te|a)\s+(?:jao|jaw|dhuko|dhoko|niye jao)$').firstMatch(t) ??
      RegExp(r'^([ঀ-৿][ঀ-৿ ]{0,18}?)(?:ে|এ|তে)\s+(?:যাও|ঢোকো|নিয়ে যাও)$').firstMatch(clean);
  if (goTo != null && knownAppName(goTo.group(1)!.trim()) != null) {
    return tool(Tools.openApp, {'name': goTo.group(1)!.trim()});
  }

  // ---- "youtube e natok dekhao": show videos on YouTube ----
  if (has(r'youtube|ইউটিউব') && has(r'(^|[^a-z])(dekhao|dekhabo|dekhte chai|dekhi|show)([^a-z]|$)|দেখাও|দেখতে চাই')) {
    final q = _strip(clean, const [
      r'(^|\s)(youtube|e|te|dekhao|dekhabo|dekhte|chai|dekhi|show|me|on|ekta|kichu|amake)(?=\s|$)',
      r'(ইউটিউবে|ইউটিউব|দেখাও|দেখতে|চাই|একটা|কিছু|আমাকে)(?![ঀ-৿])',
    ]);
    return tool(Tools.playMedia, {'query': q, 'where': 'youtube'});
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
      var person = (p['person'] as String?)
          ?.replaceFirst(RegExp(r'^(my|amar)\s+', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s+(on|via|by)$', caseSensitive: false), '');
      // "রহিম ভাইকে কল করো": keep both words of a Bangla name.
      final bn = RegExp(r'[ঀ-৿]').hasMatch(clean) ? recipientIn(clean) : null;
      if (person != null && bn != null && bn.endsWith(person)) person = bn;
      return tool(Tools.call, {'person': person});
    case 'play_media' when opening && !music:
      // "play store kholo" opens the Play Store, it doesn't play music.
      return tool(Tools.openApp, {'name': _strip(clean, const [_openWords])});
    case 'play_media':
      var q = (p['title'] as String?) ?? '';
      if (youtube) {
        // "youtube e gaan chalao": "youtube e" is where, not what (it was
        // searched for as the song in v1.3 testing).
        q = _strip(q, const [r'(^|\s)(youtube|e|te|a|ekta|kichu)(?=\s|$)', r'(ইউটিউবে|ইউটিউব|একটা|কিছু)(?![ঀ-৿])']);
        if (q.isEmpty && music) q = lang == 'en' ? 'music' : 'bangla gaan';
      }
      return tool(Tools.playMedia, {'query': q, 'where': youtube ? 'youtube' : null});
    case 'open_app':
      final name = p['title'] as String?;
      return tool(Tools.openApp, {'name': name});
  }
  return null;
}

const _openWords = r'(^|[^a-z])(open|kholo|khulo|launch)([^a-z]|$)|খোলো|খুলো|খুলুন';

/// The phone actions in a sentence that holds several ("টর্চ জ্বালাও তারপর
/// ভলিউম কমাও", "set an alarm for 7 and turn off the torch"), or null.
///
/// Every part must be a complete action Bolo can do while staying on screen
/// ([sequenceTools]); one that opens another app ([sequenceLastTools]) may
/// only come last. Anything else ("ভাত আর ডাল ১২০ টাকা", "songs by Arijit
/// and Shreya") is not split and keeps its old meaning.
List<ToolCall>? sequenceSteps(String clean, DateTime now) {
  final parts = splitActions(clean);
  if (parts == null) return null;
  final steps = <ToolCall>[];
  for (var i = 0; i < parts.length; i++) {
    final call = routeCommand(parts[i], now, split: false);
    if (call == null) return null;
    final last = i == parts.length - 1;
    if (!sequenceTools.contains(call.id) && !(last && sequenceLastTools.contains(call.id))) return null;
    try {
      final valid = toolRegistry.validate(call);
      if (toolRegistry.missingArg(valid) != null) return null;
      steps.add(valid);
    } on ToolValidationError {
      return null;
    }
  }
  return steps;
}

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
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*(\+|plus|jog|joog|jog korle|যোগ|-|minus|biyog|bijog|বিয়োগ|বিয়োগ|x|\*|×|gun|goon|gun korle|গুণ|times|into|multiplied by|/|÷|bhag|vag|ভাগ|divided by)\s*(\d+(?:\.\d+)?)').firstMatch(t);
  if (m == null) return null;
  final opWord = m.group(2)!;
  final wordOp = RegExp(r'[a-zঀ-৿]').hasMatch(opWord) && opWord != 'x';
  if (requireQuestion && !question && !wordOp) return null;
  final op = switch (opWord) {
    '+' || 'plus' || 'jog' || 'joog' || 'jog korle' || 'যোগ' => '+',
    '-' || 'minus' || 'biyog' || 'bijog' || 'বিয়োগ' || 'বিয়োগ' => '-',
    '/' || '÷' || 'bhag' || 'vag' || 'ভাগ' || 'divided by' => '/',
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
  if (isMusicOff(t)) return 'pause';
  const media = r'(gaan|gan|song|music|track|gana|গান|মিউজিক|video|ভিডিও|youtube|ইউটিউব)';
  if (RegExp('$media.{0,20}(thamao|thamaw|bondho|bondo|stop|pause|থামাও|থামান|বন্ধ)|^(pause|pause it)\$|^(pause|stop)( the| this)? (music|song|video|gaan)').hasMatch(t)) {
    return 'pause';
  }
  if (RegExp('(next|porer|পরের|skip)\\s*(this |the |ei |এই )?$media|$media\\s*(ta |টা )?(skip|next)|^(next|skip)\$').hasMatch(t)) return 'next';
  if (RegExp('(previous|ager|আগের|last)\\s*(the |ei |এই )?$media|^previous\$').hasMatch(t)) return 'previous';
  if (RegExp('$media.{0,15}(abar|আবার)\\s*(chalao|চালাও|shuru|শুরু)|^(resume|continue)( music| the music| song)?\$|resume (the )?(music|song)').hasMatch(t)) {
    return 'play';
  }
  return null;
}

String? _settingsTarget(String t) {
  // "brightness barao", "screen er alo komao": apps can't change it for the
  // whole phone without a special permission, so the slider is opened.
  if (RegExp(r'brightness|ব্রাইটনেস|উজ্জ্বলতা|(screen|skin|স্ক্রিন|display|ডিসপ্লে)\s*(er|r|এর|ের)?\s*(alo|আলো)').hasMatch(t) &&
      RegExp(r'barao|bariye|komao|komiye|(^|[^a-z])(kom|beshi|up|down)([^a-z]|$)|increase|decrease|raise|lower|বাড়াও|বাড়িয়ে|কমাও|কমিয়ে|বেশি|কম').hasMatch(t)) {
    return 'display';
  }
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
  r'(^|\s)(navigate|navigation|directions?|to|the|way|route|how (do i|to|can i) (get|go)|take me|show( me)?|on the map|map e|google maps?|please)(?=\s|$)',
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
    RegExp(r'^(?:please\s+)?send\s+(?:my\s+)?([a-z]+)\s+(?:a|an)\s+(?:message|text|sms|whatsapp)'),
    RegExp(r'(?:^|\s)((?:[a-z]+\s)?[a-z]+)\s+(?:ke|k|re)(?:\s|$)'),
    RegExp(r'(?:^|\s)(?:to|for)\s+(?:my\s+|the\s+)?([a-z]+(?:\s(?!(?:i|we|you|he|she|it|do|don|please|not|today|tomorrow|hi|hello)\b|that|saying|about|requesting|asking|because|on|via|in|by|using|je|and)[a-z]+)?)'),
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

/// The message itself: what comes after "je"/"যে"/"that"/"saying"/":", or
/// after "rahim ke bolo …" when there is no "je".
String? _messageText(String raw) {
  final s = raw.trim();
  final m = RegExp(r'(?:^|\s)(?:je|j|ye|that|saying|bolo je|likho je)\s+(.+)$|(?:যে|:)\s*(.+)$', caseSensitive: false).firstMatch(s) ??
      RegExp(r'\s(?:ke|k)\s+(?:bolo|janao|likho|lekho)\s+(.+)$|কে\s+(?:বলো|জানাও|লেখো|লিখো)\s+(.+)$', caseSensitive: false).firstMatch(s);
  final text = (m?.group(1) ?? m?.group(2))?.trim();
  if (text != null && text.isNotEmpty) return text;
  // "send hi to Rahim on whatsapp", "… on whatsapp I reached",
  // "মেসেজ দাও আমি আসছি": the words are there, without "that".
  final loose = RegExp(r'^send\s+(?!(?:a|an|the|my)\s|message|text|sms|whatsapp)(.+?)\s+to\s+.+$', caseSensitive: false).firstMatch(s) ??
      RegExp(r'\s(?:on|via|by)\s+(?:whats ?app|sms)\s+(.+)$', caseSensitive: false).firstMatch(s) ??
      RegExp(r'(?:message|msg|sms)\s+(?:dao|daw|pathao|koro)\s+(.+)$|(?:মেসেজ|ম্যাসেজ|এসএমএস)\s+(?:দাও|দিন|পাঠাও|করো)\s+(.+)$', caseSensitive: false).firstMatch(s);
  final words = (loose?.group(1) ?? (loose != null && loose.groupCount > 1 ? loose.group(2) : null))?.trim();
  if (words == null || words.isEmpty) return null;
  // Only how to send it, or politeness: not the message.
  return RegExp(r'^(?:(?:on|via|by|e|te|whats ?app|sms|please|to|ke|ekta|ekhon|now)\s*)+$|^(?:হোয়াটসঅ্যাপে|এসএমএসে|এখন|প্লিজ)$', caseSensitive: false).hasMatch(words) ||
          RegExp(r'(?:^|\s)(?:ke|to)$|কে$', caseSensitive: false).hasMatch(words)
      ? null
      : words;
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

// ---------------------------------------------------------------------------
// Talking to Bolo, questions, and things Bolo didn't understand.

/// What kind of small talk [raw] is ("hello", "kemon acho", "tumi ke",
/// "dhonnobad"…), or null when it is a request. Only short, whole
/// utterances count, so "hello, rahim ke call dao" is still a call.
String? smallTalkKind(String raw) {
  final t = toAsciiDigits(normalizeBangla(raw))
      .toLowerCase()
      .replaceAll(RegExp(r'[!?.,।;:"“”()]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (t.isEmpty) return null;
  final words = t.split(' ').length;
  bool whole(String p) => RegExp('^(?:$p)\$').hasMatch(t);
  bool within(String p, int maxWords) => words <= maxWords && RegExp(p).hasMatch(t);
  // An optional name/word after a greeting: "hello bolo", "hi robi".
  const tail = r'(?: \S+)?';

  if (within(r'screen ?shot|স্ক্রিনশট|স্ক্রিন শট', 6)) return 'screenshot';
  if (whole('(?:assalamu ?alaikum|assalamualaikum|asalamualaikum|assalamu alaykum|salamualaikum|salam|salaam|আসসালামু ?আলাইকুম|আস্সালামু আলাইকুম|সালাম)$tail')) {
    return 'salam';
  }
  if (within(r'kemon (?:acho|achen|aso|asen|achis|aco)|ki (?:khobor|khbr|obostha|abostha)|how are (?:you|u)|how r u|how.re you|what.?s up|wassup|কেমন আছ|কেমন আছেন|কেমন আছো|কী খবর|কি খবর|কী অবস্থা|কি অবস্থা', 6)) {
    return 'how_are_you';
  }
  if (whole('(?:hi+|hello+|helo|hallo|hey|hey there|yo|good (?:morning|afternoon|evening)|shuvo sokal|subho sokal|adab|namaskar|nomoskar|হাই|হ্যালো|হেলো|আদাব|নমস্কার|শুভ সকাল|শুভ সন্ধ্যা)$tail')) {
    return 'greeting';
  }
  if (within(r'(?:tumi|apni|tui) ke$|(?:tomar|apnar|tor) (?:nam|naam)|who are you|what.?s your name|what is your name|^your name|তুমি কে|আপনি কে|তুই কে|(?:তোমার|আপনার|তোর) নাম', 6)) {
    return 'who';
  }
  if (within(r'ki ki (?:korte )?paro|ki korte paro|ki ki paro|ki ki koro|what can you do|what do you do|how can you help|^help(?: me)?$|কী কী (?:করতে )?পার|কি কি (?:করতে )?পার|কী করতে পার|কি করতে পার|সাহায্য কর', 8)) {
    return 'help';
  }
  if (within(r'who (?:made|created|built|developed|designed) you|(?:tomake|apnake|tomay|toke) (?:ke|kara) (?:banai|banaise|banaiche|baniyeche|baniyechhe|toiri|tairi|teri)|(?:tomar|apnar) (?:creator|malik|nirmata)|তোমাকে কে (?:বানিয়েছে|বানাইছে|তৈরি করেছে)|আপনাকে কে (?:বানিয়েছে|তৈরি করেছে)|তোমার (?:মালিক|নির্মাতা)', 8)) {
    return 'creator';
  }
  if (whole(r'(?:tumi |apni |tui )?(?:ki|kি) (?:koro|korcho|korchho|korchen|korteso|kortecho|korchis|korish)|what are (?:you|u) doing|wyd|(?:তুমি |আপনি )?(?:কী|কি) (?:করো|করছ|করছো|করছেন|করেন)')) {
    return 'doing';
  }
  if (within(r'golpo (?:bolo|shonao|sunao|shunao)|ekta golpo|tell me a story|story (?:bolo|shonao)|গল্প (?:বলো|শোনাও|শুনাও)', 6)) return 'story';
  if (whole(r'(?:onek |অনেক |many |thank you so much )?(?:thanks?|thank (?:you|u)(?: so much| very much)?|thx|ty|dhonnobad|dhonyobad|dhonnyobad|donnobad|dhanyavad|shukriya|sukriya|jazakallah(?: khair)?|ধন্যবাদ|শুকরিয়া|জাযাকাল্লাহ)(?: \S+){0,2}')) {
    return 'thanks';
  }
  if (whole(r'(?:bye(?: bye)?|goodbye|good bye|good night|allah hafez|allah hafiz|khoda hafez|khoda hafiz|tata|see you|pore kotha hobe|বিদায়|আল্লাহ হাফেজ|খোদা হাফেজ|বাই|শুভ রাত্রি|পরে কথা হবে)(?: \S+)?')) {
    return 'bye';
  }
  if (whole(r'(?:ami |আমি )?(?:o |ও )?(?:bhalo|valo|bhalo achi|valo achi|bhalo asi|valo asi|alhamdulillah(?: bhalo achi)?|fine|i.?m (?:fine|good|ok|okay|great)|good|great|ভালো|ভালো আছি|আলহামদুলিল্লাহ(?: ভালো আছি)?)(?: \S+){0,2}')) {
    return 'fine';
  }
  if (whole(r'(?:ok|okay|okey|oke|accha|achha|acha|thik ache|thik ase|hmm+|hm|ji|jee|আচ্ছা|ঠিক আছে|হুম+|জি|ওকে)')) return 'ok';
  if (within(r'tumi (?:khub )?(?:bhalo|valo|darun|smart)|you are (?:good|great|awesome|amazing|the best|smart)|good job|well done|bhalo kaj|valo kaj|i love you|love you|তুমি (?:খুব )?(?:ভালো|দারুণ)|ভালোবাসি|দারুণ কাজ', 6)) {
    return 'compliment';
  }
  if (within(r'joke|jokes|koutuk|kautuk|কৌতুক|জোকস|জোক|hashao|hasao|হাসাও|make me laugh|funny', 6)) return 'joke';
  if (within(r'overwhelm|stressed|so much (work|to do)|a lot of (work|things to do)|too much (work|to do)|onek kaj|অনেক কাজ|অনেক চাপ|tension lag|টেনশন লাগ|chap lag|চাপ লাগ|klanto|ক্লান্ত লাগ', 16)) {
    return 'overwhelmed';
  }
  if (within(r'boring|bore lag|bored|mon kharap|mon valo nei|mon bhalo nei|মন খারাপ|বোরিং|বিরক্ত লাগ', 6)) return 'bored';
  return null;
}

/// True when [raw] asks something (a question for the web, not a command).
bool looksLikeQuestion(String raw) {
  final clean = normalizeBangla(raw).trim();
  if (clean.contains('?') || clean.contains('？')) return true;
  final t = toAsciiDigits(clean).toLowerCase();
  return RegExp(
    r'(^|\s)(ki|kii|keno|kno|kivabe|kibhabe|kibabe|kemne|kothay|kotha|kobe|kokhon|koto|kototuku|kon|konta|kemon|kara|kader|kake|kar|naki)(\s|$)|\ske$'
    r'|^(what|who|whom|whose|why|how|when|where|which|is|are|was|were|does|did|can|could|will|would|should|tell me|explain|define)\s|meaning of'
    r'|(?<![ঀ-৿])(কী|কি|কেন|কীভাবে|কিভাবে|কেমনে|কোথায়|কবে|কখন|কত|কতটুকু|কোন|কোনটা|কেমন|কারা|কাদের|কাকে|কার|নাকি)(?![ঀ-৿])|\sকে$',
  ).hasMatch(t);
}

/// What Bolo does when nothing understood [raw] (the record parser and the
/// AI both said "unknown"): a question is searched on the web; something
/// with no amount, time or date gets "I didn't understand" instead of an
/// empty record card. Null keeps the card (the user picks the type).
///
/// [original]: the user's own words, used as the search text so the
/// question is searched exactly as asked (not the tidied transcript).
ToolCall? unknownFallback(String raw, {String? original}) {
  final clean = normalizeBangla(raw).trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) return null;
  final lang = replyLanguage(clean);
  final lower = toAsciiDigits(clean).toLowerCase();
  // "I haven't repaid Rahim yet": a debt said in the negative. Nothing is
  // recorded or settled; Bolo says so instead of opening an empty card.
  if (classifyDebt(lower, hasAmount: RegExp(r'\d').hasMatch(lower)) == DebtKind.negated) {
    return ToolCall(Tools.chat, {'kind': 'debt_negated'}, lang: lang, transcript: clean);
  }
  // "summarize this PDF", "translate…", "help me prepare for my exam": a
  // capability that is planned but not built. Say so honestly (docs/16).
  final planned = plannedFeatureFor(lower);
  if (planned != null) {
    return ToolCall(Tools.chat, {'kind': 'planned', 'feature': planned.name}, lang: lang, transcript: clean);
  }
  // "sheikh mujibur rahman ke", "পদ্মা সেতু কী": try Wikipedia first (it
  // offers the same web search when it finds nothing clearly about it).
  final topic = lookupTopic(clean, loose: true);
  if (topic != null) return ToolCall(Tools.lookup, {'topic': topic}, lang: lang, transcript: (original ?? clean).trim());
  if (looksLikeQuestion(clean)) {
    // Only *offered*: the executor asks the user before anything is sent.
    final q = (original ?? raw).trim().replaceAll(RegExp(r'\s+'), ' ');
    return ToolCall(Tools.webSearch, {'query': q.length > 200 ? q.substring(0, 200) : q, 'implicit': true}, lang: lang, transcript: clean);
  }
  final t = toAsciiDigits(clean).toLowerCase();
  final recordLike = RegExp(r'\d|taka|টাকা|৳|(^|[^a-z])(tk|aj|aaj|ajke|kal|porshu|sokal|bikal|rat|today|tomorrow)([^a-z]|$)|আজ|কাল|পরশু|সকাল|বিকাল|রাত').hasMatch(t);
  if (recordLike) return null;
  return ToolCall(Tools.chat, {'kind': 'unclear'}, lang: lang, transcript: clean);
}

/// Popular apps by the names people say, in Bangla or Banglish, mapped to
/// the English name Android lists them under ("ফেসবুক" -> "facebook").
const _appNames = <String, String>{
  'facebook': 'facebook', 'fb': 'facebook', 'ফেসবুক': 'facebook', 'ফেইসবুক': 'facebook',
  'youtube': 'youtube', 'yt': 'youtube', 'ইউটিউব': 'youtube',
  'whatsapp': 'whatsapp', 'whats app': 'whatsapp', 'হোয়াটসঅ্যাপ': 'whatsapp', 'হোয়াটস অ্যাপ': 'whatsapp',
  'messenger': 'messenger', 'ম্যাসেঞ্জার': 'messenger', 'মেসেঞ্জার': 'messenger',
  'instagram': 'instagram', 'insta': 'instagram', 'ইনস্টাগ্রাম': 'instagram', 'ইন্সটাগ্রাম': 'instagram',
  'imo': 'imo', 'ইমো': 'imo', 'tiktok': 'tiktok', 'tik tok': 'tiktok', 'টিকটক': 'tiktok',
  'telegram': 'telegram', 'টেলিগ্রাম': 'telegram', 'viber': 'viber', 'ভাইবার': 'viber',
  'gmail': 'gmail', 'জিমেইল': 'gmail', 'chrome': 'chrome', 'ক্রোম': 'chrome', 'google': 'google', 'গুগল': 'google',
  'maps': 'maps', 'map': 'maps', 'google maps': 'maps', 'ম্যাপ': 'maps', 'ম্যাপস': 'maps',
  'play store': 'play store', 'playstore': 'play store', 'প্লে স্টোর': 'play store', 'প্লেস্টোর': 'play store',
  'calculator': 'calculator', 'ক্যালকুলেটর': 'calculator', 'calendar': 'calendar', 'ক্যালেন্ডার': 'calendar',
  'clock': 'clock', 'ghori': 'clock', 'ঘড়ি': 'clock', 'camera': 'camera', 'ক্যামেরা': 'camera',
  'gallery': 'gallery', 'গ্যালারি': 'gallery', 'photos': 'photos', 'ফটো': 'photos',
  'settings': 'settings', 'setting': 'settings', 'সেটিংস': 'settings', 'contacts': 'contacts', 'কন্টাক্ট': 'contacts',
  'messages': 'messages', 'files': 'files', 'ফাইল': 'files',
  'bkash': 'bkash', 'বিকাশ': 'bkash', 'nagad': 'nagad', 'নগদ': 'nagad', 'rocket': 'rocket', 'রকেট': 'rocket',
  'daraz': 'daraz', 'দারাজ': 'daraz', 'pathao': 'pathao', 'পাঠাও': 'pathao', 'uber': 'uber', 'উবার': 'uber',
  'foodpanda': 'foodpanda', 'food panda': 'foodpanda', 'ফুডপান্ডা': 'foodpanda', 'spotify': 'spotify', 'স্পটিফাই': 'spotify',
  'netflix': 'netflix', 'নেটফ্লিক্স': 'netflix', 'twitter': 'twitter', 'টুইটার': 'twitter', 'linkedin': 'linkedin', 'লিংকডইন': 'linkedin',
  'snapchat': 'snapchat', 'স্ন্যাপচ্যাট': 'snapchat', 'zoom': 'zoom', 'জুম': 'zoom', 'meet': 'meet', 'google meet': 'meet',
  'drive': 'drive', 'ড্রাইভ': 'drive', 'keep': 'keep', 'notes': 'notes', 'নোট': 'notes', 'truecaller': 'truecaller', 'ট্রুকলার': 'truecaller',
  'shareit': 'shareit', 'capcut': 'capcut', 'ক্যাপকাট': 'capcut', 'ludo': 'ludo', 'লুডু': 'ludo', 'লুডো': 'ludo',
  'free fire': 'free fire', 'ফ্রি ফায়ার': 'free fire', 'pubg': 'pubg', 'পাবজি': 'pubg',
};

/// The English app name for a spoken one, or null when it isn't a known app.
String? knownAppName(String name) {
  final n = normalizeBangla(name).toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  return _appNames[n];
}

/// The name to look up among installed apps: the English name for popular
/// apps said in Bangla ("ইউটিউব" -> "youtube"), otherwise the name as said.
String appLookupName(String name) => knownAppName(name) ?? name.trim();
