import '../../core/dhaka_time.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../l10n/app_localizations.dart';
import 'parsed_command.dart';

/// The sentence Bolo says out loud when it shows a confirmation card.
/// If the AI had a clarifying question, Bolo asks that first.
String spokenSummary(ParsedCommand c, AppLocalizations l, String languageCode) {
  // The amount with its unit, as words a voice can read: "1,500 taka",
  // "12 taka 50 poisha" (never "12.50", which voices read as a decimal).
  String amount() {
    final poisha = c.amountPoisha;
    if (poisha == null) return l.moneySome;
    return Money.spoken(poisha, languageCode: languageCode);
  }

  final main = switch (c.intent) {
    CommandIntent.addExpense => l.speakExpense(amount(), l.category(c.category)),
    CommandIntent.addIncome => l.speakIncome(amount(), l.incomeCategory(c.incomeCategory)),
    CommandIntent.createReminder => () {
        final at = c.instant;
        final when = at == null
            ? ''
            : '${DhakaTime.formatDate(at, languageCode)}, ${DhakaTime.formatTime(at, languageCode)}';
        return l.speakReminder(when, c.title);
      }(),
    CommandIntent.createTask => l.speakTask(c.title),
    CommandIntent.addReceivable => l.speakReceivable(c.person, amount()),
    CommandIntent.addPayable => l.speakPayable(c.person, amount()),
    // With an amount it may be a part-payment: say how much, never "settled".
    CommandIntent.settleLedger => c.amountPoisha == null ? l.speakSettle(c.person) : l.speakRepayment(c.person, amount()),
    CommandIntent.addLedger => l.speakWhoOwes(c.person, amount()),
    CommandIntent.callContact => l.speakCall(c.person),
    CommandIntent.playMedia => l.speakPlay(c.title),
    CommandIntent.openApp => l.speakOpen(c.title),
    CommandIntent.querySummary || CommandIntent.unknown => l.speakUnknown,
  };
  final question = c.clarification;
  return question == null || question.isEmpty ? main : '$question $main';
}
