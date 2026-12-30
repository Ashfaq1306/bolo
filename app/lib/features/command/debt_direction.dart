/// Who owes whom, read from a sentence (docs/14 § 14.14).
///
/// The v1.3 parser decided direction by keyword *presence*, which reversed
/// debts: "owe" matched inside "b-orr-OWE-d" ("Karim borrowed … from me" →
/// "I owe Karim"), and "পাব" ("*I* will get") matched inside "পাবে" ("*he*
/// will get"). This module instead looks at **who is the subject and who is
/// "me"** for each verb (lend/borrow, owe, get, give) in Bangla, Banglish and
/// English, and follows four rules:
///
/// 1. A negated sentence ("hasn't returned", "ফেরত দেয়নি", "shodh kori nai")
///    is never a debt or a repayment.
/// 2. A repayment ("paid back", "ফেরত দিল", "shodh korlam") is a settlement.
/// 3. Direction comes only from explicit signals. Signals for both
///    directions, or a debt word with no direction ("Karim 500 taka dhar"),
///    give [DebtKind.unclear]: Bolo asks who owes whom and never guesses.
/// 4. Weak signals (give / get verbs: "dite hobe", "pabe", "has to give me")
///    count only together with an amount or the word taka, so tasks like
///    "assignment jama dite hobe" are not debts.
///
/// Input: lower-case text with ASCII digits and normalised Bangla (as in the
/// on-device parser).
library;

enum DebtKind {
  /// They owe me (আমি পাব).
  receivable,

  /// I owe them (আমি দেব).
  payable,

  /// A repayment of an existing debt.
  settle,

  /// A debt whose direction can't be told: ask, never guess.
  unclear,

  /// "didn't borrow", "hasn't returned yet": no record at all.
  negated,
}

bool _has(String t, String pattern) => RegExp(pattern).hasMatch(t);

// ---- vocabulary ----------------------------------------------------------

/// Words that make a sentence about a debt at all.
const _debtWords =
    r'(^|[^a-z])(loan|loaned|debt|borrow|borrowed|lend|lent|owe|owes|owed|owing|dhar|dhaar|rin|lenden|paona|dena)([^a-z]|$)'
    r'|ধার|ঋণ|লেনদেন|পাওনা|দেনা'
    // "an account with X": "jamal er sathe 1500 takar hisab"
    r'|(sathe|with) .{0,30}(hisab|lenden)|সাথে .{0,30}(হিসাব|লেনদেন)';

const _repayment =
    r'paid (me )?back|pay(ing)? back|repaid|repay|returned|gave (me )?back|settled|cleared'
    r'|(^|[^a-z])(ferot|shodh|sodh|shod)([^a-z]|$)|ফেরত|শোধ|পরিশোধ';

/// Negation, in the three styles. Bangla verbs take "-নি" ("দেয়নি", "নিইনি").
const _negation =
    r"(^|[^a-z])(didn.?t|did not|haven.?t|have not|hasn.?t|has not|never|not yet|isn.?t|doesn.?t|don.?t|won.?t|no longer|nai|nei|ni)([^a-z]|$)"
    r'|(dey|dei|kori|korini|niini|nei) ?(nai|ni)([^a-z]|$)'
    r'|[ঀ-৿]নি(?![ঀ-৿])|(?<![ঀ-৿])(নাই|নেই|না)(?![ঀ-৿])';

// They owe me.
const _strongReceivable = [
  r'(^|[^a-z])owes? me([^a-z]|$)', r'owed to me', r"(^|[^a-z])i(.m| am) owed", r'(^|[^a-z])from me([^a-z]|$)',
  r'(^|[^a-z])i (have )?(lent|loaned)([^a-z]|$)', r'(^|[^a-z])i gave .{0,25}loan',
  // Banglish: lent by me / taken from me / my receivable
  r'(dhar|loan|rin) (dilam|disi|diyechi|diyeci|dichi|dilm)([^a-z]|$)', r'amar kach(e)? theke', r'(^|[^a-z])paona([^a-z]|$)',
  // Bangla
  r'ধার দিলাম|ধার দিয়েছি|ধার দিছি|ধার দিসি', 'আমার কাছ থেকে', 'পাওনা',
];

