import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../core/bangla_digits.dart';
import '../../core/widgets/bolo_card.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/assistant_settings.dart';
import '../command/capture_controller.dart';
import 'ai_bridge.dart';

/// Settings → AI keyboard & replies (docs/17).
///
/// Everything here is stored natively (AiSettings.kt); this screen only reads and
/// changes it. Nothing is sent to the PC from here except the health check.
class AiKeyboardScreen extends ConsumerStatefulWidget {
  const AiKeyboardScreen({super.key});

  @override
  ConsumerState<AiKeyboardScreen> createState() => _AiKeyboardScreenState();
}

class _AiKeyboardScreenState extends ConsumerState<AiKeyboardScreen> with WidgetsBindingObserver {
  Map<String, dynamic> _settings = const {};
  Map<String, dynamic> _status = const {};
  Map<String, dynamic>? _server;
  List<MemoryChat> _memory = const [];
  bool _loading = true;
  bool _testing = false;
  final _url = TextEditingController();
  final _token = TextEditingController();
  final _name = TextEditingController();
  final _style = TextEditingController();
  final _personality = TextEditingController();
  final _instructions = TextEditingController();
  final _app = TextEditingController();

  AiBridge get _bridge => ref.read(aiBridgeProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load(initial: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [_url, _token, _name, _style, _personality, _instructions, _app]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Back from Android settings (keyboard, notification access): refresh the checks.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load({bool initial = false}) async {
    final settings = await _bridge.settings();
    final status = await _bridge.status();
    final memory = await _bridge.memory();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _status = status;
      _memory = memory;
      _loading = false;
    });
    if (initial) {
      _url.text = settings['serverUrl'] as String? ?? '';
      final p = WritingProfile.fromJson(settings['profile'] as String?);
      _name.text = p.name;
      _style.text = p.style;
      _personality.text = p.personality;
      _instructions.text = p.instructions;
      if (status['serverConfigured'] == true) _test();
    }
  }

  Future<void> _update(Map<String, Object?> values) async {
    final s = await _bridge.update(values);
    if (mounted && s.isNotEmpty) setState(() => _settings = s);
  }

  Future<void> _pair() async {
    setState(() => _testing = true);
    final token = _token.text.trim();
    final r = await _bridge.pair(_url.text.trim(), token.isEmpty ? null : token);
    _token.clear();
    await _load();
    if (mounted) {
      setState(() {
        _server = r;
        _testing = false;
      });
    }
  }

  Future<void> _test() async {
    setState(() => _testing = true);
    final r = await _bridge.test();
    if (mounted) {
      setState(() {
        _server = r;
        _testing = false;
      });
    }
  }

  Future<void> _setStopped(bool stopped) async {
    final s = await _bridge.setStopped(stopped);
    // Android stopped the wake word; Bolo's own listening ends here. Turning
    // things back on brings hands-free back if it was on.
    if (stopped && mounted) {
      await ref.read(captureControllerProvider.notifier).cancelListening();
      if (mounted) await ref.read(speechServiceProvider).cancel();
    } else if (mounted) {
      await ref.read(wakeSyncProvider)();
    }
    if (mounted && s.isNotEmpty) setState(() => _settings = s);
    await _load();
  }

  List<ContactPref> get _contacts => ContactPref.listFromJson(_settings['contacts'] as String?);

  Future<void> _saveContacts(List<ContactPref> list) => _update({'contacts': ContactPref.listToJson(list)});

