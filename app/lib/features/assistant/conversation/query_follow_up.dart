import '../../../core/bangla_digits.dart';
import '../tools/records_period.dart';
import '../tools/records_query.dart';
import '../tools/router_extras.dart';
import 'conversation_context.dart';

/// Follow-ups to a records question (docs/20 § 20.12 Phase 3), decided on
/// the phone:
///
///   "How much did I spend this month?" → "What about last month?"
///   "এই মাসে কত খরচ হলো?" → "আর গত মাসে?" → "ar food e?" → "and income?"
///
/// Only a short sentence made of a period, a category or a kind of total
/// (plus "and", "what about", "আর"…) counts, and only while the last
/// records question is fresh ([ConversationContext.followUpFrame]).
/// Anything else is a new request. The answer still comes from
/// `query_records` (read-only, on the phone), like the first question.
Map<String, Object>? queryFollowUp(String raw, QueryFrame frame, DateTime now) {
  if (!periodQueries.contains(frame.what)) return null;
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase().replaceAll(RegExp(r'[?!.,।]'), ' ').trim();
  if (t.isEmpty || RegExp(r'\d').hasMatch(t)) return null; // an amount: a new record, not a question
  final words = t.split(RegExp(r'\s+'));
  if (words.length > 7) return null;

  bool has(String p) => RegExp(p).hasMatch(t);
  final income = has(r'(^|[^a-z])(income|earn\w*|inkam|aay|aai)([^a-z]|$)|ইনকাম|আয়');
  final biggest = has(r'biggest|largest|sobcheye boro|sob theke boro|সবচেয়ে বড়');
  final spend = has(r'spen[dt]|spending|expens\w*|khoroch|khorch|খরচ');
  final period = recordPeriod(t, now);
  final category = spendingCategoryIn(t);
  if (!income && !biggest && !spend && period == null && category == null) return null;

  // Every other word must be filler: "and", "what about", "koto", "আর"…
  final unknown = words.where((w) => !_known(w)).length;
  if (unknown > 0) return null;

  final kind = income
      ? RecordQueries.incomeMonth
      : biggest
          ? RecordQueries.biggestExpense
          : spend
              ? RecordQueries.spentMonth
              : frame.what;
  final samePeriod = frame.period ?? defaultPeriod(frame.what);
  final keepCategory = kind != RecordQueries.incomeMonth;
  return queryArgs(
    kind == RecordQueries.spentToday || kind == RecordQueries.spentWeek ? RecordQueries.spentMonth : kind,
    period ?? samePeriod,
    keepCategory ? (category ?? frame.category) : null,
  );
}

final _filler = RegExp(
  r'^(and|what|about|how|in|on|for|the|of|then|so|my|was|is|it|did|do|i|me|much|many|total|over|during|instead|too|also|please|tell|show|say|'
  r'ar|aar|ki|kii|koto|kto|e|te|er|ta|ti|holo|hoyeche|hoise|hoilo|ache|tahole|tahle|taile|ebar|abar|amar|bolo|dekhao|o|hole|korlam|korechi|korsi|taka|'
  r'আর|তাহলে|তাইলে|কত|কী|কি|হলো|হয়েছে|হইছে|এবার|আবার|আমার|টা|এ|তে|বলো|দেখাও|ও|হলে|করলাম|করেছি|টাকা|মোট)$',
);
final _periodWord = RegExp(
  r'^(last|previous|past|this|ei|e|month|months|week|weeks|days?|din|seven|saat|shat|yesterday|today|aj|aaj|ajke|aajke|kal|kalke|gotokal|gotkal|goto|gota|gelo|ager|'
  r'gotomash\w*|gotomas\w*|mash\w*|mas[e]?|masher|soptah\w*|shoptah\w*|cholti|'
  r'january|february|feb|march|april|apr|may|june|july|august|aug|september|sept?|october|oct|november|nov|december|dec)$',
);
final _bnKnown = RegExp(
  r'^(গত|গেল|আগের|এই|এ|চলতি|মাস\S*|সপ্তাহ\S*|দিন\S*|সাত|গতকাল\S*|কাল\S*|আজ\S*|খরচ\S*|আয়\S*|ইনকাম\S*|সবচেয়ে|বড়\S*|'
  r'জানুয়ারি\S*|ফেব্রুয়ারি\S*|মার্চ\S*|এপ্রিল\S*|মে|জুন\S*|জুলাই\S*|আগস্ট\S*|সেপ্টেম্বর\S*|অক্টোবর\S*|নভেম্বর\S*|ডিসেম্বর\S*|'
  r'খাবার\S*|বাজার\S*|যাতায়াত\S*|রিকশা\S*|বিল\S*|বিদ্যুৎ\S*|কেনাকাটা\S*|শপিং\S*|স্বাস্থ্য\S*|ওষুধ\S*|ডাক্তার\S*|শিক্ষা\S*|পড়াশোনা\S*|রিচার্জ\S*|মোবাইল\S*|পরিবার\S*)$',
);
final _kindWord = RegExp(r'^(income|earn\w*|inkam|aay|aai|biggest|largest|sobcheye|sob|theke|boro|spen[dt]\w*|expens\w*|khoroch\w*|khorch\w*)$');

bool _known(String w) {
  if (_filler.hasMatch(w) || _periodWord.hasMatch(w) || _bnKnown.hasMatch(w) || _kindWord.hasMatch(w)) return true;
  // "food", "khabare", "transport-e": a category word with a case ending.
  final bare = w.replaceAll(RegExp(r'(-?(e|te|er|ey|y))$'), '');
  return spendingCategoryIn(w) != null || spendingCategoryIn(bare) != null;
}

/// "Start over", "new chat", "নতুন করে শুরু", "notun kore shuru koro":
/// forget this conversation (docs/20 Phase 3, G5). Records, settings,
/// contact names and the user's name are untouched.
bool isNewConversation(String raw) {
  final t = normalizeBangla(raw).toLowerCase().replaceAll(RegExp(r'[?!.,।]'), ' ').trim();
  return RegExp(
    r'^(let.?s |please |ok |okay )?(start over|start again|start a new (chat|conversation)|new (chat|conversation|topic)|reset (the |this |our )?(chat|conversation)|forget (this|our|the) (chat|conversation)|clear (the |this |our )?(chat|conversation))( please)?$'
    r'|^(notun|natun) kore (shuru|suru)( koro| kori| korbo| korte chai)?$|^(notun|natun) (chat|kotha|alap)( shuru koro)?$|^(chat|kotha|alap) (reset|muche) (koro|dao)$'
    r'|^নতুন করে (শুরু)( করো| করি| করব| করুন)?$|^নতুন (চ্যাট|কথা|আলাপ)( শুরু করো)?$|^(চ্যাট|কথা) (মুছে|রিসেট) (দাও|করো)$|^আবার শুরু (থেকে )?(করো|করি)$',
  ).hasMatch(t);
}
