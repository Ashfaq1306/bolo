import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/money.dart';
import '../../money/budgets_savings.dart';
import '../../money/local_finance.dart';
import '../../money/spending_insights.dart';
import '../../records/models.dart';
import '../../reminders/reminder_occurrence.dart';

/// Questions about the user's **own** records ("how much did I spend this
/// month?", "আজ কী কী কাজ আছে?", "which one should I do first?").
///
/// Answered on the phone from the local records, read-only. Nothing is sent
/// anywhere, nothing is written, and the numbers are the real ones (an empty
/// list is said as such, never guessed). Before v1.3 these questions were
/// sent to a Google search.
abstract final class RecordQueries {
  static const spentToday = 'spent_today';
  static const spentWeek = 'spent_week';
  static const spentMonth = 'spent_month';
  static const biggestExpense = 'biggest_expense';
  static const todayPlan = 'today_plan';

  /// v1.9.2: "what do I have tomorrow?", "কালকে আমার কী কী কাজ আছে?"
  static const tomorrowPlan = 'tomorrow_plan';
  static const tasks = 'tasks';
  static const reminders = 'reminders';
  static const prioritize = 'prioritize';
  static const owedToMe = 'owed_to_me';
  static const iOwe = 'i_owe';

  /// Finance v2: "how much did I earn this month?"
  static const incomeMonth = 'income_month';

  /// "how much of my food budget is left?", "am I over budget?"
  static const budgetStatus = 'budget_status';

  /// "how much have I saved?"
  static const savingsStatus = 'savings_status';

  /// v1.5: "where is my money going?", "am I spending more than last month?"
  static const spendingInsights = 'spending_insights';

  static const all = {
    spentToday, spentWeek, spentMonth, biggestExpense, todayPlan, tomorrowPlan, tasks, reminders, prioritize, owedToMe, iOwe,
    incomeMonth, budgetStatus, savingsStatus, spendingInsights,
  };
}

/// The records a question may look at. Built by [RecordsReader] from the
/// same repository the screens use (local Drift for guests).
class RecordsSnapshot {
  const RecordsSnapshot({this.reminders = const [], this.tasks = const [], this.expenses = const [], this.openLedger = const [], this.incomes = const [], this.budgets = const [], this.goals = const []});

  final List<Reminder> reminders;
  final List<TaskItem> tasks;

  /// Expenses since the start of last month (v1.5: for comparisons) or 7
  /// days ago, whichever is earlier.
  final List<Expense> expenses;
  final List<LedgerEntry> openLedger;

  /// This month's income (Finance v2, local).
  final List<Income> incomes;

  /// Budgets and savings goals (local).
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
}

typedef RecordsReader = Future<RecordsSnapshot> Function();

/// From when [RecordsReader] must read expenses: the start of last month
/// (spending insights compare with it), or 7 days ago if that is earlier.
DateTime expensesSince(DateTime now) {
  final d = DhakaTime.toDhaka(DhakaTime.startOfMonth(now));
  final lastMonth = DhakaTime.startOfMonth(DhakaTime.at(d.year, d.month - 1, 1, 12));
  final week = DhakaTime.startOfDay(now).subtract(const Duration(days: 6));
  return week.isBefore(lastMonth) ? week : lastMonth;
}

