import 'package:intl/intl.dart';

import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/money.dart';
import '../../money/local_finance.dart';
import '../../money/spending_insights.dart';
import '../../records/models.dart';
import 'records_query.dart';

/// The period a records question names (docs/20 § 20.12 Phase 2):
/// "how much did I spend **last month**", "গতকাল কত খরচ হলো",
/// "**october e** koto khoroch". Answered for exactly that period, from the
/// records on the phone; a period Bolo can't read is declined, never
/// answered with another one.
abstract final class RecordPeriods {
  static const today = 'today';
  static const yesterday = 'yesterday';
  static const last7Days = 'last_7_days';
  static const thisWeek = 'this_week';
  static const lastWeek = 'last_week';
  static const thisMonth = 'this_month';
  static const lastMonth = 'last_month';

  static const fixed = {today, yesterday, last7Days, thisWeek, lastWeek, thisMonth, lastMonth};

  /// `month:YYYY-MM` names one calendar month (within [maxMonthsBack]).
  static const patternSource = r'^(today|yesterday|last_7_days|this_week|last_week|this_month|last_month|month:\d{4}-(0[1-9]|1[0-2]))$';
  static final pattern = RegExp(patternSource);

  /// How far back a question may look: this month and the 12 before it.
  static const maxMonthsBack = 12;

  static String month(int year, int month) => 'month:$year-${month.toString().padLeft(2, '0')}';
}

/// The query kinds that take a period (and, for spending, a category).
const periodQueries = {
  RecordQueries.spentToday, RecordQueries.spentWeek, RecordQueries.spentMonth, RecordQueries.biggestExpense, RecordQueries.incomeMonth,
};
const _spentQueries = {RecordQueries.spentToday, RecordQueries.spentWeek, RecordQueries.spentMonth};

/// A Dhaka-time range: [from] inclusive, [to] exclusive.
class PeriodRange {
  const PeriodRange(this.period, this.from, this.to);
  final String period;
  final DateTime from;
  final DateTime to;
  bool contains(DateTime t) => !t.isBefore(from) && t.isBefore(to);
}

/// The range of [period] at [now], or null when it is malformed, in the
/// future, or further back than [RecordPeriods.maxMonthsBack].
PeriodRange? periodRange(String period, DateTime now) {
  if (!RecordPeriods.pattern.hasMatch(period)) return null;
  final day = DhakaTime.startOfDay(now);
  final d = DhakaTime.toDhaka(now);
  DateTime dayOffset(int n) => DhakaTime.at(d.year, d.month, d.day + n);
  // Weeks start on Saturday, as on Bangladeshi calendars.
  final weekStart = dayOffset(-((d.weekday - DateTime.saturday) % 7));
  final monthStart = DhakaTime.at(d.year, d.month, 1);
  switch (period) {
    case RecordPeriods.today:
      return PeriodRange(period, day, dayOffset(1));
    case RecordPeriods.yesterday:
      return PeriodRange(period, dayOffset(-1), day);
    case RecordPeriods.last7Days:
      return PeriodRange(period, dayOffset(-6), dayOffset(1));
    case RecordPeriods.thisWeek:
      return PeriodRange(period, weekStart, dayOffset(1));
    case RecordPeriods.lastWeek:
      final w = DhakaTime.toDhaka(weekStart);
      return PeriodRange(period, DhakaTime.at(w.year, w.month, w.day - 7), weekStart);
    case RecordPeriods.thisMonth:
      return PeriodRange(period, monthStart, dayOffset(1));
    case RecordPeriods.lastMonth:
      return PeriodRange(period, DhakaTime.at(d.year, d.month - 1, 1), monthStart);
  }
  final m = RegExp(r'^month:(\d{4})-(\d{2})$').firstMatch(period)!;
  final y = int.parse(m.group(1)!), mo = int.parse(m.group(2)!);
  final back = (d.year - y) * 12 + (d.month - mo);
  if (back < 0 || back > RecordPeriods.maxMonthsBack) return null;
  final from = DhakaTime.at(y, mo, 1);
  final to = back == 0 ? dayOffset(1) : DhakaTime.at(y, mo + 1, 1);
  return PeriodRange(period, from, to);
}

const _monthsEn = ['january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', 'september', 'october', 'november', 'december'];
// Only abbreviations that are not everyday Banglish words ("jan", "mar").
const _monthShort = [null, 'feb', null, 'apr', null, null, null, 'aug', 'sept?', 'oct', 'nov', 'dec'];
const _monthsBn = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];

