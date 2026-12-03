import '../../../core/bangla_digits.dart';
import 'tool_catalog.dart';

/// A routed phone-access request (v1.4): the tool and its arguments.
typedef PhoneRoute = ({String tool, Map<String, Object?> args});

/// Recognises the phone-access commands: where am I, share my location, my
/// calendar, who called, read notifications / SMS, money SMS, screen control,
/// brightness and "phone access".
///
/// Runs before small talk (so "screenshot nao" is a screenshot now), and
/// leaves alone anything that is a reminder, carries a taka amount, or sends
/// a message to someone: those keep their old meaning.
///
/// [clean]: the normalized transcript (normalizeBangla).
PhoneRoute? phoneRequest(String clean) {
  final t = toAsciiDigits(clean).toLowerCase().trim();
  bool has(String p) => RegExp(p).hasMatch(t);
  PhoneRoute r(String tool, [Map<String, Object?> args = const {}]) => (tool: tool, args: args);

  // Reminders and money records keep their meaning.
  if (has(r'remind|reminder|mone kor|mone koriye|মনে কর|মনে করি|ভুলে না')) return null;
  if (has(r'\d\s*(taka|tk|টাকা|৳)|(taka|tk|৳)\s*\d')) return null;
  final words = t.split(' ').length;

  // ---- "phone access", "give Bolo all access", permissions ----
  if (has(r'phone access|(all|full|sob|shob|শব|সব) (access|permission|onumoti|অনুমতি|পারমিশন)|(permission|পারমিশন|অনুমতি|onumoti)(gula|gulo|গুলো| list| settings| dekhao| দেখাও)|ফোনের (সব )?অনুমতি|access (dao|daw|দাও|nao)|অ্যাক্সেস (দাও|নাও)')) {
    return r(Tools.phoneAccess);
  }

  // ---- location ----
  final locWord = has(r'location|lokeshon|লোকেশন|অবস্থান|my position');
  if (locWord && has(r'share|শেয়ার|শেয়ার|pathao|patha |পাঠাও|পাঠিয়ে দাও|send|janiye dao|জানিয়ে দাও')) return r(Tools.shareLocation);
  if (has(r'where am i|(ami|amra) (ekhon |akhon )?(kothay|kothai|kotha|kon jaygay|kon jayga|kon elakay|kon jaigay) ?(achi|asi|aci)?$|আমি (এখন )?(কোথায়|কোন জায়গায়|কোন এলাকায়)( আছি)?|my (current )?location( kothay| ki| is)?$|what(.s| is) my (current )?location|amar (location|lokeshon) (koi|kothay|ki)|আমার (বর্তমান )?(লোকেশন|অবস্থান) (কোথায়|কী|কি)')) {
    return r(Tools.whereAmI);
  }

  // ---- calendar (reading it; "add to calendar" stays with records) ----
  final calWord = has(r'calendar|calender|ক্যালেন্ডার|ক্যালেন্ডারে');
  final eventWord = has(r'(^|[^a-z])(events?|appointments?)([^a-z]|$)|ইভেন্ট');
  if ((calWord || eventWord) && !has(r'(add|jog|যোগ|save|সেভ|rakho|রাখো|lekho|লেখো|likho|লিখো) .{0,12}(calendar|ক্যালেন্ডার)|(calendar|ক্যালেন্ডার).{0,12}(add|jog|যোগ|save|সেভ)') &&
      !(calWord && words <= 3 && has(r'(^|[^a-z])(kholo|khulo|open)([^a-z]|$)|খোলো|খুলো'))) {
    final day = has(r'(^|[^a-z])(kal|kalke|kalker|tomorrow)([^a-z]|$)|আগামীকাল|কালকের|কালকে|(^| )কাল')
        ? 'tomorrow'
        : has(r'shoptah|soptah|shaptah|week|সপ্তাহ')
            ? 'week'
            : 'today';
    // "event" alone must be a question ("kal ekta event ache" may be a note to self).
    if (calWord || has(r'(^|[^a-z])(ki|any|what|kono|show|dekhao|bolo)([^a-z]|$)|কী|কি |কোনো|do i have|দেখাও|বলো')) {
      return r(Tools.calendarEvents, {'day': day});
    }
  }

  // ---- calls: who called, missed calls, call back ----
  final callBack = has(r'call ?back|কল ?ব্যাক|ফোন ?ব্যাক|কলব্যাক');
  if (callBack) {
    // "karim ke call back koro": a named person stays with the call tool.
    final named = RegExp(r'^([a-zঀ-৿]+)\s*(ke|k|কে)\s').firstMatch(t);
    final pronoun = named == null || RegExp(r'^(take|oke|tare|tader|ta|o|তাকে|ওকে|তারে|তা|ও|last|shesh|শেষ)$').hasMatch(named.group(1)!) ||
        has(r'last|shesh|শেষ|je (call|phone|fon)|যে (ফোন|কল)|who (just )?called|missed|মিসড|caller|কলার');
    // "call back karim": a name after "call back" also stays with the call tool.
    final after = RegExp(r'call ?back ([a-z]+)$').firstMatch(t)?.group(1);
    final namedAfter = after != null && !const {'koro', 'kor', 'koren', 'korun', 'dao', 'daw', 'den', 'please', 'plz', 'now', 'him', 'her', 'them', 'me'}.contains(after);
    if (pronoun && !namedAfter) return r(Tools.callHistory, {'action': 'call_back'});
  }
  if (has(r'call (him|her|them) back|call the last (person|caller|number)|return (the|my) last call')) {
    return r(Tools.callHistory, {'action': 'call_back'});
  }
  if (has(r'missed ?calls?|mised ?calls?|মিসড ?কল|মিস ?কল|did i miss (any |a )?calls?|any missed')) {
    return r(Tools.callHistory, {'action': 'missed'});
  }
  if (has(r'who (called|phoned|rang)( me)?|(ke|kara|kar|ke ke) (amake )?(call|phone|fon|kol) (dicchilo|disilo|dise|diyechilo|diyeche|korechilo|koresilo|korsilo|korse|koreche|korechhilo|dichilo)|কে (কে )?(আমাকে )?(ফোন|কল) (করেছিল|দিয়েছিল|করেছে|দিয়েছে|দিচ্ছিল)|কার (ফোন|কল) (এসেছিল|এসেছে)|(call|কল) (history|log|list|হিস্ট্রি|লগ|লিস্ট|তালিকা)|recent calls|সাম্প্রতিক কল')) {
    return r(Tools.callHistory, {'action': 'list'});
  }

  // ---- notifications: read them, or pull the shade down ----
  final notifWord = has(r'notification|notifikeshon|নোটিফিকেশন');
  if (notifWord && has(r'(^|[^a-z])(bar|panel|shade|center|centre)([^a-z]|$)|(^| )বার( |$)|প্যানেল|namao|nama|নামাও|pull down|open the notification|notification (kholo|khulo|খোলো)')) {
    return r(Tools.screenControl, {'action': 'notifications'});
  }
  final app = _messagingApp(t);
  final readWord = has(r'(^|[^a-z])(poro|pore|porhe|porho|pode|read|shonao|sunao|bolo|dekhao|check|ki ache|ki ase)([^a-z]|$)|পড়ো|পড়ে|শোনাও|বলো|দেখাও|কী আছে|কি আছে');
  final sendWord = has(r'(^|[^a-z])(likho|lekho|pathao|send|dao|daw|koro je|bolo je|janao|reply)([^a-z]|$)|লিখো|লেখো|পাঠাও|দাও|জানাও|বলো যে');
  final whoMessaged = has(r'who (has |just )?(messaged|texted|sent me)|(kar|ke|kara|who|কার|কে|কারা).{0,25}(message|msg|massage|text|মেসেজ|ম্যাসেজ).{0,20}(dise|diyeche|dicche|disilo|aschhe|asche|ashche|eseche|esheche|sent|দিয়েছে|দিয়েছিল|এসেছে|পাঠিয়েছে)|any (new )?messages?|new messages?|নতুন (কোনো )?মেসেজ|কোনো মেসেজ');
  if (notifWord && readWord) return r(Tools.readNotifications, {'app': ?app});
  if (whoMessaged && !has(r'(^|[^a-z])sms([^a-z]|$)|এসএমএস')) return r(Tools.readNotifications, {'app': ?app});

  // ---- SMS: money SMS, or read the latest ----
  final smsWord = has(r'(^|[^a-z])sms([^a-z]|$)|এসএমএস|text messages?|মেসেজগুলো');
  final moneyWord = has(r'bkash|bikash|nagad|rocket|upay|bank|বিকাশ|নগদ|রকেট|ব্যাংক|transaction|লেনদেন|khoroch|expense|hishab|hisab|হিসাব|খরচ');
  if (smsWord && moneyWord && !has(r'(^|[^a-z])(pathao|send|transfer)([^a-z]|$)|পাঠাও')) return r(Tools.moneySms);
  if (smsWord && !sendWord && has(r'(^|[^a-z])(poro|pore|porho|read|shonao|sunao|dekhao|latest|last|shesh|notun|new|inbox|check)([^a-z]|$)|পড়ো|পড়ে|শোনাও|দেখাও|শেষ|নতুন')) {
    return r(Tools.readSms);
  }

  // ---- screen control ----
  if (has(r'screen ?shot|স্ক্রিনশট|স্ক্রিন শট|(^|[^a-z])ss (nao|niye|দাও)')) return r(Tools.screenControl, {'action': 'screenshot'});
  if (has(r'(screen|স্ক্রিন|পর্দা|page|পেজ|পাতা)(e|-e|ে|er|এর|এ)? .{0,15}(ki lekha|কী লেখা|কি লেখা|what.?s|read|poro|pore shonao|পড়ো|পড়ে শোনাও|shonao)|read (the |this |my )?(screen|page)|read (this|it) (out|aloud)|(ei|eta|এই|এটা) (page|পেজ|লেখা|lekha)? ?(ta )?(pore shonao|poro|পড়ে শোনাও|পড়ো)$')) {
    return r(Tools.screenControl, {'action': 'read'});
  }
  if (has(r'((phone|ফোন|screen|স্ক্রিন|mobile|মোবাইল)( ta| টা)? (lock|লক) (kore dao|koro|kor|করো|করে দাও|kore daw)|lock (the |my )?(phone|screen)|ফোন লক|স্ক্রিন লক) *$') && !has(r'password|pin|পাসওয়ার্ড|পিন|unlock|আনলক')) {
    return r(Tools.screenControl, {'action': 'lock'});
  }
  if (has(r'quick settings|কুইক সেটিংস')) return r(Tools.screenControl, {'action': 'quick_settings'});
  if (has(r'recent apps?|recents|সাম্প্রতিক অ্যাপ|recent app gula')) return r(Tools.screenControl, {'action': 'recents'});
  if (words <= 5 && has(r'^(go )?(to )?(the )?home( screen)?$|^go home$|home ?screen e (jao|cholo)|^home e jao$|হোম স্ক্রিনে (যাও|চলো)|^হোমে যাও$|go to (the )?home ?screen')) {
    return r(Tools.screenControl, {'action': 'home'});
  }
  if (words <= 4 && has(r'^(go )?back$|^(pichone|pichhone|pichone|pichhe|piche|pechone) (jao|jaw|ja)$|^পেছনে যাও$|^পিছনে যাও$|^আগের (পেজে|পাতায়) যাও$|^ager page e jao$')) {
    return r(Tools.screenControl, {'action': 'back'});
  }
  if (has(r'scroll|স্ক্রল')) {
    if (has(r'up|upore|upor|opore|ওপরে|উপরে|উপর')) return r(Tools.screenControl, {'action': 'scroll_up'});
    return r(Tools.screenControl, {'action': 'scroll_down'});
  }
  final tap = RegExp(r'^(?:tap|click|press|touch)(?: on| the)* (.{1,40})$').firstMatch(t) ??
      RegExp(r'^(.{1,40}?)(?: button)?(?: e| te| a)? (?:tap|click|press|chap) (?:koro|kor|dao|daw)$').firstMatch(t) ??
      RegExp(r'^(.{1,40}?)(?: বাটনে| বোতামে|-এ|এ|য়)? (?:ট্যাপ|ক্লিক|চাপ) (?:করো|দাও)$').firstMatch(t);
  if (tap != null) {
    final label = tap.group(1)!.replaceAll(RegExp(r'^(the|on) '), '').replaceAll(RegExp(r' (button|বাটন|বোতাম)$'), '').trim();
    if (label.isNotEmpty) return r(Tools.screenControl, {'action': 'tap', 'label': label});
  }

  // ---- brightness ----
  if (has(r'brightness|brightnes|ব্রাইটনেস|উজ্জ্বলতা|screen(er)? (alo|light)|স্ক্রিনের (আলো|উজ্জ্বলতা)') && !has(r'settings|সেটিংস|setting')) {
    final pct = RegExp(r'(\d{1,3})\s*(%|percent|parsent|পার্সেন্ট|শতাংশ)?').firstMatch(t);
    if (has(r'auto|অটো')) return r(Tools.brightness, {'action': 'auto'});
    if (pct != null && int.parse(pct.group(1)!) <= 100 && int.parse(pct.group(1)!) > 0) {
      return r(Tools.brightness, {'action': 'set', 'percent': int.parse(pct.group(1)!)});
    }
    if (has(r'full|max|maximum|puro|পুরো|সর্বোচ্চ|সবচেয়ে বেশি')) return r(Tools.brightness, {'action': 'max'});
    if (has(r'minimum|(^|[^a-z])min([^a-z]|$)|lowest|সবচেয়ে কম|একদম কম')) return r(Tools.brightness, {'action': 'min'});
    if (has(r'koma|kom|decrease|lower|down|reduce|dim|কমাও|কমিয়ে|কম')) return r(Tools.brightness, {'action': 'down'});
    return r(Tools.brightness, {'action': 'up'});
  }
  return null;
}

/// "whatsapp", "messenger"… when the sentence names a messaging app.
String? _messagingApp(String t) {
  if (RegExp(r'whats ?app|watsapp|হোয়াটসঅ্যাপ|হোয়াটস অ্যাপ').hasMatch(t)) return 'whatsapp';
  if (RegExp(r'messenger|মেসেঞ্জার').hasMatch(t)) return 'messenger';
  if (RegExp(r'telegram|টেলিগ্রাম').hasMatch(t)) return 'telegram';
  if (RegExp(r'(^|[^a-z])imo([^a-z]|$)|ইমো').hasMatch(t)) return 'imo';
  if (RegExp(r'viber|ভাইবার').hasMatch(t)) return 'viber';
  if (RegExp(r'gmail|জিমেইল').hasMatch(t)) return 'gmail';
  if (RegExp(r'instagram|ইনস্টাগ্রাম').hasMatch(t)) return 'instagram';
  if (RegExp(r'facebook|ফেসবুক').hasMatch(t)) return 'facebook';
  return null;
}