// I owe them.
const _strongPayable = [
  r'(^|[^a-z])i owe([^a-z]|$)', r'(^|[^a-z])owe (money |\d+ ?(taka|tk)? )?to([^a-z]|$)', r'(^|[^a-z])(lent|loaned) me([^a-z]|$)',
  r'(^|[^a-z])i (have )?borrowed([^a-z]|$)', r'(^|[^a-z])i (took|got) .{0,25}loan',
  // Banglish
  r'(dhar|loan|rin) (nilam|nisi|niyechi|niyeci|nichi|nilm)([^a-z]|$)', r'amake .{0,30}(dhar|loan) (dilo|dise|diyeche|dilen|dila|dyse)([^a-z]|$)',
  r'(^|[^a-z])dena([^a-z]|$)',
  // Bangla
  r'ধার নিলাম|ধার নিয়েছি|ধার নিছি|ধার নিসি', r'আমাকে .{0,30}ধার (দিল|দিলো|দিয়েছে|দিছে|দিসে|দিলেন)', 'দেনা',
];

// Weak: need an amount or "taka" in the sentence.
const _weakReceivable = [
  r'(has|have|needs?|must|should|will) (to )?(give|pay|return) me([^a-z]|$)',
  r'(^|[^a-z])(ami .{0,40})?(pabo|pai)([^a-z]|$)',
  r'amake .{0,30}(dibe|debe|diben|deben|dite hobe|ferot dibe)([^a-z]|$)',
  r'(^|[^ঀ-৿])(পাব|পাবো|পাই)(?![ঀ-৿])',
  r'আমাকে .{0,30}(দিবে|দেবে|দিবেন|দেবেন|দিতে হবে)(?![ঀ-৿])',
];

const _weakPayable = [
  r'(^|[^a-z])i (have|need|must|got) to (give|pay|return)([^a-z]|$)',
  r'amar kache .{0,30}(pabe|pay|pae|paibe|paben|pan)([^a-z]|$)',
  r'(^|[^a-z])(ke|k) .{0,30}(dite hobe|debo|dibo|dewa lagbe)([^a-z]|$)',
  r'আমার কাছে .{0,30}(পায়|পাবে|পাবেন)(?![ঀ-৿])',
  // "X-কে … দেব" (I'll give X), but not "আমাকে … দেবে" (X will give me).
  r'(?<!আমা)(কে|রে) .{0,30}(দিতে হবে|দেব|দিব|দেবো|দিবো)(?![ঀ-৿])',
];

/// A record of a debt / repayment, or null when the sentence isn't about one.
DebtKind? classifyDebt(String t, {required bool hasAmount}) {
  final debtWord = _has(t, _debtWords);
  final repay = _has(t, _repayment);
  final money = hasAmount || _has(t, r'(^|[^a-z])(taka|tk)([^a-z]|$)|টাকা|৳');

  bool any(List<String> ps) => ps.any((p) => _has(t, p));
  // "Karim gave back / returned …" must not count as "gave me".
  final strongR = any(_strongReceivable);
  final strongP = any(_strongPayable);
  final weakR = money && any(_weakReceivable);
  final weakP = money && any(_weakPayable);

  final aboutDebt = debtWord || repay || strongR || strongP || weakR || weakP;
  if (!aboutDebt) return null;

  // 1. Negated: nothing to record (and never a settlement).
  if (_has(t, _negation)) return DebtKind.negated;

  // 2. Repayments.
  if (repay && !_has(t, r'ferot dibe|ফেরত দিবে|ফেরত দেবে|will (pay|give) .{0,10}back')) return DebtKind.settle;

  // 3. Direction from explicit signals only.
  final r = strongR || (!strongP && weakR);
  final p = strongP || (!strongR && weakP);
  if (r && !p) return DebtKind.receivable;
  if (p && !r) return DebtKind.payable;
  if (r && p) return DebtKind.unclear;
  // A debt word without a direction ("loan with Karim", "Karim 500 taka dhar").
  return debtWord ? DebtKind.unclear : null;
}

