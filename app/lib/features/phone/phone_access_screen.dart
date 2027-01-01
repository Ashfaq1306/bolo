import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/bolo_widgets.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/tools/tool_providers.dart';
import 'phone_text.dart';

/// You → Phone access (v1.4): every permission and special access Bolo can
/// use, what each one is for, whether it's on, and one tap to allow it.
///
/// Bolo never grants anything itself: runtime permissions show Android's own
/// dialog; "special access" (screen control, notifications, brightness,
/// battery) opens the Android page where only the user can switch it on.
/// Nothing is requested just because this screen is open.
class PhoneAccessScreen extends ConsumerStatefulWidget {
  const PhoneAccessScreen({super.key});

  @override
  ConsumerState<PhoneAccessScreen> createState() => _PhoneAccessScreenState();
}

/// Runtime permissions (Android's dialog), in display order.
const runtimeAccess = ['microphone', 'notifications', 'contacts', 'phone', 'location', 'calendar', 'sms', 'call_log'];

/// Special access (an Android settings page), in display order.
const specialAccess = ['accessibility', 'notification_access', 'write_settings', 'dnd_access', 'overlay', 'full_screen'];

class _PhoneAccessScreenState extends ConsumerState<PhoneAccessScreen> with WidgetsBindingObserver {
  Map<Object?, Object?> _status = const {};
  final _denied = <String>{};
  final _opened = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from an Android settings page: show what the user changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final r = await ref.read(toolBridgeProvider).invoke('accessStatus');
    if (mounted && r is Map) setState(() => _status = r);
  }

  bool _on(String id) => _status[id] == true;

  Future<void> _ask(String id) async {
    final granted = await ref.read(deviceBridgeProvider).requestPermission(id);
    if (!granted) _denied.add(id);
    await _refresh();
  }

  Future<void> _open(String id) async {
    await ref.read(toolBridgeProvider).invoke('openAccess', {'name': id});
  }

  Future<void> _setMoneyAlerts(bool on) async {
    if (on && !_on('sms')) {
      await _ask('sms');
      if (!_on('sms')) return;
    }
    await ref.read(toolBridgeProvider).invoke('setMoneySmsAlerts', {'on': on});
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final p = PhoneText.of(lang);
    final theme = Theme.of(context);
    final noPhone = _status['telephony'] == false;

    Widget chip(bool on) => Chip(
          visualDensity: VisualDensity.compact,
          avatar: Icon(on ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18,
              color: on ? context.palette.success : theme.colorScheme.outline),
          label: Text(on ? p.allowed : p.notAllowed),
        );

    Widget row(String id, IconData icon, {required bool special}) {
      final on = _on(id);
      final denied = _denied.contains(id) && !on;
      final disabled = noPhone && (id == 'phone' || id == 'sms' || id == 'call_log');
      return Padding(
        key: ValueKey('access_$id'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(child: Text(p.name(id), style: theme.textTheme.titleSmall)),
            chip(on),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 36, top: 2),
            child: Text(disabled ? p.noTelephony : p.purpose(id), style: theme.textTheme.bodySmall),
          ),
          if (denied)
            Padding(
              padding: const EdgeInsets.only(left: 36, top: 4),
              child: Text(p.deniedHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            ),
          if (!on && !disabled)
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: TextButton.icon(
                icon: Icon(special || denied ? Icons.open_in_new_rounded : Icons.lock_open_rounded, size: 18),
                label: Text(special || denied ? p.openSettings : p.allow),
                onPressed: () => special ? _open(id) : (denied ? _open('app_details') : _ask(id)),
              ),
            ),
          if (p.facts(id) case final f?) ...[
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: TextButton.icon(
                key: ValueKey('details_$id'),
                icon: Icon(_opened.contains(id) ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18),
                label: Text(_opened.contains(id) ? p.hideDetails : p.details),
                onPressed: () => setState(() => _opened.contains(id) ? _opened.remove(id) : _opened.add(id)),
              ),
            ),
            if (_opened.contains(id))
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final (label, text) in [(p.factWhen, f.when), (p.factKept, f.kept), (p.factLeaves, f.leaves), (p.factWithout, f.without)])
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: Text.rich(
                        TextSpan(children: [TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w600)), TextSpan(text: text)]),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ]),
              ),
          ],
          // Taking it back is as easy to find as giving it.
          if (on && (special ? specialAccess : runtimeAccess).contains(id))
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: TextButton.icon(
                key: ValueKey('turnOff_$id'),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(p.turnOff),
                onPressed: () => _open(special ? id : 'app_details'),
              ),
            ),
        ]),
      );
    }

    const icons = <String, IconData>{
      'microphone': Icons.mic_rounded,
      'notifications': Icons.notifications_rounded,
      'contacts': Icons.contacts_rounded,
      'phone': Icons.call_rounded,
      'location': Icons.place_rounded,
      'calendar': Icons.event_rounded,
      'sms': Icons.sms_rounded,
      'call_log': Icons.history_rounded,
      'accessibility': Icons.touch_app_rounded,
      'notification_access': Icons.mark_chat_unread_rounded,
      'write_settings': Icons.brightness_6_rounded,
      'dnd_access': Icons.do_not_disturb_on_rounded,
      'overlay': Icons.picture_in_picture_rounded,
      'full_screen': Icons.lock_clock_rounded,
    };

    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
          InfoBanner(icon: Icons.privacy_tip_outlined, text: p.intro),
          const SizedBox(height: Space.md),
          BoloCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardTitle(Icons.touch_app_outlined, p.sectionAsk, color: context.palette.sky),
              for (final id in runtimeAccess) row(id, icons[id]!, special: false),
            ]),
          ),
          const SizedBox(height: 12),
          BoloCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardTitle(Icons.admin_panel_settings_outlined, p.sectionControl, color: context.palette.warning),
              for (final id in specialAccess) row(id, icons[id]!, special: true),
              if (_status['restricted_settings_possible'] == true && (!_on('accessibility') || !_on('notification_access'))) ...[
                const Divider(),
                Text(p.restrictedTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(p.restrictedText, style: theme.textTheme.bodySmall),
                TextButton.icon(
                  icon: const Icon(Icons.info_outline_rounded, size: 18),
                  label: Text(p.openAppInfo),
                  onPressed: () => _open('app_details'),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          BoloCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardTitle(Icons.nights_stay_outlined, p.sectionBackground, color: context.palette.accent),
              row('battery_unrestricted', Icons.battery_charging_full_rounded, special: true),
              row('exact_alarms', Icons.alarm_on_rounded, special: true),
              SwitchListTile(
                key: const ValueKey('moneySmsAlerts'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.account_balance_wallet_rounded),
                title: Text(p.name('money_sms_alerts')),
                subtitle: Text(p.purpose('money_sms_alerts')),
                value: _on('money_sms_alerts') && _on('sms'),
                onChanged: noPhone ? null : _setMoneyAlerts,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.record_voice_over_rounded),
                title: Text(p.name('hands_free')),
                subtitle: Text(p.purpose('hands_free')),
                trailing: chip(ref.watch(handsFreeProvider)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.dashboard_customize_rounded),
                title: Text(p.name('tile')),
                subtitle: Text(p.purpose('tile')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
