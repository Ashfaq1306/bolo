import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../communication/ai_keyboard_screen.dart';
import '../receipt/scan_flow.dart';
import '../settings/settings_screen.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_text.dart';
import '../shell/feature_widgets.dart';

/// One thing the search can find: a capability from the registry, or a
/// setting or tool that has no registry entry of its own.
class SearchEntry {
  SearchEntry._({required this.id, required this.icon, required this.name, required this.description, required this.words, this.feature, this.open});

  final String id;
  final IconData icon;
  final String Function(AppLocalizations l) name;
  final String Function(AppLocalizations l) description;

  /// Everyday words for it, in Bangla, English and Banglish.
  final String words;
  final BoloFeature? feature;
  final void Function(BuildContext context, WidgetRef ref)? open;
}

/// Finds functions and settings by name, in both languages whatever the app
/// language is. It runs on the phone, and what is typed is neither stored nor
/// logged. It searches **functions, not the user's records**.
class FeatureSearch {
  FeatureSearch._();

  static final _bn = lookupAppLocalizations(const Locale('bn'));
  static final _en = lookupAppLocalizations(const Locale('en'));

  static const _words = <FeatureId, String>{
    FeatureId.tasks: 'todo to-do kaj kaaj কাজ list',
    FeatureId.reminders: 'remind alarm mone koriye মনে alarm এলার্ম',
    FeatureId.dailyPlanner: 'plan day schedule ajker aajker din আজকের দিন',
    FeatureId.notes: 'note likhe লেখা memo',
    FeatureId.routines: 'automation morning night রুটিন',
    FeatureId.calendar: 'event calender ক্যালেন্ডার',
    FeatureId.expenses: 'expense khoroch খরচ spend spent money taka টাকা',
    FeatureId.debts: 'loan dhar ধার baki বাকি pawna পাওনা dena দেনা owe owed borrow lend',
    FeatureId.repayments: 'paid back installment kisti কিস্তি শোধ shodh',
    FeatureId.income: 'salary beton বেতন earning আয় ay',
    FeatureId.budgets: 'budget limit বাজেট bajet',
    FeatureId.savingsGoals: 'save saving sonchoy সঞ্চয় জমা joma',
    FeatureId.monthlyReports: 'report month mash মাস হিসাব hisab',
    FeatureId.financeInsights: 'analysis analytics insight বিশ্লেষণ',
    FeatureId.moneySms: 'bkash bikash বিকাশ nagad নগদ rocket রকেট bank ব্যাংক sms',
    FeatureId.emailAssist: 'gmail mail ইমেইল',
    FeatureId.messageDrafting: 'whatsapp sms message মেসেজ',
    FeatureId.contactShortcuts: 'call phone কল ফোন contact',
    FeatureId.calculations: 'calculator math hisab হিসাব percent',
    FeatureId.webResearch: 'google internet search web',
    FeatureId.weather: 'abohawa আবহাওয়া rain brishti বৃষ্টি temperature',
    FeatureId.conversions: 'unit katha কাঠা kg mon মণ convert bigha বিঘা',
    FeatureId.translation: 'translate onubad অনুবাদ',
    FeatureId.findPhone: 'lost phone ring khuje খুঁজে hariye হারিয়ে',
    FeatureId.brightnessControl: 'brightness alo আলো',
    FeatureId.screenControl: 'tap scroll screen স্ক্রিন',
    FeatureId.typeByVoice: 'typing dictation টাইপ',
    FeatureId.languages: 'language bhasha vasha ভাষা bangla english',
    FeatureId.speaking: 'voice mic microphone wake word hey bolo কণ্ঠ মাইক',
    FeatureId.memory: 'remember names মনে রাখা',
    FeatureId.notifications: 'daily summary alert নোটিফিকেশন',
    FeatureId.securityPrivacy: 'privacy security gopon গোপনীয়তা নিরাপত্তা data app lock fingerprint pin লক তালা',
    FeatureId.account: 'login sign in account অ্যাকাউন্ট',
    FeatureId.about: 'version update আপডেট ভার্সন',
    FeatureId.phoneAccess: 'permission onumoti অনুমতি allow',
    FeatureId.dataManagement: 'backup restore export ব্যাকআপ',
    FeatureId.boloHome: 'device speaker alexa ডিভাইস স্পিকার',
    FeatureId.plans: 'premium price pro subscription buy business corporate government sorkari সরকারি প্রিমিয়াম দাম কোম্পানি',
    FeatureId.help: 'support problem সাহায্য সমস্যা',
  };

