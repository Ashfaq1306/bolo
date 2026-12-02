import 'feature_registry.dart';

/// Requests for capabilities that are planned but not built, recognised so
/// Bolo can say honestly "that's planned, not available yet" instead of a
/// generic "I didn't understand" (docs/16 § 16.6).
///
/// Used only on the fallback path (the record parser and the router found
/// nothing), so it never takes a request away from a working feature. It
/// only ever names a capability whose registry status is NOT available:
/// once one ships, its pattern stops matching here by itself.
///
/// [lower]: the normalized, lower-cased transcript (ASCII digits).
FeatureId? plannedFeatureFor(String lower) {
  bool has(String pattern) => RegExp(pattern).hasMatch(lower);
  final docNoun = has(r'pdf|পিডিএফ|document|ডকুমেন্ট|ডকুমেন্টস|\bfile\b|ফাইল|article|আর্টিকেল');
  final candidates = <FeatureId>[
    if (docNoun && has(r'summar|সারাংশ|সারসংক্ষেপ|সামারি|সংক্ষেপ')) FeatureId.documentSummaries,
    if (has(r'pdf|পিডিএফ') && has(r'read|open|explain|this|my|পড়|খোল|বোঝা|এই|আমার')) FeatureId.pdfAssistant,
    if (has(r'translat|অনুবাদ|ট্রান্সলেট')) FeatureId.translation,
    if (has(r'\bexams?\b|পরীক্ষা|porikkha|পড়াশোনা|\bstudy') && has(r'prepar|plan|routine|প্রস্তুতি|প্রিপারেশন|রুটিন|পরিকল্পনা|প্ল্যান'))
      FeatureId.studyPlanner,
    if (has(r'budget|বাজেট')) FeatureId.budgets,
  ];
  for (final id in candidates) {
    if (featureById(id).status != FeatureStatus.available) return id;
  }
  return null;
}