/// Which records question [raw] asks, or null.
/// Requests to *create* something ("remind me to check my expenses",
/// "lunch 250 taka") are never questions.
String? recordQuery(String raw) {
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase();
  bool has(String p) => RegExp(p).hasMatch(t);
  // Savings questions first: "how much did I save" has the word "save",
  // which below means creating something ("save Karim's number").
  if ((has(r'how much (have i|did i|i have) (saved|save)|saved so far|(what are|what.?s) my savings|my savings$|savings koto|koto taka (jomalam|jomiyechi|jomaisi|save korlam)|jomalam|জমালাম|জমিয়েছি|সঞ্চয় কত|সঞ্চয় কতো|কত টাকা জমা') ||
          (has(r'savings|সঞ্চয়') && has(r'koto|কত|how much|total'))) &&
      !has(r'\d|goal|লক্ষ্য|(^|[^a-z])(open|show|dekhao|kholo)([^a-z]|$)|দেখাও|খোলো')) {
    return RecordQueries.savingsStatus;
  }
  if (has(r'remind me|mone koriye|mone kori|মনে করি|add (a |an )?(task|expense)|(^|[^a-z])(set|create|save|lekho|likho)([^a-z]|$)|লিখে রাখ|যোগ কর')) {
    return null;
  }

  final spendWord = r'spen[dt]|spending|expenses?|khoroch|khorch|kharach|খরচ';
  // v1.5 insights: "where is my money going", "analyse my spending",
  // "গত মাসের চেয়ে কি বেশি খরচ করছি" (asked, never with an amount).
  if (!has(r'\d') && isSpendingInsightsQuestion(t)) return RecordQueries.spendingInsights;
  // Budgets and savings (asked, no amount): "how much of my food budget is
  // left", "am I over budget", "কত টাকা জমালাম", "amar savings koto".
  final budgetWord = r'budget|বাজেট|bajet';
  if (has(budgetWord) &&
      has(r'left|remain|over|exceed|how much|koto|কত|baki|বাকি|baire|বাইরে|পার হয়ে|ছাড়িয়ে|crossed|cross') &&
      !has(r'\d|meeting|মিটিং|hotel|হোটেল|phone|ফোন')) {
    return RecordQueries.budgetStatus;
  }
  // "how much did I earn this month", "এই মাসে কত আয় হলো", "ei mashe koto income holo"
  // (asked, with no amount: "salary 30000 pelam" is new income).
  if (has(r'(^|[^a-z])(earn|earned|income|inkam|aay|aai)([^a-z]|$)|ইনকাম|(?<![ঀ-৿])আয়(?![ঀ-৿])') &&
      has(r'how much|what.?s|what is|koto|কত|total|show|dekhao|দেখাও|bolo|বলো') &&
      !has(r'\d|tax|ট্যাক্স')) {
    return RecordQueries.incomeMonth;
  }
  final askWord = r'how much|how many|what|which|show|tell|total|koto|কত|ki ki|কী কী|কি কি|কোন|kon|dekhao|দেখাও|bolo|বলো|list';
  if (has(r'biggest|largest|highest|most expensive|sobcheye beshi|sob theke beshi|সবচেয়ে বেশি|সবচেয়ে বড়|sobcheye boro|boro khoroch|বড় খরচ') &&
      has(spendWord)) {
    return RecordQueries.biggestExpense;
  }
  // "how much did I spend", "koto khoroch holo", "এই মাসে কত টাকা খরচ"
  // (no amount in it: "lunch 250 taka khoroch" is a new expense).
  if (has(spendWord) && has(askWord) && !has(r'\d')) {
    if (has(r'(^|[^a-z])(aj|aaj|ajke|aajke|today)([^a-z]|$)|আজ')) return RecordQueries.spentToday;
    if (has(r'week|soptah|shoptah|সপ্তাহ|7 din|saat din|সাত দিন')) return RecordQueries.spentWeek;
    return RecordQueries.spentMonth;
  }
  if (has(
    r'which (one|task|thing)s? (should|do|shall) i (do|start)|what should i do first|(do|start) (with )?first|prioriti[sz]e|(age|aage|agey|আগে) (ki|kon ?ta|konta|কোনটা|কী|কি) (korbo|kori|করব|করি)|kon ?ta (age|aage|আগে) (korbo|kori)|কোনটা আগে করব|কোন কাজ আগে',
  )) {
    return RecordQueries.prioritize;
  }
  if (has(
    r'(who|kar|কার) .{0,15}(owes? me|kache .{0,10}pabo|কাছে .{0,10}পাব)|how much (am i |do i get |)owed|koto (taka )?pabo|কত (টাকা )?পাব|পাওনা কত|paona koto',
  )) {
    return RecordQueries.owedToMe;
  }
  if (has(
    r'how much do i owe|who do i owe|(kar|কার) .{0,15}(kache .{0,10}(debo|dibo|dite hobe)|কাছে .{0,10}(দেব|দিব|দিতে হবে))|koto (taka )?(debo|dibo|dite hobe)|কত (টাকা )?(দেব|দিব|দিতে হবে)|দেনা কত|dena koto',
  )) {
    return RecordQueries.iOwe;
  }
  final today = r'(^|[^a-z])(aj|aaj|ajke|aajke|today)([^a-z]|$)|আজ';
  // One day's list. "What did I do yesterday" / "কাল কী কাজ ছিল" is the past: not this.
  final asksDay = has(r'what (do|have) i (got |have )|what.?s (on |planned )?(for )?(today|tomorrow)|(my |the )(plan|schedule|agenda) (for )?(today|tomorrow)|plan for tomorrow|tomorrow.?s (plan|tasks|schedule|agenda)'
      r'|(ki|kii|কী|কি) (ki |কী |কি )?(kaj|কাজ|plan|প্ল্যান|korte hobe|করতে হবে|korbo|ache|আছে)|(plan|schedule|routine|প্ল্যান|পরিকল্পনা|রুটিন) (ki|কী|কি|bolo|বলো|dekhao|দেখাও)');
  if (asksDay && !has(r'chilo|silo|ছিল|did i|yesterday|gotokal|গতকাল|weather|abohawa|আবহাওয়া')) {
    if (has(r'(^|[^a-z])(kal|kalke|kalker|agamikal|tomorrow)([^a-z]|$)|(?<![ঀ-৿])(আগামী ?)?কাল(কে|কের)?(?![ঀ-৿])')) return RecordQueries.tomorrowPlan;
    if (has(today)) return RecordQueries.todayPlan;
  }
  // "plan my day", "আমার দিনটা সাজিয়ে দাও", "aajker plan ta bolo" (Plan v2):
  // today's plan from the user's own records, never an invented schedule.
  if (has(
    r'plan (out )?my day|organi[sz]e my day|help me (plan|organi[sz]e) (my day|today)|what does my day look like|what.?s my day (like|look like)|what should i (get )?(do|done) today'
    r'|দিনটা (একটু )?(গুছিয়ে|সাজিয়ে)|দিনের (প্ল্যান|পরিকল্পনা)|(আজকের|আজ) .{0,12}(পরিকল্পনা|প্ল্যান|শিডিউল|রুটিন)|সারাদিন (কী|কি) (কী|কি)'
    r'|din ?ta (guchiye|gusiye|sajiye|plan)|diner plan|(aajker|ajker|aajke|ajke|aaj|aj) .{0,15}(plan|schedule|routine)|sharadin ki ki|(aaj|aj|ajke|aajke) .{0,10}ki ki (korbo|korte hobe)',
  )) {
    return RecordQueries.todayPlan;
  }
  if (has(
        r'what (do|have) i (got |have |need )?(to do|planned|on)|what.?s (on |planned )?(for )?(today|my (plan|schedule|agenda|day))|my (plan|schedule|agenda) (for )?today|plan for today|today.?s (plan|tasks|schedule|agenda)|(ki|kii|কী|কি) (ki |কী |কি )?(kaj|কাজ|plan|প্ল্যান)',
      ) &&
      has(today)) {
    return RecordQueries.todayPlan;
  }
  if (has(
    r'(my|show|list|pending|open|what|ki ki|কী কী|কি কি|amar|আমার) .{0,12}(tasks|to-?dos?|kaj(er list)?|কাজ(ের তালিকা)?)( ?(gula|gulo|guli|গুলো|গুলি|গুলা))?( baki| ache| বাকি| আছে| dekhao| bolo| দেখাও| বলো)?$|কী কাজ বাকি|ki kaj baki',
  )) {
    return RecordQueries.tasks;
  }
  if (has(r'(my|show|list|upcoming|what|ki ki|কী কী|কি কি|amar|আমার) .{0,12}(reminders|রিমাইন্ডার)')) return RecordQueries.reminders;
  return null;
}