/// The period named in [raw] (any style), or null when none is named.
/// A named month means its latest occurrence ("in March" in December is
/// last March). "kal" in a spending question means yesterday: money
/// already spent.
String? recordPeriod(String raw, DateTime now) {
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase();
  bool has(String p) => RegExp(normalizeBangla(p)).hasMatch(t);
  if (has(r'last month|previous month|got[oa] ?ma(sh|s)|ager ma(sh|s)|গত মাস|আগের মাস|গেল মাস|gelo ma(sh|s)')) return RecordPeriods.lastMonth;
  if (has(r'last week|previous week|got[oa] ?(sh|s)opt?ah|ager (sh|s)opt?ah|গত সপ্তাহ|আগের সপ্তাহ|গেল সপ্তাহ')) return RecordPeriods.lastWeek;
  if (has(r'(last|past) (7|seven) days|got[oa] (7|saat|shat) din|গত (7|সাত) দিন')) return RecordPeriods.last7Days;
  if (has(r'this week|ei (sh|s)opt?ah|এই সপ্তাহ|e (sh|s)opt?ahe')) return RecordPeriods.thisWeek;
  if (has(r'(^|[^a-z])(yesterday|gotokal|gotkal|goto kal)([^a-z]|$)|গতকাল|গত কাল|(^|[^a-z])(kal|kalke)([^a-z]|$)|(?<![ঀ-৿])কাল(কে)?(?![ঀ-৿])')) {
    return RecordPeriods.yesterday;
  }
  if (has(r'(^|[^a-z])(today|aj|aaj|ajke|aajke)([^a-z]|$)|আজ')) return RecordPeriods.today;
  if (has(r'this month|ei ma(sh|s)|এই মাস|এ মাস|cholti ma(sh|s)|চলতি মাস')) return RecordPeriods.thisMonth;
  final d = DhakaTime.toDhaka(now);
  for (var i = 0; i < 12; i++) {
    final en = _monthsEn[i];
    // "may" is also a verb ("may I"): only "in May", "May e", "may mashe".
    final enHit = en == 'may'
        ? has(r'(in|of|during) may([^a-z]|$)|(^|[^a-z])may ?(e|te|mashe|mase|ma(sh|s)er)([^a-z]|$)')
        : has('(^|[^a-z])(${_monthShort[i] == null ? en : '${_monthShort[i]}|$en'})(e|te|er)?([^a-z]|\$)');
    final bn = _monthsBn[i];
    final bnHit = bn == 'মে' ? has(r'মে (মাস|মাসে|মাসের)|মে-তে|মে মাসে') : has(bn);
    if (enHit || bnHit) {
      final mo = i + 1;
      final y = mo > d.month ? d.year - 1 : d.year;
      if (y == d.year && mo == d.month) return RecordPeriods.thisMonth;
      if ((d.year - y) * 12 + (d.month - mo) == 1) return RecordPeriods.lastMonth;
      return RecordPeriods.month(y, mo);
    }
  }
  return null;
}

/// The arguments of a `query_records` call for [what], asked as [raw]: the
/// named period and (for spending) category, if any. Periods that the
/// older kinds already mean stay as those kinds, so "spent today" is still
/// `spent_today`.
Map<String, Object> recordQueryArgs(String what, String raw, DateTime now, {String? category}) {
  if (!periodQueries.contains(what)) return {'what': what};
  final period = recordPeriod(raw, now);
  return queryArgs(what, period, category);
}

/// [what], [period] and [category] normalised to `query_records` arguments.
Map<String, Object> queryArgs(String what, String? period, String? category) {
  var kind = what;
  String? p = period;
  if (_spentQueries.contains(kind)) {
    switch (p) {
      case RecordPeriods.today:
        kind = RecordQueries.spentToday;
        p = null;
      // "this week" has always meant the last 7 days for spending.
      case RecordPeriods.last7Days || RecordPeriods.thisWeek:
        kind = RecordQueries.spentWeek;
        p = null;
      case RecordPeriods.thisMonth || null:
        if (p == null && kind != RecordQueries.spentMonth) break; // the kind already says when
        kind = RecordQueries.spentMonth;
        p = null;
      default:
        kind = RecordQueries.spentMonth;
    }
  } else if (p == RecordPeriods.thisMonth) {
    p = null;
  }
  return {
    'what': kind,
    'period': ?p,
    if (category != null && _spentQueries.contains(kind)) 'category': category,
  };
}

/// The period a `query_records` call is about: its `period`, or the one
/// its kind has always meant.
String defaultPeriod(String what) => switch (what) {
      RecordQueries.spentToday => RecordPeriods.today,
      RecordQueries.spentWeek => RecordPeriods.last7Days,
      _ => RecordPeriods.thisMonth,
    };

/// Expenses and income in a range, read from the phone for one answer.
class PeriodRecords {
  const PeriodRecords({this.expenses = const [], this.incomes = const []});
  final List<Expense> expenses;
  final List<Income> incomes;
}

/// Reads the expenses and income between two instants (local, read-only).
typedef PeriodReader = Future<PeriodRecords> Function(DateTime from, DateTime to);