/// Who was given money when neither a loan nor a reason is said: "Kamal ke
/// 500 taka diyechilam", "I gave Kamal 500", "কামালকে ৫০০ টাকা দিয়েছিলাম".
/// It may be a loan or money spent, so Bolo asks (v1.9.2; before, it was
/// filed as an expense). Null when it isn't that kind of sentence.
String? gavePerson(String raw, String t) {
  if (_has(t, _debtWords) || _has(t, _repayment) || _has(t, _negation)) return null;
  String cap(String n) => n[0].toUpperCase() + n.substring(1);
  final en = RegExp(r'^i gave ([a-z]{3,}) (?:৳ ?)?\d|^i gave (?:৳ ?)?\d+ ?(?:taka|tk)? to ([a-z]{3,})(?: |$)').firstMatch(t);
  final latin = en?.group(1) ?? en?.group(2) ?? RegExp(r'(?:^|\s)([a-z]{3,}) (?:bhai |vai |apu )?ke \d+ ?(?:k |hajar |taka |tk )*(?:diyechilam|diyesilam|disilam|dichilam|diyechi)(?:[^a-z]|$)').firstMatch(t)?.group(1);
  if (latin != null) return const {'him', 'her', 'them', 'the', 'take', 'oke', 'amma', 'ammu', 'abbu', 'mom', 'dad'}.contains(latin) ? null : cap(latin);
  final bn = RegExp(r'(?:^|\s)([ঀ-৿]{2,}?)কে \d+ ?(?:হাজার |টাকা )*(?:দিয়েছিলাম|দিয়েছি|দিছিলাম|দিসিলাম)(?![ঀ-৿])').firstMatch(t)?.group(1);
  return bn == null || const {'আমা', 'তা', 'ও', 'আম্মু', 'আব্বু', 'মা', 'বাবা'}.contains(bn) ? null : bn;
}

/// The answer to "will they pay it back, or was it spending?".
/// True: a loan. False: spending. Null: neither was said.
bool? answerLoan(String t) {
  if (_has(t, r"(^|[^a-z])(no|na|nah|spent|spending|expense|khoroch|gift|upohar|won.?t)([^a-z]|$)|খরচ|উপহার|(?<![ঀ-৿])(না|নাহ)(?![ঀ-৿])")) return false;
  if (_has(t, r'(^|[^a-z])(yes|yeah|loan|lent|dhar|ferot|back|ha|hae|hya|pabo|owes?)([^a-z]|$)|হ্যাঁ|হ্যা|ধার|ফেরত|পাব')) return true;
  return null;
}

/// The amount repaid in a partial repayment: "200 of the 500" → 200,
/// "1000 er moddhe 400" / "৫০০ টাকার মধ্যে ২০০" → 400 / 200. Null if not partial.
double? partialRepaymentAmount(String t) {
  final of = RegExp(r'(\d+(?:\.\d+)?)\s*(?:taka|tk)?\s+(?:out )?of (?:the |my |his |her )?(\d+(?:\.\d+)?)').firstMatch(t);
  if (of != null) return double.parse(of.group(1)!);
  final within = RegExp(r'(\d+(?:\.\d+)?)\s*(?:taka|tk|টাকা)?\s*(?:er|r|এর|র|ার)?\s*(?:moddhe|modhye|মধ্যে)\s+(\d+(?:\.\d+)?)').firstMatch(t);
  if (within != null) return double.parse(within.group(2)!);
  return null;
}

