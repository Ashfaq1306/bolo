import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/bangla_digits.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import 'bolo_home_screen.dart' show BoloHomeDrawing, DeviceSign;

/// Bolo Home → "See how pairing would work": the steps of docs/31 § 31.7 as
/// pictures and words.
///
/// **A preview, and it says so on every step.** It searches for nothing, asks
/// for no permission, opens no camera, accepts no code, keeps nothing and
/// never says "connected". Replace it with the real flow, don't grow it.
class PairingPreviewScreen extends StatefulWidget {
  const PairingPreviewScreen({super.key});
  @override
  State<PairingPreviewScreen> createState() => _PairingPreviewScreenState();
}

class _PairingPreviewScreenState extends State<PairingPreviewScreen> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final steps = <(String, String, IconData, DeviceSign)>[
      (l.pairStep1, l.pairStep1Body, Icons.verified_user_outlined, DeviceSign.ready),
      (l.pairStep2, l.pairStep2Body, Icons.touch_app_outlined, DeviceSign.thinking),
      (l.pairStep3, l.pairStep3Body, Icons.qr_code_scanner_rounded, DeviceSign.thinking),
      (l.pairStep4, l.pairStep4Body, Icons.key_rounded, DeviceSign.speaking),
      (l.pairStep5, l.pairStep5Body, Icons.meeting_room_outlined, DeviceSign.needsYou),
      (l.pairStep6, l.pairStep6Body, Icons.flag_outlined, DeviceSign.ready),
    ];
    final (title, body, icon, sign) = steps[_step];
    final last = _step == steps.length - 1;
    return Scaffold(
      appBar: AppBar(title: Text(l.pairPreviewTitle)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(key: ValueKey('pairStep$_step'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg), children: [
              InfoBanner(key: const ValueKey('pairPreviewNotice'), icon: Icons.draw_outlined, text: l.pairPreviewNotice),
              const SizedBox(height: Space.lg),
              Center(child: BoloHomeDrawing(size: 190, sign: sign)),
              const SizedBox(height: Space.lg),
              Semantics(
                liveRegion: true,
                child: Text(l.pairStepOf(localDigits('${_step + 1}', lang), localDigits('${steps.length}', lang)), textAlign: TextAlign.center, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ),
              const SizedBox(height: Space.xs),
              Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
              const SizedBox(height: Space.lg),
              BoloCard(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconBadge(icon, color: context.palette.accent),
                  const SizedBox(width: Space.md),
                  Expanded(child: Text(body, style: theme.textTheme.bodyLarge)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
            child: Row(children: [
              if (_step > 0) ...[
                Expanded(child: OutlinedButton(key: const ValueKey('pairBack'), onPressed: () => setState(() => _step--), child: Text(l.pairBack))),
                const SizedBox(width: Space.md),
              ],
              Expanded(
                child: FilledButton(
                  key: const ValueKey('pairNext'),
                  onPressed: last ? () => Navigator.pop(context) : () => setState(() => _step++),
                  child: Text(last ? l.pairClose : l.pairNext),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