/// "In November", "yesterday", "last week (30 Nov – 6 Dec)"… in [lang].
String periodPhrase(PeriodRange r, DateTime now, String lang) {
  final en = lang == 'en';
  String month(DateTime t) => DateFormat('MMMM', lang).format(DhakaTime.toDhaka(t));
  String short(DateTime t) => localDigits(DateFormat('d MMM', lang).format(DhakaTime.toDhaka(t)), lang);
  switch (r.period) {
    case RecordPeriods.today:
      return en ? 'today' : 'আজ';
    case RecordPeriods.yesterday:
      return en ? 'yesterday' : 'গতকাল';
    case RecordPeriods.last7Days:
      return en ? 'in the last 7 days' : 'গত ৭ দিনে';
    case RecordPeriods.thisWeek:
      return en ? 'this week (since ${short(r.from)})' : 'এই সপ্তাহে (${short(r.from)} থেকে)';
    case RecordPeriods.lastWeek:
      final last = r.to.subtract(const Duration(hours: 12));
      return en ? 'last week (${short(r.from)} – ${short(last)})' : 'গত সপ্তাহে (${short(r.from)} – ${short(last)})';
    case RecordPeriods.thisMonth:
      return en ? 'this month' : 'এই মাসে';
  }
  final d = DhakaTime.toDhaka(now), f = DhakaTime.toDhaka(r.from);
  final name = f.year == d.year ? month(r.from) : '${month(r.from)} ${localDigits('${f.year}', lang)}';
  return en ? 'in $name' : '$name-এ';
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// The answer to [what] for [range], from [r] (already limited to the
/// range by the reader; filtered again here). [category]: an
/// [ExpenseCategory] wire name for spending questions.
String answerPeriodQuery(String what, PeriodRange range, PeriodRecords r, DateTime now, String lang, {String? category}) {
  final en = lang == 'en';
  String n(Object v) => en ? '$v' : toBanglaDigits('$v');
  String tk(int poisha) => Money.format(poisha, languageCode: lang);
  final when = periodPhrase(range, now, lang);
  final cat = category == null ? null : ExpenseCategory.fromWire(category);
  final catName = cat == null ? null : (en ? categoryNameEn(cat) : categoryNameBn(cat));
  final expenses = r.expenses.where((e) => range.contains(e.spentAt) && (cat == null || e.category == cat)).toList();
  String entries(int k) => en ? '${n(k)} ${k == 1 ? 'entry' : 'entries'}' : '${n(k)}টি';

  if (what == RecordQueries.incomeMonth) {
    final list = r.incomes.where((i) => range.contains(i.receivedAt)).toList();
    if (list.isEmpty) return en ? 'No income recorded $when.' : '$when কোনো আয় লেখা নেই।';
    final total = list.fold(0, (a, i) => a + i.amountPoisha);
    return en ? '${_cap(when)} you recorded ${tk(total)} in income (${entries(list.length)}).' : '$when মোট ${tk(total)} আয় লেখা আছে (${entries(list.length)})।';
  }
  if (what == RecordQueries.biggestExpense) {
    if (expenses.isEmpty) return en ? 'No expenses recorded $when.' : '$when কোনো খরচ লেখা নেই।';
    final top = expenses.reduce((a, b) => b.amountPoisha > a.amountPoisha ? b : a);
    final note = top.note.trim();
    final on = DhakaTime.formatDate(top.spentAt, lang);
    return en
        ? 'Your biggest expense $when was ${tk(top.amountPoisha)}${note.isEmpty ? '' : ' for "$note"'} on $on.'
        : '$when সবচেয়ে বড় খরচ ${tk(top.amountPoisha)}${note.isEmpty ? '' : ' ("$note")'}, $on।';
  }
  // Spending.
  if (expenses.isEmpty) {
    if (catName != null) return en ? 'No $catName expenses recorded $when.' : '$when $catName-এ কোনো খরচ লেখা নেই।';
    return en ? 'No expenses recorded $when.' : '$when কোনো খরচ লেখা নেই।';
  }
  final total = expenses.fold(0, (a, e) => a + e.amountPoisha);
  if (catName != null) {
    return en
        ? '${_cap(when)} you recorded ${tk(total)} on $catName (${entries(expenses.length)}).'
        : '$when $catName-এ মোট ${tk(total)} খরচ লেখা আছে (${entries(expenses.length)})।';
  }
  return en
      ? '${_cap(when)} you recorded ${tk(total)} in expenses (${entries(expenses.length)}).'
      : '$when মোট ${tk(total)} খরচ লেখা আছে (${entries(expenses.length)})।';
}

/// Said when a period can't be read (more than 12 months back, or malformed).
String periodDeclined(String lang) =>
    lang == 'en' ? 'I can only look back 12 months.' : 'আমি শুধু গত ১২ মাসের হিসাব দেখতে পারি।';
