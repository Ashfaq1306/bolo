/// An email Bolo prepares for the user to review and send.
class EmailDraft {
  const EmailDraft({this.to = '', required this.subject, required this.body});
  final String to;
  final String subject;
  final String body;

  EmailDraft copyWith({String? to, String? subject, String? body}) =>
      EmailDraft(to: to ?? this.to, subject: subject ?? this.subject, body: body ?? this.body);
}

/// How to greet the recipient: "স্যার" -> "Sir"/"স্যার", "professor" -> "Professor".
String salutationName(String recipient, String lang) {
  final r = recipient.trim().toLowerCase();
  if (RegExp(r'^(sir|স্যার|স্যার|teacher|শিক্ষক)$').hasMatch(r)) return lang == 'en' ? 'Sir' : 'স্যার';
  if (RegExp(r'^(madam|maam|ma.am|ম্যাডাম|ম্যাম)$').hasMatch(r)) return lang == 'en' ? 'Madam' : 'ম্যাডাম';
  if (r.isEmpty) return lang == 'en' ? 'Sir/Madam' : 'স্যার/ম্যাডাম';
  final name = recipient.trim();
  return RegExp(r'^[a-z]').hasMatch(name) ? name[0].toUpperCase() + name.substring(1) : name;
}

/// A plain, polite first draft built on the phone (no AI). The user always
/// sees and edits it before it opens in the email app; with the AI backend
/// deployed, the AI will write this draft instead (IMPLEMENTATION_PLAN.md).
EmailDraft composeEmailDraft({required String about, required String recipient, required String lang, String to = ''}) {
  final topic = about.trim().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'[.।!]+$'), '');
  final greet = salutationName(recipient, lang);
  if (lang == 'en') {
    final lower = topic.toLowerCase();
    final String sentence;
    final String subject;
    if (lower.startsWith('requesting ')) {
      sentence = 'I am writing to request ${topic.substring(11)}.';
      subject = 'Request for ${_firstClause(topic.substring(11))}';
    } else if (lower.startsWith('asking ')) {
      sentence = 'I am writing to ask ${topic.substring(7)}.';
      subject = 'Request: ${_firstClause(topic.substring(7))}';
    } else if (lower.startsWith('regarding ')) {
      sentence = 'I am writing regarding ${topic.substring(10)}.';
      subject = _capital(_firstClause(topic.substring(10)));
    } else {
      sentence = 'I would like to let you know that ${_lowerFirst(topic)}.';
      subject = _capital(_firstClause(topic));
    }
    return EmailDraft(
      to: to,
      subject: _limit(subject, 70),
      body: 'Dear $greet,\n\n$sentence\n\nThank you for your understanding.\n\nBest regards,\n',
    );
  }
  if (!RegExp(r'[ঀ-৿]').hasMatch(topic)) {
    // Banglish ("ami ajke ashte parbo na"): a Latin-script frame, the words kept as said.
    return EmailDraft(
      to: to,
      subject: _limit(_capital(_firstClause(topic)), 70),
      body: 'Dear ${salutationName(recipient, 'en')},\n\n${_capital(topic)}.\n\nThank you.\n',
    );
  }
  return EmailDraft(
    to: to,
    subject: _limit(_firstClause(topic), 70),
    body: 'সম্মানিত $greet,\n\n$topic।\n\nধন্যবাদান্তে,\n',
  );
}

String _firstClause(String s) {
  final cut = RegExp(r'\s(because|since|as|karon|কারণ|কেননা)\s|[,،]', caseSensitive: false).firstMatch(s);
  return (cut == null ? s : s.substring(0, cut.start)).trim();
}

String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _lowerFirst(String s) =>
    s.length > 1 && RegExp(r'^[A-Z][a-z]').hasMatch(s) && !s.startsWith('I ') ? s[0].toLowerCase() + s.substring(1) : s;

String _limit(String s, int n) => s.length <= n ? s : '${s.substring(0, n - 1)}…';