  static final List<SearchEntry> entries = [
    for (final f in featureRegistry)
      SearchEntry._(
        id: f.key,
        icon: f.icon,
        name: (l) => featureName(l, f.id),
        description: (l) => featureDescription(l, f.id),
        words: _words[f.id] ?? '',
        feature: f,
      ),
    SearchEntry._(
      id: 'theme',
      icon: Icons.palette_outlined,
      name: (l) => l.youLookTitle,
      description: (l) => l.youLookBody,
      words: 'theme dark light mode থিম colour color rong রং ডার্ক',
      open: (context, _) => _push(context, const SettingsPageScreen(SettingsPage.look)),
    ),
    SearchEntry._(
      id: 'ai_keyboard',
      icon: Icons.keyboard_voice_rounded,
      name: (l) => l.aiTitle,
      description: (l) => l.aiSubtitle,
      words: 'keyboard whatsapp reply কিবোর্ড',
      open: (context, _) => _push(context, const AiKeyboardScreen()),
    ),
    SearchEntry._(
      id: 'scan_receipt',
      icon: Icons.document_scanner_rounded,
      name: (l) => l.scanReceipt,
      description: (l) => l.searchScanBody,
      words: 'camera photo receipt bill memo রসিদ বিল মেমো ছবি',
      open: scanReceiptFlow,
    ),
  ];

  static void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  static String _fold(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ').trim();

  /// Best first: names, then everyday words, then descriptions. Within the
  /// same quality, things that work come before things that don't.
  static List<SearchEntry> find(String query) {
    final q = _fold(query);
    if (q.isEmpty) return const [];
    final tokens = q.split(' ');
    final scored = <(int, int, SearchEntry)>[];
    for (final (i, e) in entries.indexed) {
      final names = ' ${_fold(e.name(_bn))} ${_fold(e.name(_en))}';
      final words = ' ${_fold(e.words)}';
      final body = ' ${_fold(e.description(_bn))} ${_fold(e.description(_en))}';
      var score = 0;
      for (final t in tokens) {
        // Whole beginnings of words only: "ay" must not find "today".
        final s = names.contains(' $t')
            ? 0
            : words.contains(' $t')
                ? 1
                : t.length >= 3 && body.contains(' $t')
                    ? 4
                    : -1;
        if (s < 0) {
          score = -1;
          break;
        }
        score += s;
      }
      if (score < 0) continue;
      final working = e.feature == null || e.feature!.status != FeatureStatus.comingSoon;
      scored.add((score * 2 + (working ? 0 : 3), i, e));
    }
    scored.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    return [for (final s in scored) s.$3];
  }

  static void open(BuildContext context, WidgetRef ref, SearchEntry e) =>
      e.feature != null ? openFeature(context, ref, e.feature!) : e.open!(context, ref);
}

/// The search button's page: type a few letters, tap the result.
class FeatureSearchScreen extends ConsumerStatefulWidget {
  const FeatureSearchScreen({super.key});

  static void show(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FeatureSearchScreen()));

  @override
  ConsumerState<FeatureSearchScreen> createState() => _FeatureSearchScreenState();
}

class _FeatureSearchScreenState extends ConsumerState<FeatureSearchScreen> {
  final _query = TextEditingController();

  /// Shown before anything is typed.
  static const _start = ['daily_planner', 'expenses', 'debts', 'notes', 'scan_receipt', 'theme', 'phone_access', 'data_management'];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final typed = _query.text.trim().isNotEmpty;
    final results = typed
        ? FeatureSearch.find(_query.text)
        : [for (final id in _start) FeatureSearch.entries.firstWhere((e) => e.id == id)];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: Space.lg),
          child: TextField(
            key: const ValueKey('featureSearchField'),
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l.searchHint,
              isDense: true,
              suffixIcon: typed
                  ? IconButton(
                      tooltip: l.searchClear,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(_query.clear),
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.xxxl), children: [
          if (!typed) SectionHeader(l.searchStart, padding: const EdgeInsets.fromLTRB(Space.xs, 0, 0, Space.sm)),
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.xxl),
              child: Semantics(liveRegion: true, child: EmptyState(icon: Icons.search_off_rounded, title: l.searchNothing)),
            )
          else
            BoloCard(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Column(children: [
                for (final (i, e) in results.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 68),
                  SettingsRow(
                    key: ValueKey('result-${e.id}'),
                    icon: e.icon,
                    title: e.name(l),
                    subtitle: e.description(l),
                    color: e.feature?.status == FeatureStatus.comingSoon ? theme.colorScheme.onSurfaceVariant : null,
                    badge: e.feature == null || e.feature!.status == FeatureStatus.available ? null : FeatureStatusBadge(e.feature!.status),
                    onTap: () => FeatureSearch.open(context, ref, e),
                  ),
                ],
              ]),
            ),
        ]),
      ),
    );
  }
}

/// Looks like a search field, opens [FeatureSearchScreen].
class FeatureSearchBar extends StatelessWidget {
  const FeatureSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.brightness == Brightness.dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('featureSearchBar'),
        onTap: () => FeatureSearchScreen.show(context),
        child: Semantics(
          button: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
              child: Row(children: [
                Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(AppLocalizations.of(context).searchHint,
                      style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