/// "Insights on my spending", "where is my money going", "খরচের বিশ্লেষণ",
/// "taka kothay jacche", "spending more than last month?". [t]: lower-cased,
/// normalized, ASCII digits.
bool isSpendingInsightsQuestion(String t) {
  bool has(String p) => RegExp(normalizeBangla(p)).hasMatch(t);
  const money = r'spen[dt]|spending|expenses?|money|khoroch|khorch|kharach|taka|খরচ|টাকা';
  if (has(r'insights?|analy[sz]e|analysis|analyses|breakdown|bishleshon|bisleshon|bisleshan|বিশ্লেষণ|অ্যানালাইসিস|এনালাইসিস') && has(money)) return true;
  if (has(r'spending (pattern|habit|trend)s?|how am i doing with (my )?money|where (is|does|did) (all |most of |the )?(my )?money (go|going|gone|went)|where.{0,20}my money (is )?(going|goes|go)')) return true;
  // "taka kothay (beshi) jacche", "টাকা কোথায় যাচ্ছে", "কোথায় বেশি খরচ"
  if (has(r'(taka|টাকা).{0,20}(kothay|kothai|কোথায়).{0,15}(jacche|jay|jaay|gelo|যাচ্ছে|যায়|গেল)|(kothay|kothai|কোথায়) (beshi|sobcheye beshi|বেশি|সবচেয়ে বেশি) (khoroch|khorch|খরচ)')) return true;
  // Compared with last month: "gotomasher cheye beshi khoroch", "more than last month".
  final lastMonth = has(r'last month|previous month|got[oa] ?ma(sh|s)(er|e)?|ager ma(sh|s)(er|e)?|গত মাস|আগের মাস');
  final compare = has(r'more|less|than|compar|cheye|theke|tulonay|tulona|beshi|kom|চেয়ে|থেকে|তুলনায়|তুলনা|বেশি|কম');
  return lastMonth && compare && has(r'spen[dt]|spending|expenses?|khoroch|khorch|kharach|খরচ');
}

