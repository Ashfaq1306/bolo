import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../backup/backup_screen.dart';
import '../phone/phone_access_screen.dart';

/// You → Privacy and data: where everything is and what leaves the phone.
/// Every sentence here describes this version (docs/40 § 40.2). When a data
/// flow changes, this text changes with it.
class PrivacyFactsCard extends ConsumerWidget {
  const PrivacyFactsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final registered = ref.watch(registeredUidProvider) != null;
    final cloudAi = ref.watch(cloudAiEligibleProvider);
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    return BoloCard(
      key: const ValueKey('privacyFacts'),
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Theme(
        // The card has its own border: no lines when a part opens.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Column(children: [
          _Fact('phone', Icons.smartphone_rounded, palette.success, l.privPhone, [registered ? l.privPhoneAccount : l.privPhoneGuest, l.privPhoneSafe], open: true),
          _Fact('cloud', Icons.cloud_outlined, palette.sky, l.privCloud, [registered ? l.privCloudAccount : l.privCloudGuest, l.privCloudId]),
          _Fact('leaves', Icons.upload_rounded, palette.accent, l.privLeaves, [l.privLeavesSpeech, l.privLeavesOnline, cloudAi ? l.privLeavesAi : l.privLeavesNoAi, l.privLeavesOther]),
          _Fact('mic', Icons.mic_none_rounded, palette.live, l.privMic, [l.privMicWhen, l.privMicWake]),
          _Fact('permissions', Icons.tune_rounded, palette.spark, l.privPermissions, [l.privPermissionsBody],
              action: (l.privPermissionsOpen, () => open(const PhoneAccessScreen()))),
          _Fact('backup', Icons.save_alt_rounded, palette.sky, l.privBackup, [l.privBackupBody], action: (l.privBackupOpen, () => open(const BackupScreen()))),
          _Fact('leaving', Icons.logout_rounded, palette.warning, l.privLeaving, [registered ? l.privLeavingAccount : l.privLeavingGuest]),
        ]),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.id, this.icon, this.color, this.title, this.lines, {this.open = false, this.action});
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final List<String> lines;
  final bool open;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      key: ValueKey('privacy-$id'),
      initiallyExpanded: open,
      tilePadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      childrenPadding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: IconBadge(icon, color: color),
      title: Text(title, style: theme.textTheme.titleSmall),
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: Text(line, style: theme.textTheme.bodyMedium),
          ),
        if (action case (final label, final onTap)) OutlinedButton(onPressed: onTap, child: Text(label)),
      ],
    );
  }
}
