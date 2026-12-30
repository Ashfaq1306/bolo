import '../../../core/bangla_digits.dart';

/// Requests that used to do the opposite of what was said (v1.9.4): turning
/// something off started it, and "don't …" did it anyway.

bool _has(String t, String p) => RegExp(normalizeBangla(p)).hasMatch(t);

const _off = r'(off|stop|cancel|bondho|bondo|thamao|thamaw|thamiye|batil|end|dismiss|delete|remove|বন্ধ|অফ|থামাও|থামান|থামিয়ে|বাতিল|ক্যান্সেল|স্টপ|মুছে|ডিলিট)';
// "bondho korar jonno" (in order to turn off) is a purpose, not a request.
const _notPurpose = r'(?! ?(kor(ar|te|ay)|করার|করতে|করায়))(?![a-zঀ-৿])';

/// What to do with the timer that runs: 'off', 'left' (how long still) or
/// 'pause'. Null: the sentence starts a timer, or isn't about one.
String? timerRequest(String t) {
  if (!_has(t, r'timer|টাইমার|count ?down')) return null;
  final starts = _has(t, r'^(please |bolo |can you )*(set|start|turn on|switch on|create|make|put|add|give me)([^a-z]|$)|(timer|টাইমার)\S* (ta |ti )?(on|chalu|চালু|অন)(?![a-zঀ-৿])');
  if (starts) return null;
  if (_has(t, '^(please |bolo |can you |ok |okay )*(turn|switch|shut) off .{0,30}(timer|count ?down)')) return 'off';
  if (_has(t, '^(please |bolo |can you |ok |okay )*(stop|cancel|end|dismiss|delete|remove|clear) .{0,30}(timer|count ?down)')) return 'off';
  if (_has(t, '(timer|টাইমার|count ?down)\\S*( ?(s|ta|ti|gulo|টা|টি|গুলো))?( please| ekhon| ekhoni| এখন| এখনই)? (turn |switch )?$_off$_notPurpose')) return 'off';
  if (_has(t, r'(^|[^a-z])(pause|hold)([^a-z]|$)|পজ')) return 'pause';
  if (_has(t, r'(^|[^a-z])(left|remaining|remains|baki|dekhao|show|open|status)([^a-z]|$)|বাকি|দেখাও|how (much|long)|koto ?(khon|kkhon)|কতক্ষণ আছে')) return 'left';
  return null;
}

/// "cancel my reminder", "রিমাইন্ডার বন্ধ করো": not a new reminder. Only the
/// whole sentence, so "remind me to cancel the gym" stays a reminder.
bool isReminderRemoval(String t) =>
    _has(t, r'^(please |can you )?(cancel|delete|remove|clear|stop|turn off|switch off) (my |the |all |that |this |last |next |of |\d+ |am |pm |o.?clock )*reminders?( please)?$') ||
    _has(t, '^((amar|last|shesh|sob|oi|ei|ager|আমার|শেষ|সব|ওই|এই|আগের) )*(reminder|রিমাইন্ডার)\\S*( ?(ta|ti|gulo|টা|টি|গুলো))? $_off( ?(koro|kor|korun|kore dao|dao|den|করো|কর|করুন|করে দাও|দাও|দিন))?\$');

/// "don't call Rahim", "torch jalio na". Only forms that can't be a request:
/// "call koro na" may also mean "do call, please", so it isn't one.
bool isNegatedAction(String t) {
  if (_has(t, r'remind|mone kor|মনে কর|মনে করি|রিমাইন্ড')) return false;
  if (_has(t, r"^(please |no |bolo |ok )*(don.?t|do not|never) (you )?(call|phone|ring|dial|send|text|message|whatsapp|mail|email|turn|switch|set|start|open|play|take|search|stop)(?![a-z])(?! me(?![a-z]))")) return true;
  return t.split(' ').length <= 6 &&
      !_has(t, r'(^|\s)(je|bolo|janao|likho|lekho)(\s|$)|(^|\s)(যে|বলো|জানাও|লেখো|লিখো)(\s|$)') &&
      _has(t, r'(torch|light|alarm|timer|call|phone|message|sms|whatsapp|mail|gaan|music|video|app|টর্চ|লাইট|অ্যালার্ম|এলার্ম|টাইমার|কল|ফোন|মেসেজ|এসএমএস|গান|ভিডিও|অ্যাপ)') &&
      _has(t, r'(^|[^a-z])(dio|diyo|pathio|pathiyo|jalio|jaliyo|korio|koriyo|bajio|bajiyo|chalio|chaliyo|khulio) na$|(দিও|দিয়ো|পাঠিও|পাঠিয়ো|জ্বালিও|জ্বালিয়ো|কোরো|বাজিও|বাজিয়ো|চালিও|চালিয়ো) ?না$');
}

const _modes = r'(focus|study|meeting|class|night|sleep|prayer|ফোকাস|মিটিং|ক্লাস|নাইট|স্লিপ)';

/// "turn off focus mode", "night mode off".
bool isRoutineEnd(String t) =>
    _has(t, '^(please |can you )?(turn off|switch off|stop|end|exit|cancel|leave) (the |my )?$_modes (mode|routine)\$') ||
    _has(t, '$_modes (mode|routine|মোড|রুটিন)( ta| টা)? $_off$_notPurpose');

/// "turn off silent mode", "vibration off": the ringer comes back.
bool isRingerBack(String t) =>
    _has(t, r'(turn|switch) off .{0,12}(silent|vibrat)|(turn|switch) (silent|vibrat)\w*( mode)? off|(silent|vibrat\w*|সাইলেন্ট|ভাইব্রেট|ভাইব্রেশন)( mode| মোড)?( ta| টা)? (off|bondho|bondo|বন্ধ|অফ)');

/// "mute", "unmute", "mute off koro" on their own: 'mute' or 'unmute'.
String? muteRequest(String t) {
  const tail = r'( (the |my )?(phone|volume|sound|it))?( ?(koro|kor|kore dao|করো|করে দাও))?( please)?$';
  if (_has(t, '^(please )?(unmute|আনমিউট)$tail') || _has(t, r'^(turn|switch) off (the )?mute|^(mute|মিউট) (off|bondho|bondo|বন্ধ|অফ)')) return 'unmute';
  return _has(t, '^(please )?(mute|মিউট)$tail') ? 'mute' : null;
}

/// "turn off the music", "music off", "stop playing".
bool isMusicOff(String t) => _has(t,
    r'^(please |can you )*((turn|switch) off (the |this |my )?(music|songs?|video|gaan)|stop playing( (the |this )?(music|songs?|video|it))?)( please)?$|^(music|song|gaan|গান|মিউজিক)( ta| টা)? (off|অফ)( ?(koro|kore dao|করো|করে দাও))?$');