/// A short answer to "Who owes whom?": receivable, payable, or null.
DebtKind? answerDirection(String t) {
  if (_has(
        t,
        r'(^|[^a-z])(i owe|ami debo|ami dibo|ami dite|ami dena|i have to (pay|give)|i borrowed|amar dena)([^a-z]|$)|আমি দেব|আমি দিব|আমি দেবো|আমার দেনা|আমি ধার নিয়েছি',
      ) &&
      !_has(t, r'owes? me|(^|[^a-z])to me|ami pabo|আমি পাব')) {
    return DebtKind.payable;
  }
  if (_has(t, r'owes? me|(he|she|they) owe|ami pabo|(^|[^a-z])pabo([^a-z]|$)|amar paona|amake dibe|আমি পাব|আমার পাওনা|আমাকে দেবে|আমাকে দিবে|i lent')) {
    return DebtKind.receivable;
  }
  return null;
}

/// Who the debt is with: "Karim borrowed…", "I owe Rina", "সুমনকে…",
/// "রিনার কাছে…", "rahim er kache…". Null when no name is found.
String? debtPerson(String raw, String t) {
  const stop = {
    'borrowed',
    'lent',
    'loaned',
    'owes',
    'got',
    'received',
    'me',
    'the',
    'my',
    'money',
    'back',
    'him',
    'her',
    'them',
    'his',
    'a',
    'an',
    'it',
    'ami',
    'amar',
    'amake',
    'tar',
    'taka',
    'tk',
    'loan',
    'debt',
    'dhar',
    'from',
    'with',
    'yet',
    'any',
    'kono',
    'ekhono',
    'kach',
    'kache',
    'theke',
    'sathe',
    'bhai',
    'apu',
    'vai',
    'pay',
    'paid',
    'give',
    'gave',
    'return',
    'returned',
    'repay',
    'repaid',
    'owe',
    'lend',
    'borrow',
    'took',
    'need',
    'have',
  };
  String? ok(String? n) => n == null || stop.contains(n) || n.length < 3 ? null : n[0].toUpperCase() + n.substring(1);
  final latin = <RegExp>[
    RegExp(r'^([a-z]{3,}) (?:borrowed|took|lent|loaned|owes|has|have|paid|returned|gave|will|should|must|needs?|amar|amake|ke|er|r|\d)'),
    // Lookahead so matches can overlap: "to pay Nadia" also tries "pay Nadia".
    RegExp(r'(?:from|to|with|owe|lent|loaned|repaid|paid back|pay|give|gave|returned) (?=([a-z]{3,}))'),
    RegExp(r'([a-z]{3,}) (?:er|r) (?:kach|kache|sathe|\d|taka|dhar)'),
    RegExp(r'([a-z]{3,}) (?:bhai |apu |vai )?(?:ke|k) '),
    // "debt 700 taka Tanvir": the name last.
    RegExp(r'(?:taka|tk|\d) ([a-z]{3,})$'),
  ];
  for (final re in latin) {
    for (final m in re.allMatches(t)) {
      final n = ok(m.group(1));
      if (n != null) return n;
    }
  }
  // "থে" is "থেকে" (from) split by the "-কে" rule, not a name.
  const bnStop = {'আমা', 'আমি', 'আমার', 'আমাকে', 'তোমা', 'ধার', 'টাকা', 'তার', 'কারো', 'কারও', 'থে'};
  // A name at the start of the sentence (without a "-কে" ending:
  // "রহিমকে ৫ হাজার" → রহিম), then "-কে" / "-এর" forms.
  final bn = <RegExp>[
    RegExp(r'^([ঀ-৿]{2,}?)(?:কে)? (?:আমার|আমাকে|তার|টাকা|[0-9০-৯])'),
    RegExp(r'([ঀ-৿]{2,}?)(?:ের|এর|র) (?:কাছ|কাছে|সাথে|টাকা|ধার|[0-9০-৯])'),
    RegExp(r'([ঀ-৿]{2,}?)কে (?:[0-9০-৯]|টাকা)'),
  ];
  for (final re in bn) {
    final m = re.firstMatch(raw);
    final n = m?.group(1);
    if (n != null && !bnStop.contains(n)) return n;
  }
  return null;
}
