import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/money.dart';
import '../../money/local_finance.dart';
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
  static const tasks = 'tasks';
  static const reminders = 'reminders';
  static const prioritize = 'prioritize';
  static const owedToMe = 'owed_to_me';
  static const iOwe = 'i_owe';

  /// Finance v2: "how much did I earn this month?"
  static const incomeMonth = 'income_month';

  static const all = {spentToday, spentWeek, spentMonth, biggestExpense, todayPlan, tasks, reminders, prioritize, owedToMe, iOwe, incomeMonth};
}

/// The records a question may look at. Built by [RecordsReader] from the
/// same repository the screens use (local Drift for guests).
class RecordsSnapshot {
  const RecordsSnapshot({this.reminders = const [], this.tasks = const [], this.expenses = const [], this.openLedger = const [], this.incomes = const []});

  final List<Reminder> reminders;
  final List<TaskItem> tasks;

  /// Expenses since the start of the month or 7 days ago, whichever is earlier.
  final List<Expense> expenses;
  final List<LedgerEntry> openLedger;

  /// This month's income (Finance v2, local).
  final List<Income> incomes;
}

typedef RecordsReader = Future<RecordsSnapshot> Function();

/// From when [RecordsReader] must read expenses.
DateTime expensesSince(DateTime now) {
  final month = DhakaTime.startOfMonth(now);
  final week = DhakaTime.startOfDay(now).subtract(const Duration(days: 6));
  return week.isBefore(month) ? week : month;
}

/// Which records question [raw] asks, or null.
/// Requests to *create* something ("remind me to check my expenses",
/// "lunch 250 taka") are never questions.
String? recordQuery(String raw) {
  final t = toAsciiDigits(normalizeBangla(raw)).toLowerCase();
  bool has(String p) => RegExp(p).hasMatch(t);
  if (has(r'remind me|mone koriye|mone kori|মনে করি|add (a |an )?(task|expense)|(^|[^a-z])(set|create|save|lekho|likho)([^a-z]|$)|লিখে রাখ|যোগ কর')) {
    return null;
  }

  final spendWord = r'spen[dt]|spending|expenses?|khoroch|khorch|kharach|খরচ';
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
