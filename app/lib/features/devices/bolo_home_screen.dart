import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_widgets.dart';
import 'device_preview_screens.dart';
import 'pairing_preview_screen.dart';
import '../voice/bolo_character.dart' show CharacterPose, FaceExpression, paintBoloFace;
import '../voice/bolo_orb.dart' show BoloOrb, BoloRibbon;

/// You → Bolo Home: a concept of the dashboard for the physical assistant
/// (docs/31, docs/32 § 32.5).
///
/// **There is no device, pairing or connection behind it.** So every control
/// is disabled, no value is shown (not even an example), and the status badge
/// comes from the registry. When the device foundation exists (docs/33 R4),
/// real state replaces the disabled rows; nothing here may be faked meanwhile.
class BoloHomeScreen extends StatelessWidget {
  const BoloHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(l.featureBoloHomeName)),
      body: SafeArea(
        child: ListView(key: const ValueKey('boloHomeConcept'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl), children: [
          const Center(child: BoloHomeDrawing(size: 220)),
          const SizedBox(height: Space.sm),
          Center(child: FeatureStatusBadge(featureById(FeatureId.boloHome).status)),
          const SizedBox(height: Space.md),
          Text(l.homeDeviceHeadline, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          const SizedBox(height: Space.xs),
          Text(l.homeDeviceConcept, textAlign: TextAlign.center, style: muted),
          const SizedBox(height: Space.xl),
          BoloCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CardTitle(Icons.link_off_rounded, l.homeDeviceConnection, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: Space.md),
              Text(l.homeDeviceNone, key: const ValueKey('homeDeviceNone'), style: theme.textTheme.bodyLarge),
              const SizedBox(height: Space.md),
              FilledButton.icon(
                key: const ValueKey('homeDevicePair'),
                onPressed: null,
                icon: const Icon(Icons.add_link_rounded),
                label: Text(l.homeDevicePair),
              ),
              const SizedBox(height: Space.sm),
              Text(l.homeDevicePairNote, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
              TextButton(
                key: const ValueKey('pairPreviewOpen'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PairingPreviewScreen())),
                child: Text(l.pairPreviewOpen),
              ),
            ]),
          ),
          SectionHeader(l.devPlannedTitle),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final p in DevicePreview.values)
              OutlinedButton.icon(
                key: ValueKey('preview-${p.name}'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DevicePreviewScreen(p))),
                icon: Icon(p.icon, size: 18),
                label: Text(p.title(l)),
              ),
          ]),
          SectionHeader(l.homeSignsTitle),
          Text(l.homeSignsNote, style: muted),
          const SizedBox(height: Space.md),
          BoloCard(
            child: Column(children: [
              for (final (i, sign) in DeviceSign.values.indexed) ...[
                if (i > 0) const Divider(height: Space.xl),
                _SignRow(sign),
              ],
            ]),
          ),
          SectionHeader(l.homeDeviceControls),
          Text(l.homeDeviceControlsNote, style: muted),
          const SizedBox(height: Space.md),
          for (final (title, rows) in [
            (l.homeGroupEveryday, [
              (Icons.meeting_room_outlined, l.homeDeviceRoom),
              (Icons.volume_up_outlined, l.homeDeviceVolume),
              (Icons.record_voice_over_outlined, l.homeDeviceVoice),
            ]),
            (l.homeGroupPrivacy, [
              (Icons.mic_none_rounded, l.homeDeviceMic),
              (Icons.shield_outlined, l.homeDeviceShared),
              (Icons.history_rounded, l.homeDeviceActivity),
            ]),
            (l.homeGroupCare, [
              (Icons.wifi_rounded, l.homeDeviceWifi),
              (Icons.system_update_outlined, l.homeDeviceSoftware),
              (Icons.restart_alt_rounded, l.homeDeviceRestart),
              (Icons.delete_outline_rounded, l.homeDeviceRemove),
            ]),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: BoloCard(
                padding: const EdgeInsets.fromLTRB(Space.xs, Space.md, Space.xs, Space.xs),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                    child: Semantics(header: true, child: Text(title, style: theme.textTheme.titleSmall)),
                  ),
                  // Disabled, but still readable: the words are the content here.
                  for (final (icon, label) in rows)
                    ListTile(enabled: false, leading: Icon(icon), title: Text(label, style: TextStyle(color: theme.colorScheme.onSurfaceVariant))),
                ]),
              ),
            ),
          SectionHeader(l.homeDevicePrinciples),
          BoloCard(
            child: Column(children: [
              for (final (i, (icon, text)) in [
                (Icons.mic_off_rounded, l.homeDevicePrincipleMute),
                (Icons.visibility_off_rounded, l.homeDevicePrincipleShare),
                (Icons.phonelink_lock_rounded, l.homeDevicePrincipleMoney),
              ].indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : Space.lg),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconBadge(icon, color: palette.accent, size: 32),
                    const SizedBox(width: Space.md),
                    Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: Space.md),
          InfoBanner(icon: Icons.smartphone_rounded, text: l.homeDevicePhoneEnough),
        ]),
      ),
    );
  }
}

/// The states of docs/31 § 31.9 that the app and the device show the same way.
/// [face] is the app's own state; the microphone switch exists only on a device.
enum DeviceSign {
  ready(FaceExpression.idle),
  listening(FaceExpression.listening),
  thinking(FaceExpression.thinking),
  speaking(FaceExpression.speaking),
  needsYou(FaceExpression.clarify),
  micOff(null);

