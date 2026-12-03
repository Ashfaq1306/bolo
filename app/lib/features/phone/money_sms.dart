import '../../core/bangla_digits.dart';
import '../money/local_finance.dart';
import '../records/models.dart';

/// A money movement read from a bKash / Nagad / Rocket / bank SMS.
///
/// Bolo only **proposes** it: the Money SMS screen shows it, and a record is
/// written only after the user opens the card and taps Confirm (CLAUDE.md:
/// AI and parsers only propose). Nothing here is stored or sent; OTP and PIN
/// messages never reach Flutter (PhoneData.kt drops them).
class MoneySms {
  const MoneySms({
    required this.id,
    required this.income,
    required this.amountPoisha,
    required this.provider,
    required this.what,
    required this.date,
    this.counterparty = '',
    this.category = ExpenseCategory.other,
    this.incomeCategory = IncomeCategory.other,
  });

  /// The SMS row id (to remember what was added or dismissed, never the text).
  final int id;
  final bool income;
  final int amountPoisha;

  /// "bKash", "Nagad", "Rocket", "Bank"…
  final String provider;

  /// What happened, in a few words ("Send money", "Payment", "Cash out", "Received").
  final String what;
  final DateTime date;

  /// A merchant name, or a number shortened to its last digits ("…678").
  final String counterparty;
  final ExpenseCategory category;
  final IncomeCategory incomeCategory;

  /// The record's note: "bKash payment, Daraz" / "Nagad send money, …678".
  String get note => [('$provider ${what.toLowerCase()}').trim(), if (counterparty.isNotEmpty) counterparty].join(', ');
}

/// The provider from the SMS sender, or null when it isn't a money sender.
String? moneyProvider(String sender) {
  final s = sender.toLowerCase();
  if (s.contains('bkash')) return 'bKash';
  if (s.contains('nagad')) return 'Nagad';
  if (s.contains('rocket') || s == '16216') return 'Rocket';
  if (s.contains('upay')) return 'Upay';
  if (RegExp(r'\btap\b').hasMatch(s)) return 'Tap';
  if (s.contains('cellfin')) return 'CellFin';
  if (RegExp(r'dbbl|dutch').hasMatch(s)) return 'DBBL';
  if (s.contains('brac')) return 'BRAC Bank';
  if (s.contains('city')) return 'City Bank';
  if (RegExp(r'\bebl\b|eastern').hasMatch(s)) return 'EBL';
  if (RegExp(r'islami|ibbl').hasMatch(s)) return 'Islami Bank';
  if (RegExp(r'bank|sonali|janata|agrani|pubali|prime|mtb|ucb|scb|hsbc|ific|jamuna|mercantile|premier|trust|exim|ncc|uttara|meghna|midland|nrb|shahjalal|arafah|southeast|standard').hasMatch(s)) {
    return 'Bank';
  }
  return null;
}

final _amount = RegExp(r'(?:tk|bdt|taka|৳)\.?\s*:?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)', caseSensitive: false);
final _amountAfter = RegExp(r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:tk|bdt|taka|টাকা)\b', caseSensitive: false);
// An amount right after these words is a fee, a balance or a limit, not the movement.
final _notMovement = RegExp(r'(?<![a-z])(fee|charge|vat|balance|bal|avl|avail(?:able)?|limit|due|cashback|reward|bonus|offer|min(?:imum)?|ব্যালেন্স|চার্জ|ফি)[^0-9a-z]{0,12}$', caseSensitive: false);
final _proof = RegExp(r'trx ?id|txn ?id|tran(?:saction)? ?id|\bref\b|a/c|\bacc(?:oun)?t\b|successful|success|completed|debited|credited|সফল', caseSensitive: false);
final _promo = RegExp(r'offer|cash ?back|win |chance|discount|% off|enjoy|campaign|dial \*|get tk|lucky|register now|download', caseSensitive: false);
final _incomeWords = RegExp(r'\breceived\b|cash ?in\b|credited|deposited|\bdeposit\b|refund|remittance|salary|added to your|money received|প্রাপ্ত|পেয়েছেন|জমা হয়েছে', caseSensitive: false);
final _expenseWords = RegExp(r'\bsent\b|send money|money sent|payment|\bpaid\b|cash ?out|debited|withdrawn|withdrawal|purchase|recharge|top ?up|bill pay|transferred|transfer to|পাঠিয়েছেন|পেমেন্ট|উত্তোলন|খরচ', caseSensitive: false);