  bool _b(String key) => _settings[key] == true;
  String _s(String key, String fallback) => _settings[key] as String? ?? fallback;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stopped = _b('stopped');
    return Scaffold(
      appBar: AppBar(title: Text(l.aiTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
              _stopCard(l, theme, stopped),
              const SizedBox(height: 12),
              _serverCard(l, theme),
              const SizedBox(height: 12),
              _keyboardCard(l, theme),
              const SizedBox(height: 12),
              _styleCard(l, theme),
              const SizedBox(height: 12),
              _contactsCard(l, theme),
              const SizedBox(height: 12),
              _repliesCard(l, theme),
              const SizedBox(height: 12),
              _memoryCard(l, theme),
              const SizedBox(height: 12),
              _privateAppsCard(l, theme),
              const SizedBox(height: 16),
              Text(l.aiLimits, style: theme.textTheme.bodySmall),
            ]),
    );
  }

  // ------------------------------------------------------------------ sections

  Widget _stopCard(AppLocalizations l, ThemeData theme, bool stopped) {
    final error = theme.colorScheme.error;
    return BoloCard(
      accent: stopped ? error : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(stopped ? l.aiStoppedBanner : l.aiStopHelp, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 10),
        if (stopped)
          FilledButton.icon(
            key: const Key('ai-resume'),
            onPressed: () => _setStopped(false),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l.aiResume),
          )
        else
          FilledButton.icon(
            key: const Key('ai-stop'),
            style: FilledButton.styleFrom(backgroundColor: error, foregroundColor: theme.colorScheme.onError),
            onPressed: () => _setStopped(true),
            icon: const Icon(Icons.power_settings_new_rounded),
            label: Text(l.aiStop),
          ),
      ]),
    );
  }

  String _serverLine(AppLocalizations l) {
    final r = _server;
    if (r == null) return _status['serverConfigured'] == true ? '…' : l.aiNotPaired;
    if (r['ok'] == true) {
      final device = (r['sttDevice'] as String? ?? '').toUpperCase();
      final stt = r['sttLoaded'] == true ? l.aiSttReady(device) : l.aiSttLazy;
      final model = r['llmModel'] as String? ?? '';
      final llm = r['llmReachable'] != true
          ? l.aiLlmDown
          : r['llmModelAvailable'] == true
              ? l.aiLlmReady(model)
              : l.aiLlmMissing(model);
      return l.aiServerOk(stt, llm);
    }
    return switch (r['error']) {
      'unreachable' || 'timeout' => l.aiErrUnreachable,
      'unauthorized' => l.aiErrUnauthorized,
      'insecure_url' => l.aiErrInsecure,
      'bad_url' => l.aiErrBadUrl,
      'not_configured' => l.aiErrNotConfigured,
      _ => l.aiErrOther,
    };
  }

  Widget _serverCard(AppLocalizations l, ThemeData theme) {
    final ok = _server?['ok'] == true;
    final hasToken = _b('hasToken');
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.computer_rounded, l.aiServer, theme),
        Text(l.aiServerHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        TextField(
          key: const Key('ai-url'),
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(labelText: l.aiServerUrl, hintText: 'http://192.168.0.10:8765'),
        ),
        TextField(
          key: const Key('ai-token'),
          controller: _token,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: l.aiToken, helperText: hasToken ? l.aiTokenSaved : null),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Row(children: [
              Icon(ok ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  size: 18, color: ok ? context.palette.success : theme.colorScheme.outline),
              const SizedBox(width: 6),
              Expanded(child: Text(_serverLine(l), key: const Key('ai-server-line'), style: theme.textTheme.bodySmall)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          FilledButton(key: const Key('ai-pair'), onPressed: _testing ? null : _pair, child: Text(l.aiPair)),
          if (_status['serverConfigured'] == true) ...[
            OutlinedButton(onPressed: _testing ? null : _test, child: Text(l.aiTest)),
            TextButton(
              onPressed: () async {
                await _update({'forgetServer': true});
                _url.clear();
                setState(() => _server = null);
                await _load();
              },
              child: Text(l.aiForget),
            ),
          ],
          if (_testing) const Padding(padding: EdgeInsets.all(8), child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))),
        ]),
      ]),
    );
  }

  Widget _keyboardCard(AppLocalizations l, ThemeData theme) {
    final device = ref.read(deviceBridgeProvider);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.keyboard_rounded, l.aiKeyboard, theme),
        _step(1, l.aiKbEnable, _status['keyboardEnabled'] == true, _bridge.openKeyboardSettings, l),
        _step(2, l.aiKbChoose, _status['keyboardSelected'] == true, _bridge.showKeyboardPicker, l),
        _step(3, l.aiKbMic, _status['microphone'] == true, () async {
          await device.requestPermission('microphone');
          await _load();
        }, l),
        const Divider(height: 24),
        Text(l.aiSpeakLang, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        _choice('voiceLanguage', 'auto', {'auto': l.aiAuto, 'bn': l.aiBangla, 'en': l.aiEnglish}),
        const SizedBox(height: 12),
        Text(l.aiBanglaOutput, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        _choice('outputScript', 'native', {'native': l.aiScriptNative, 'banglish': l.aiScriptBanglish}),
        const SizedBox(height: 12),
        Text(l.aiTranslateTo, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        _choice('translateTarget', 'en', {'en': l.aiEnglish, 'bn': l.aiBangla, 'banglish': l.aiBanglish}),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.aiSmartPunct),
          value: _b('smartPunctuation'),
          onChanged: (v) => _update({'smartPunctuation': v}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.aiPhoneFallback),
          value: _settings['onDeviceFallback'] != false,
          onChanged: (v) => _update({'onDeviceFallback': v}),
        ),
      ]),
    );
  }

  Widget _styleCard(AppLocalizations l, ThemeData theme) {
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.edit_note_rounded, l.aiStyle, theme),
        Text(l.aiStyleHelp, style: theme.textTheme.bodySmall),
        TextField(controller: _name, decoration: InputDecoration(labelText: l.aiName)),
        TextField(controller: _style, maxLines: null, decoration: InputDecoration(labelText: l.aiStyleField)),
        TextField(controller: _personality, maxLines: null, decoration: InputDecoration(labelText: l.aiPersonality)),
        TextField(controller: _instructions, maxLines: null, decoration: InputDecoration(labelText: l.aiInstructions)),
        const SizedBox(height: 10),
        FilledButton.tonal(
          key: const Key('ai-save-style'),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await _update({
              'profile': WritingProfile(
                name: _name.text,
                style: _style.text,
                personality: _personality.text,
                instructions: _instructions.text,
              ).toJson(),
            });
            messenger.showSnackBar(SnackBar(content: Text(l.aiSaved)));
          },
          child: Text(l.aiSave),
        ),
      ]),
    );
  }

  Widget _contactsCard(AppLocalizations l, ThemeData theme) {
    final contacts = _contacts;
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.people_alt_rounded, l.aiContacts, theme),
        Text(l.aiContactsHelp, style: theme.textTheme.bodySmall),
        for (final (i, c) in contacts.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(c.excluded ? Icons.block_rounded : Icons.person_rounded,
                color: c.excluded ? theme.colorScheme.error : null),
            title: Text(c.name),
            subtitle: Text(
              c.excluded ? l.aiExcludedTag : [c.relationship, c.tone].where((s) => s.isNotEmpty).join(' · '),
            ),
            onTap: () => _editContact(l, contacts, i),
            trailing: IconButton(
              tooltip: l.aiDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _saveContacts([...contacts]..removeAt(i)),
            ),
          ),
        TextButton.icon(
          key: const Key('ai-add-contact'),
          onPressed: () => _editContact(l, contacts, null),
          icon: const Icon(Icons.person_add_alt_rounded),
          label: Text(l.aiAddContact),
        ),
      ]),
    );
  }

  Future<void> _editContact(AppLocalizations l, List<ContactPref> contacts, int? index) async {
    final saved = await showDialog<ContactPref>(
      context: context,
      builder: (_) => _ContactDialog(initial: index == null ? null : contacts[index]),
    );
    if (saved == null) return;
    final list = [...contacts];
    if (index == null) {
      list.add(saved);
    } else {
      list[index] = saved;
    }
    await _saveContacts(list);
    if (saved.excluded) {
      // Forget what was remembered for that chat, too.
      for (final m in _memory.where((m) => m.title.toLowerCase() == saved.name.trim().toLowerCase())) {
        await _bridge.deleteMemory(m.key);
      }
      await _load();
    }
  }

  Widget _repliesCard(AppLocalizations l, ThemeData theme) {
    final access = _status['notificationAccess'] == true;
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.forum_rounded, l.aiReplies, theme),
        Text(l.aiRepliesHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(access ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: access ? context.palette.success : null),
          title: Text(l.aiNotifAccess),
          subtitle: access ? null : Text(l.aiNotifNeeded),
          trailing: access ? null : FilledButton.tonal(onPressed: _bridge.openNotificationAccess, child: Text(l.aiGrant)),
        ),
        SwitchListTile(
          key: const Key('ai-replies'),
          contentPadding: EdgeInsets.zero,
          title: Text(l.aiRepliesSwitch),
          value: _b('replyAssist'),
          onChanged: _b('stopped')
              ? null
              : (v) async {
                  await _update({'replyAssist': v});
                  if (v && !access) await _bridge.openNotificationAccess();
                },
        ),
      ]),
    );
  }

  Widget _memoryCard(AppLocalizations l, ThemeData theme) {
    final lang = Localizations.localeOf(context).languageCode;
    final days = (_settings['memoryRetentionDays'] as num?)?.toInt() ?? 7;
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.lock_clock_rounded, l.aiMemory, theme),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.aiMemorySwitch),
          value: _settings['memoryEnabled'] != false,
          onChanged: (v) async {
            await _update({'memoryEnabled': v});
            await _load();
          },
        ),
        Row(children: [
          Text(l.aiKeepFor),
          const SizedBox(width: 12),
          DropdownButton<int>(
            value: [1, 3, 7, 14, 30].contains(days) ? days : 7,
            items: [
              for (final d in [1, 3, 7, 14, 30]) DropdownMenuItem(value: d, child: Text(l.aiDays(localDigits('$d', lang)))),
            ],
            onChanged: (d) async {
              if (d == null) return;
              await _update({'memoryRetentionDays': d});
              await _load();
            },
          ),
        ]),
        if (_memory.isEmpty) Text(l.aiMemoryEmpty, style: theme.textTheme.bodySmall),
        for (final m in _memory)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(m.isGroup ? Icons.groups_rounded : Icons.chat_bubble_outline_rounded),
            title: Text(m.title),
            subtitle: Text(l.aiMessages(localDigits('${m.count}', lang))),
            trailing: IconButton(
              tooltip: l.aiDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await _bridge.deleteMemory(m.key);
                await _load();
              },
            ),
          ),
        if (_memory.isNotEmpty)
          TextButton.icon(
            key: const Key('ai-delete-memory'),
            onPressed: () async {
              await _bridge.deleteMemory();
              await _load();
            },
            icon: const Icon(Icons.delete_forever_rounded),
            label: Text(l.aiDeleteAll),
          ),
      ]),
    );
  }

  Widget _privateAppsCard(AppLocalizations l, ThemeData theme) {
    final apps = [for (final a in (_settings['privateApps'] as List?) ?? const []) a as String];
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header(Icons.shield_rounded, l.aiPrivateApps, theme),
        Text(l.aiPrivateAppsHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final a in apps)
            InputChip(
              label: Text(a, style: theme.textTheme.bodySmall),
              onDeleted: () => _update({'privateApps': [...apps]..remove(a)}),
            ),
        ]),
        Row(children: [
          Expanded(child: TextField(controller: _app, autocorrect: false, decoration: InputDecoration(hintText: l.aiAddApp))),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              final pkg = _app.text.trim();
              if (!RegExp(r'^[A-Za-z][\w]*(\.[A-Za-z_][\w]*)+$').hasMatch(pkg)) return;
              _app.clear();
              _update({'privateApps': {...apps, pkg}.toList()});
            },
          ),
        ]),
      ]),
    );
  }

  // ------------------------------------------------------------------ helpers

  Widget _header(IconData icon, String title, ThemeData theme) => Padding(
        padding: const EdgeInsets.only(bottom: Space.sm),
        child: CardTitle(icon, title, color: context.palette.sky),
      );

  Widget _step(int n, String label, bool done, Future<void> Function() action, AppLocalizations l) {
    final lang = Localizations.localeOf(context).languageCode;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 13,
        backgroundColor: done ? context.palette.success : Theme.of(context).colorScheme.surfaceContainerHighest,
        child: done
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : Text(localDigits('$n', lang), style: const TextStyle(fontSize: 13)),
      ),
      title: Text(label),
      trailing: done ? null : OutlinedButton(onPressed: action, child: Text(l.aiOpen)),
    );
  }

  Widget _choice(String key, String fallback, Map<String, String> options) {
    final current = _s(key, fallback);
    return SegmentedButton<String>(
      showSelectedIcon: false,
      segments: [for (final e in options.entries) ButtonSegment(value: e.key, label: Text(e.value))],
      selected: {options.containsKey(current) ? current : fallback},
      onSelectionChanged: (v) => _update({key: v.first}),
    );
  }
}