/// The spoken/shown answer for [what], computed from [s]. [lang] is 'bn' or 'en'.
String answerRecordQuery(String what, RecordsSnapshot s, DateTime now, String lang) {
  final en = lang == 'en';
  String n(Object v) => en ? '$v' : toBanglaDigits('$v');
  String tk(int poisha) => Money.format(poisha, languageCode: lang);
  String time(DateTime t) => DhakaTime.formatTime(t, lang);
  String date(DateTime t) => DhakaTime.formatDate(t, lang);
  final dayStart = DhakaTime.startOfDay(now);
  final dayEnd = DhakaTime.endOfDay(now);
  final monthStart = DhakaTime.startOfMonth(now);
  bool today(DateTime t) => !t.isBefore(dayStart) && t.isBefore(dayEnd);
  String more(int rest) => rest <= 0 ? '' : (en ? ', and ${n(rest)} more' : ', আরও ${n(rest)}টি');

  int sum(Iterable<Expense> e) => e.fold(0, (a, x) => a + x.amountPoisha);

  switch (what) {
    case RecordQueries.budgetStatus:
      if (s.budgets.isEmpty) {
        return en ? "You haven't set a budget yet. Say 'set a budget' to open Budgets." : "এখনো কোনো বাজেট ঠিক করা হয়নি। 'বাজেট ঠিক করো' বললে বাজেট খুলে দেব।";
      }
      final month = s.expenses.where((e) => !e.spentAt.isBefore(monthStart)).toList();
      final progress = BudgetProgress.forMonth(s.budgets, month)
        ..sort((a, b) => b.share.compareTo(a.share)); // the tightest first
      String name(BudgetProgress p) => p.budget.category == null
          ? (en ? 'All spending' : 'সব খরচ')
          : (en ? _categoryEn[p.budget.category!]! : _categoryBn[p.budget.category!]!);
      String line(BudgetProgress p) => p.state == BudgetState.over
          ? (en ? '${name(p)}: over by ${tk(-p.remainingPoisha)}' : '${name(p)}: ${tk(-p.remainingPoisha)} বেশি খরচ')
          : (en ? '${name(p)}: ${tk(p.remainingPoisha)} left of ${tk(p.budget.limitPoisha)}' : '${name(p)}: ${tk(p.budget.limitPoisha)}-এর মধ্যে বাকি ${tk(p.remainingPoisha)}');
      final shown = progress.take(3).map(line).join(en ? '. ' : '। ');
      return '$shown${more(progress.length - 3)}${en ? '.' : '।'}';

    case RecordQueries.spendingInsights:
      return SpendingInsights.compute(now: now, expenses: s.expenses, incomes: s.incomes, budgets: s.budgets).describe(lang);

    case RecordQueries.savingsStatus:
      if (s.goals.isEmpty) return en ? 'You have no savings goals yet.' : 'এখনো কোনো সঞ্চয়ের লক্ষ্য নেই।';
      final total = s.goals.fold(0, (a, g) => a + g.savedPoisha);
      final parts = s.goals.take(3).map((g) => en ? '${g.name}: ${tk(g.savedPoisha)} of ${tk(g.targetPoisha)}' : '${g.name}: ${tk(g.targetPoisha)}-এর মধ্যে ${tk(g.savedPoisha)}').join(', ');
      return en
          ? 'You have saved ${tk(total)} in total. $parts${more(s.goals.length - 3)}.'
          : 'মোট ${tk(total)} জমেছে। $parts${more(s.goals.length - 3)}।';

    case RecordQueries.incomeMonth:
      final list = s.incomes.where((i) => !i.receivedAt.isBefore(monthStart)).toList();
      if (list.isEmpty) return en ? 'No income recorded this month.' : 'এ মাসে কোনো আয় লেখা নেই।';
      final total = list.fold(0, (a, i) => a + i.amountPoisha);
      return en
          ? 'Income recorded this month: ${tk(total)} (${n(list.length)} ${list.length == 1 ? 'entry' : 'entries'}).'
          : 'এ মাসে মোট ${tk(total)} আয় লেখা আছে (${n(list.length)}টি)।';

    case RecordQueries.spentToday:
      final list = s.expenses.where((e) => today(e.spentAt)).toList();
      if (list.isEmpty) return en ? 'You have no expenses recorded today.' : 'আজ কোনো খরচ লেখা নেই।';
      return en
          ? "Today's recorded expenses: ${tk(sum(list))} (${n(list.length)} ${list.length == 1 ? 'entry' : 'entries'})."
          : 'আজ মোট ${tk(sum(list))} খরচ লেখা আছে (${n(list.length)}টি)।';

    case RecordQueries.spentWeek:
      final from = dayStart.subtract(const Duration(days: 6));
      final list = s.expenses.where((e) => !e.spentAt.isBefore(from)).toList();
      if (list.isEmpty) return en ? 'No expenses recorded in the last 7 days.' : 'গত ৭ দিনে কোনো খরচ লেখা নেই।';
      return en
          ? 'In the last 7 days you recorded ${tk(sum(list))} in expenses (${n(list.length)} entries).'
          : 'গত ৭ দিনে মোট ${tk(sum(list))} খরচ লেখা আছে (${n(list.length)}টি)।';

    case RecordQueries.spentMonth:
      final list = s.expenses.where((e) => !e.spentAt.isBefore(monthStart)).toList();
      if (list.isEmpty) return en ? 'You have no expenses recorded this month.' : 'এই মাসে কোনো খরচ লেখা নেই।';
      return en
          ? 'This month you recorded ${tk(sum(list))} in expenses (${n(list.length)} ${list.length == 1 ? 'entry' : 'entries'}).'
          : 'এই মাসে মোট ${tk(sum(list))} খরচ লেখা আছে (${n(list.length)}টি)।';

    case RecordQueries.biggestExpense:
      final list = s.expenses.where((e) => !e.spentAt.isBefore(monthStart)).toList();
      if (list.isEmpty) return en ? 'You have no expenses recorded this month.' : 'এই মাসে কোনো খরচ লেখা নেই।';
      final top = list.reduce((a, b) => b.amountPoisha > a.amountPoisha ? b : a);
      final what = top.note.trim().isEmpty ? '' : (en ? ' for "${top.note.trim()}"' : ' ("${top.note.trim()}")');
      return en
          ? 'Your biggest expense this month was ${tk(top.amountPoisha)}$what on ${date(top.spentAt)}.'
          : 'এই মাসের সবচেয়ে বড় খরচ ${tk(top.amountPoisha)}$what, ${date(top.spentAt)}।';

    case RecordQueries.tomorrowPlan:
      final day = DhakaTime.startOfDay(dayEnd.add(const Duration(hours: 12)));
      final after = DhakaTime.endOfDay(day);
      final rem = [
        for (final r in s.reminders)
          if (!r.done && occurrenceOn(r, day) != null) (r, occurrenceOn(r, day)!),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      final due = s.tasks.where((t) => !t.done && t.dueAt != null && !t.dueAt!.isBefore(day) && t.dueAt!.isBefore(after)).toList();
      if (rem.isEmpty && due.isEmpty) return en ? 'Nothing is planned for tomorrow in Bolo.' : 'আগামীকালের জন্য বলোতে কিছু লেখা নেই।';
      final parts = <String>[
        for (final (r, at) in rem.take(3)) en ? '${time(at)} ${r.title}' : '${time(at)}-এ ${r.title}',
        for (final t in due.take(3)) t.title,
      ];
      final rest = rem.length + due.length - parts.length;
      return en ? 'Tomorrow: ${parts.join('; ')}${more(rest)}.' : 'আগামীকাল: ${parts.join('; ')}${more(rest)}।';

    case RecordQueries.todayPlan:
      // Repeating reminders ring today too, at their own time (F7).
      final rem = [
        for (final r in s.reminders)
          if (!r.done && occurrenceOn(r, now) != null) (r, occurrenceOn(r, now)!),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      final due = s.tasks.where((t) => !t.done && t.dueAt != null && t.dueAt!.isBefore(dayEnd)).toList();
      if (rem.isEmpty && due.isEmpty) {
        return en ? 'Nothing is planned for today in Bolo.' : 'আজকের জন্য বলোতে কিছু লেখা নেই।';
      }
      final parts = <String>[
        for (final (r, at) in rem.take(3)) en ? '${time(at)} ${r.title}' : '${time(at)}-এ ${r.title}',
        for (final t in due.take(3)) t.title,
      ];
      final rest = rem.length + due.length - parts.length;
      return en ? 'Today: ${parts.join('; ')}${more(rest)}.' : 'আজ: ${parts.join('; ')}${more(rest)}।';

    case RecordQueries.tasks:
      final open = s.tasks.where((t) => !t.done).toList();
      if (open.isEmpty) return en ? 'You have no open tasks.' : 'কোনো কাজ বাকি নেই।';
      final names = open.take(3).map((t) => t.title).join(', ');
      return en
          ? 'You have ${n(open.length)} open ${open.length == 1 ? 'task' : 'tasks'}: $names${more(open.length - 3)}.'
          : '${n(open.length)}টি কাজ বাকি: $names${more(open.length - 3)}।';

    case RecordQueries.reminders:
      final next = [
        for (final r in s.reminders)
          if (!r.done && nextOccurrence(r, now) != null) (r, nextOccurrence(r, now)!),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      if (next.isEmpty) return en ? 'You have no upcoming reminders.' : 'সামনে কোনো রিমাইন্ডার নেই।';
      final items = next.take(3).map((e) => '${e.$1.title} (${date(e.$2)} ${time(e.$2)})').join(', ');
      return en ? 'Upcoming reminders: $items${more(next.length - 3)}.' : 'সামনের রিমাইন্ডার: $items${more(next.length - 3)}।';

    case RecordQueries.prioritize:
      final open = s.tasks.where((t) => !t.done).toList();
      if (open.isEmpty) return en ? 'You have no open tasks to choose from.' : 'বেছে নেওয়ার মতো কোনো কাজ বাকি নেই।';
      final ranked = rankTasks(open, now);
      final first = ranked.first;
      final why = _reason(first, now, en, date);
      return en
          ? 'I\'d start with "${first.title}"$why. This is based only on due dates and the important mark.'
          : 'আমি আগে "${first.title}" করতে বলব$why। এটা শুধু শেষ তারিখ আর "জরুরি" চিহ্ন দেখে বলা।';

    case RecordQueries.owedToMe || RecordQueries.iOwe:
      final dir = what == RecordQueries.owedToMe ? LedgerDirection.receivable : LedgerDirection.payable;
      final list = s.openLedger.where((e) => !e.settled && e.direction == dir).toList()..sort((a, b) => b.amountPoisha.compareTo(a.amountPoisha));
      if (list.isEmpty) {
        return dir == LedgerDirection.receivable
            ? (en ? 'Nobody owes you anything in Bolo.' : 'বলোতে কারও কাছে কোনো পাওনা লেখা নেই।')
            : (en ? "You don't owe anyone anything in Bolo." : 'বলোতে কারও কাছে কোনো দেনা লেখা নেই।');
      }
      final total = list.fold(0, (a, e) => a + e.amountPoisha);
      final people = list.take(3).map((e) => '${e.person} ${tk(e.amountPoisha)}').join(', ');
      return dir == LedgerDirection.receivable
          ? (en ? 'People owe you ${tk(total)} in total: $people${more(list.length - 3)}.' : 'মোট পাওনা ${tk(total)}: $people${more(list.length - 3)}।')
          : (en ? 'You owe ${tk(total)} in total: $people${more(list.length - 3)}.' : 'মোট দেনা ${tk(total)}: $people${more(list.length - 3)}।');
  }
  return en ? "Sorry, I can't answer that yet." : 'দুঃখিত, এটা এখনো বলতে পারি না।';
}

/// Overdue first, then due soonest, then marked important, then the rest.
/// Deterministic, so the same list always gives the same advice.
List<TaskItem> rankTasks(List<TaskItem> open, DateTime now) {
  int bucket(TaskItem t) {
    final due = t.dueAt;
    if (due != null && due.isBefore(DhakaTime.startOfDay(now))) return 0; // overdue
    if (due != null && due.isBefore(DhakaTime.endOfDay(now))) return 1; // today
    if (t.highPriority) return 2;
    if (due != null) return 3;
    return 4;
  }

  final list = [...open];
  list.sort((a, b) {
    final c = bucket(a).compareTo(bucket(b));
    if (c != 0) return c;
    final p = (b.highPriority ? 1 : 0).compareTo(a.highPriority ? 1 : 0);
    if (p != 0) return p;
    final ad = a.dueAt, bd = b.dueAt;
    if (ad != null && bd != null) return ad.compareTo(bd);
    if (ad != null) return -1;
    if (bd != null) return 1;
    return a.title.compareTo(b.title);
  });
  return list;
}

String _reason(TaskItem t, DateTime now, bool en, String Function(DateTime) date) {
  final due = t.dueAt;
  if (due != null && due.isBefore(DhakaTime.startOfDay(now))) return en ? ': it is overdue (due ${date(due)})' : ', কারণ এটার সময় পেরিয়ে গেছে (${date(due)})';
  if (due != null && due.isBefore(DhakaTime.endOfDay(now))) return en ? ': it is due today' : ', কারণ এটা আজকের মধ্যে করতে হবে';
  if (t.highPriority) return en ? ': you marked it important' : ', কারণ এটা জরুরি চিহ্নিত';
  if (due != null) return en ? ': it is due next (${date(due)})' : ', কারণ এটার শেষ তারিখ সবচেয়ে কাছে (${date(due)})';
  return '';
}

// Category names for spoken answers (reply language, not the app language).
const _categoryEn = {
  ExpenseCategory.food: 'Food', ExpenseCategory.transport: 'Transport', ExpenseCategory.bills: 'Bills',
  ExpenseCategory.shopping: 'Shopping', ExpenseCategory.health: 'Health', ExpenseCategory.education: 'Education',
  ExpenseCategory.mobileRecharge: 'Mobile recharge', ExpenseCategory.family: 'Family', ExpenseCategory.other: 'Other',
};
const _categoryBn = {
  ExpenseCategory.food: 'খাবার', ExpenseCategory.transport: 'যাতায়াত', ExpenseCategory.bills: 'বিল',
  ExpenseCategory.shopping: 'কেনাকাটা', ExpenseCategory.health: 'স্বাস্থ্য', ExpenseCategory.education: 'শিক্ষা',
  ExpenseCategory.mobileRecharge: 'মোবাইল রিচার্জ', ExpenseCategory.family: 'পরিবার', ExpenseCategory.other: 'অন্যান্য',
};