/// Parses one SMS. Null when it isn't a clear transaction (promotions, OTPs,
/// balance checks, unknown senders, no amount).
MoneySms? parseMoneySms({required int id, required String sender, required String body, required DateTime date}) {
  final provider = moneyProvider(sender);
  if (provider == null) return null;
  final text = toAsciiDigits(body).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (!_proof.hasMatch(text)) return null;
  final inc = _incomeWords.firstMatch(text);
  final exp = _expenseWords.firstMatch(text);
  if (inc == null && exp == null) return null;
  if (_promo.hasMatch(text) && !RegExp(r'trx ?id|txn ?id', caseSensitive: false).hasMatch(text)) return null;
  // The word that comes first decides ("Cash In … from" vs "sent … Balance").
  final income = exp == null || (inc != null && inc.start < exp.start);

  int? poisha;
  for (final m in [..._amount.allMatches(text), ..._amountAfter.allMatches(text)]..sort((a, b) => a.start.compareTo(b.start))) {
    final before = text.substring(0, m.start);
    if (_notMovement.hasMatch(before)) continue;
    final v = double.tryParse(m.group(1)!.replaceAll(',', ''));
    if (v == null || v <= 0 || v > 100000000) continue;
    poisha = (v * 100).round();
    break;
  }
  if (poisha == null) return null;

  final lower = text.toLowerCase();
  final what = income
      ? (RegExp(r'cash ?in').hasMatch(lower)
          ? 'Cash in'
          : RegExp(r'salary').hasMatch(lower)
              ? 'Salary'
              : RegExp(r'refund').hasMatch(lower)
                  ? 'Refund'
                  : RegExp(r'remittance').hasMatch(lower)
                      ? 'Remittance'
                      : 'Received')
      : (RegExp(r'cash ?out|withdraw').hasMatch(lower)
          ? 'Cash out'
          : RegExp(r'recharge|top ?up').hasMatch(lower)
              ? 'Mobile recharge'
              : RegExp(r'bill').hasMatch(lower)
                  ? 'Bill payment'
                  : RegExp(r'payment|paid|purchase').hasMatch(lower)
                      ? 'Payment'
                      : RegExp(r'debited').hasMatch(lower)
                          ? 'Debit'
                          : 'Send money');

  final who = RegExp(income ? r'\bfrom\s+([^.,;()]{2,40}?)(?=\s+(?:success\w*|ref|fee|on|at|trx|txn|balance|using|for)\b|[.,;(]|$)' : r'\bto\s+([^.,;()]{2,40}?)(?=\s+(?:success\w*|ref|fee|on|at|trx|txn|balance|using|for)\b|[.,;(]|$)', caseSensitive: false)
      .firstMatch(text);
  var counterparty = who?.group(1)?.trim() ?? '';
  final digits = counterparty.replaceAll(RegExp(r'\D'), '');
  if (digits.length >= 6 && digits.length >= counterparty.replaceAll(RegExp(r'[\s+-]'), '').length - 1) {
    counterparty = '…${digits.substring(digits.length - 3)}'; // a phone or account number: last digits only
  } else if (RegExp(r'a/c|account|card', caseSensitive: false).hasMatch(counterparty)) {
    counterparty = '';
  }

  final category = income
      ? ExpenseCategory.other
      : RegExp(r'recharge|top ?up').hasMatch(lower)
          ? ExpenseCategory.mobileRecharge
          : RegExp(r'bill|desco|dpdc|nesco|wasa|titas|electric|internet|palli|gas').hasMatch(lower)
              ? ExpenseCategory.bills
              : RegExp(r'daraz|chaldal|shop|store|mart|bazar|purchase|pos ').hasMatch(lower)
                  ? ExpenseCategory.shopping
                  : RegExp(r'foodpanda|food|restaurant|cafe|pathao food|kfc|pizza').hasMatch(lower)
                      ? ExpenseCategory.food
                      : RegExp(r'pathao|uber|obhai|shohoz|bus|train|ticket').hasMatch(lower)
                          ? ExpenseCategory.transport
                          : ExpenseCategory.other;
  final incomeCategory = RegExp(r'salary').hasMatch(lower) ? IncomeCategory.salary : IncomeCategory.other;

  return MoneySms(
    id: id,
    income: income,
    amountPoisha: poisha,
    provider: provider,
    what: what,
    date: date,
    counterparty: counterparty,
    category: category,
    incomeCategory: incomeCategory,
  );
}