/// Add or edit one person. Owns its text controllers, so they live exactly as long as
/// the dialog (including its closing animation).
class _ContactDialog extends StatefulWidget {
  const _ContactDialog({this.initial});

  final ContactPref? initial;

  @override
  State<_ContactDialog> createState() => _ContactDialogState();
}

class _ContactDialogState extends State<_ContactDialog> {
  late final ContactPref _c = widget.initial ?? const ContactPref(name: '');
  late final _name = TextEditingController(text: _c.name);
  late final _relationship = TextEditingController(text: _c.relationship);
  late final _tone = TextEditingController(text: _c.tone);
  late final _notes = TextEditingController(text: _c.notes);
  late String _language = _c.language;
  late bool _excluded = _c.excluded;

  @override
  void dispose() {
    for (final t in [_name, _relationship, _tone, _notes]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.initial == null ? l.aiAddContact : _c.name),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(key: const Key('ai-contact-name'), controller: _name, decoration: InputDecoration(labelText: l.aiContactName)),
            TextField(controller: _relationship, decoration: InputDecoration(labelText: l.aiRelationship)),
            TextField(controller: _tone, decoration: InputDecoration(labelText: l.aiTone)),
            TextField(controller: _notes, maxLines: null, decoration: InputDecoration(labelText: l.aiNotes)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _language,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.aiReplyLanguage),
              items: [
                DropdownMenuItem(value: '', child: Text(l.aiSameAsChat)),
                DropdownMenuItem(value: 'bn', child: Text(l.aiBangla)),
                DropdownMenuItem(value: 'en', child: Text(l.aiEnglish)),
                DropdownMenuItem(value: 'banglish', child: Text(l.aiBanglish)),
              ],
              onChanged: (v) => setState(() => _language = v ?? ''),
            ),
            SwitchListTile(
              key: const Key('ai-contact-excluded'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.aiExclude),
              value: _excluded,
              onChanged: (v) => setState(() => _excluded = v),
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.aiCancel)),
        FilledButton(
          key: const Key('ai-contact-save'),
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              ContactPref(
                name: _name.text,
                relationship: _relationship.text,
                tone: _tone.text,
                language: _language,
                notes: _notes.text,
                excluded: _excluded,
              ),
            );
          },
          child: Text(l.aiSave),
        ),
      ],
    );
  }
}
