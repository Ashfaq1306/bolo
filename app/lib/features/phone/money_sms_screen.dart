import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/bolo_widgets.dart';
import '../../core/theme.dart';
import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/bolo_card.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/tools/tool_bridge.dart';
import '../assistant/tools/tool_providers.dart';
import '../command/confirmation_sheet.dart';
import '../command/parsed_command.dart';
import 'money_sms.dart';
import 'phone_text.dart';

/// Ids of transaction SMS the user already added or ignored (ids only, never
/// the text), newest last, capped.
class MoneySmsHandled {
  MoneySmsHandled(this._prefs);
  final dynamic _prefs; // SharedPreferences
  static const _key = 'moneySms.handled';

  Set<int> get ids => {for (final s in (_prefs.getStringList(_key) as List<String>? ?? const [])) ?int.tryParse(s)};

  Future<void> add(int id) async {
    final list = [...(_prefs.getStringList(_key) as List<String>? ?? const <String>[]), '$id'];
    await _prefs.setStringList(_key, list.length > 500 ? list.sublist(list.length - 500) : list);
  }

  Future<void> remove(int id) async {
    final list = [...(_prefs.getStringList(_key) as List<String>? ?? const <String>[])]..remove('$id');
    await _prefs.setStringList(_key, list);
  }
}

/// Reads the last 30 days of money SMS on the phone and parses them.
/// Returns null when SMS isn't allowed.
Future<List<MoneySms>?> findMoneySms(ToolBridge bridge, Set<int> handled, DateTime now) async {
  final r = await bridge.invoke('sms', {
    'limit': 60,
    'financial': true,
    'since': now.subtract(const Duration(days: 30)).millisecondsSinceEpoch,
  });
  if (r is! Map || r['status'] == 'needs_permission') return null;
  final out = <MoneySms>[];
  for (final m in (r['messages'] as List? ?? const [])) {
    if (m is! Map) continue;
    final id = (m['id'] as num?)?.toInt();
    if (id == null || handled.contains(id)) continue;
    final parsed = parseMoneySms(
      id: id,
      sender: '${m['address'] ?? ''}',
      body: '${m['body'] ?? ''}',
      date: DateTime.fromMillisecondsSinceEpoch((m['date'] as num?)?.toInt() ?? 0),
    );
    if (parsed != null) out.add(parsed);
  }
  return out;
}

/// The card for one transaction: an expense or income proposal the user
/// edits and confirms (CommandSaver writes it only then).
ParsedCommand moneySmsProposal(MoneySms m) => ParsedCommand(
      intent: m.income ? CommandIntent.addIncome : CommandIntent.addExpense,
      amountPoisha: m.amountPoisha,
      category: m.category,
      incomeCategory: m.incomeCategory,
      title: m.note,
      date: DhakaTime.isoDate(m.date),
      // No "heard:" line: it came from an SMS, not from the user's voice.
    );

class MoneySmsScreen extends ConsumerStatefulWidget {
  const MoneySmsScreen({super.key});

  @override
  ConsumerState<MoneySmsScreen> createState() => _MoneySmsScreenState();
}

class _MoneySmsScreenState extends ConsumerState<MoneySmsScreen> {
  List<MoneySms>? _items;
  bool _loading = true;
  bool _permission = true;
  bool _alerts = false;

  MoneySmsHandled get _handled => MoneySmsHandled(ref.read(sharedPreferencesProvider));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final bridge = ref.read(toolBridgeProvider);
    final items = await findMoneySms(bridge, _handled.ids, ref.read(clockProvider)());
    final status = await bridge.invoke('accessStatus');
    if (!mounted) return;
    setState(() {
      _loading = false;
      _permission = items != null;
      _items = items ?? const [];
      _alerts = status is Map && status['money_sms_alerts'] == true;
    });
  }

  Future<void> _allow() async {
    await ref.read(deviceBridgeProvider).requestPermission('sms');
    await _load();
  }

  Future<void> _add(MoneySms m) async {
    final saved = await showConfirmationSheet(context, ref, moneySmsProposal(m));
    if (!saved) return;
    await _handled.add(m.id);
    if (mounted) setState(() => _items = [...?_items]..remove(m));
  }

  Future<void> _ignore(MoneySms m, PhoneText p) async {
    await _handled.add(m.id);
    if (!mounted) return;
    setState(() => _items = [...?_items]..remove(m));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(p.moneyIgnored),
      action: SnackBarAction(
        label: p.moneyUndoIgnore,
        onPressed: () async {
          await _handled.remove(m.id);
          await _load();
        },
      ),
    ));
  }

  Future<void> _setAlerts(bool on) async {
    await ref.read(toolBridgeProvider).invoke('setMoneySmsAlerts', {'on': on});
    if (mounted) setState(() => _alerts = on);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final p = PhoneText.of(lang);
    final theme = Theme.of(context);
    final items = _items ?? const <MoneySms>[];
    return Scaffold(
      appBar: AppBar(title: Text(p.moneyTitle)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
          InfoBanner(icon: Icons.sms_outlined, text: p.moneyIntro),
          const SizedBox(height: Space.sm),
          if (_permission)
            SwitchListTile(
              key: const ValueKey('moneyAlertsSwitch'),
              contentPadding: EdgeInsets.zero,
              title: Text(p.moneyAlerts),
              value: _alerts,
              onChanged: _setAlerts,
            ),
          const SizedBox(height: 8),
          if (_loading)
            const LoadingState()
          else if (!_permission)
            BoloCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.moneyNeedPermission),
                const SizedBox(height: 8),
                FilledButton.icon(icon: const Icon(Icons.sms_rounded), label: Text(p.allow), onPressed: _allow),
              ]),
            )
          else if (items.isEmpty)
            EmptyState(icon: Icons.mark_email_read_outlined, title: p.moneyNone)
          else
            for (final m in items)
              Padding(
                key: ValueKey('moneySms${m.id}'),
                padding: const EdgeInsets.only(bottom: Space.md),
                child: BoloCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      IconBadge(m.income ? Icons.south_west_rounded : Icons.north_east_rounded,
                          color: m.income ? context.palette.receive : context.palette.pay),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Text('${p.moneyLine(m.income)} · ${Money.format(m.amountPoisha, languageCode: lang)}',
                            style: theme.textTheme.titleMedium),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(m.note, style: theme.textTheme.bodyMedium),
                    Text(DhakaTime.formatDate(m.date, lang), style: theme.textTheme.bodySmall),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: () => _ignore(m, p), child: Text(p.moneyIgnore)),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: () => _add(m), child: Text(p.moneyAdd)),
                    ]),
                  ]),
                ),
              ),
        ]),
      ),
    );
  }
}