  const DeviceSign(this.face);
  final FaceExpression? face;

  (String, String) text(AppLocalizations l) => switch (this) {
        ready => (l.homeSignReady, l.homeSignReadyBody),
        listening => (l.homeSignListening, l.homeSignListeningBody),
        thinking => (l.homeSignThinking, l.homeSignThinkingBody),
        speaking => (l.homeSignSpeaking, l.homeSignSpeakingBody),
        needsYou => (l.homeSignNeedsYou, l.homeSignNeedsYouBody),
        micOff => (l.homeSignMicOff, l.homeSignMicOffBody),
      };
}

/// One state, drawn by the app's real Bolo and by the device drawing. Still
/// pictures: nothing here is a live status.
class _SignRow extends StatelessWidget {
  const _SignRow(this.sign);
  final DeviceSign sign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (name, body) = sign.text(AppLocalizations.of(context));
    final face = sign.face;
    final pictures = Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox.square(
        dimension: 64,
        child: face == null
            ? Icon(Icons.remove_rounded, color: theme.colorScheme.outlineVariant)
            : ExcludeSemantics(child: BoloOrb(expression: face, size: 64, level: 0.6, animate: false)),
      ),
      const SizedBox(width: Space.xs),
      BoloHomeDrawing(size: 76, sign: sign),
    ]);
    final words = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name, style: theme.textTheme.titleSmall),
      Text(body, style: theme.textTheme.bodySmall),
    ]);
    // Large text: the words go below, or they would get one word per line.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Align(alignment: AlignmentDirectional.centerStart, child: pictures), words]);
    }
    return Row(children: [pictures, const SizedBox(width: Space.md), Expanded(child: words)]);
  }
}

/// A still drawing of the idea: a low fabric speaker with a dark glass top,
/// Bolo's face, and the icon's ribbon as its light. Decorative (the page says
/// in words that it is a concept).
class BoloHomeDrawing extends StatelessWidget {
  const BoloHomeDrawing({super.key, this.size = 220, this.sign});
  final double size;

  /// Which state the ribbon and face show; null is the hero picture.
  final DeviceSign? sign;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(size: Size(size, size * 0.86), painter: _DevicePainter(Theme.of(context).brightness == Brightness.dark, sign)),
        ),
      );
}

class _DevicePainter extends CustomPainter {
  _DevicePainter(this.dark, this.sign);
  final bool dark;
  final DeviceSign? sign;

  static const _unlit = Color(0xFF51466B);
  static const _red = Color(0xFFE5344F);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Rect.fromLTRB(w * 0.2, h * 0.14, w * 0.8, h * 0.88);
    // Light on the wall, shadow on the table.
    final aura = Rect.fromCircle(center: Offset(w / 2, h * 0.5), radius: w * 0.5);
    canvas.drawOval(
      aura,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.violet.withValues(alpha: dark ? 0.30 : 0.20),
          BoloColors.violet.withValues(alpha: 0),
        ]).createShader(aura),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.9), width: w * 0.56, height: h * 0.07),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.5 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    final band = Rect.fromCenter(center: Offset(w / 2, h * 0.66), width: w * 0.80, height: h * 0.34);
    final pose = CharacterPose.target(sign?.face ?? FaceExpression.idle, 0, 0.6, null);
    final colors = switch (sign) {
      DeviceSign.ready => const [_unlit, _unlit, _unlit],
      DeviceSign.micOff => const [_unlit, _red, _unlit],
      _ => null,
    };
    final warm = sign == DeviceSign.needsYou ? 1.0 : 0.0;
    final glow = colors == null ? 0.8 : 0.0;
    void ribbon(bool front) => BoloRibbon.paint(canvas, band, front: front, colors: colors, warm: warm, orbit: pose.orbit, glow: glow);
    ribbon(false);

    // Body: a soft fabric dome.
    final shape = RRect.fromRectAndCorners(
      body,
      topLeft: Radius.circular(w * 0.27),
      topRight: Radius.circular(w * 0.27),
      bottomLeft: Radius.circular(w * 0.13),
      bottomRight: Radius.circular(w * 0.13),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? const [Color(0xFF4A3C66), Color(0xFF241B38), Color(0xFF151022)] : const [Color(0xFFF6F1FB), Color(0xFFD9CDEB), Color(0xFFB3A2CF)],
        ).createShader(body),
    );
    canvas.save();
    canvas.clipRRect(shape);
    final dot = Paint()..color = (dark ? Colors.white : const Color(0xFF3A2A5A)).withValues(alpha: dark ? 0.06 : 0.09);
    final step = w * 0.022;
    for (var y = h * 0.56; y < body.bottom; y += step) {
      for (var x = body.left; x < body.right; x += step) {
        canvas.drawCircle(Offset(x, y), step * 0.2, dot);
      }
    }
    canvas.restore();

    // The dark glass with Bolo's face.
    final glass = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w / 2, h * 0.375), width: w * 0.48, height: h * 0.34), Radius.circular(w * 0.145));
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.3, -0.5), radius: 1.1, colors: [Color(0xFF241646), Color(0xFF07040F)]).createShader(glass.outerRect),
    );
    canvas.drawRRect(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.007)
        ..color = BoloColors.violet.withValues(alpha: 0.7),
    );
    paintBoloFace(canvas, glass.center - Offset(0, h * 0.02), w * 0.92, pose, 0, mirrored: false);
    ribbon(true);
  }

  @override
  bool shouldRepaint(_DevicePainter old) => old.dark != dark || old.sign != sign;
}
