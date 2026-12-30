import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import 'bolo_home_screen.dart' show BoloHomeDrawing, DeviceSign;

/// The planned Bolo Home pages (docs/38): what each would show, in words.
///
/// **Previews, and every one says so.** No device exists, so no name, room,
/// status or time is shown, not even an example, and the main action of each
/// page is disabled. Replace a page with the real one; don't grow it.
enum DevicePreview {
  dashboard(Icons.dashboard_outlined, DeviceSign.ready),
  details(Icons.speaker_outlined, DeviceSign.speaking),
  microphone(Icons.mic_off_outlined, DeviceSign.micOff),
  remove(Icons.delete_outline_rounded, DeviceSign.needsYou);

  const DevicePreview(this.icon, this.sign);
  final IconData icon;
  final DeviceSign sign;

  String title(AppLocalizations l) => switch (this) {
        dashboard => l.devDashTitle,
        details => l.devDetailsTitle,
        microphone => l.devMicTitle,
        remove => l.devRemoveTitle,
      };

  String action(AppLocalizations l) => switch (this) {
        dashboard => l.homeDevicePair,
        details => l.devDetailsAction,
        microphone => l.devMicAction,
        remove => l.homeDeviceRemove,
      };

  List<(IconData, String, String)> points(AppLocalizations l) => switch (this) {
        dashboard => [
            (Icons.list_alt_rounded, l.devDashList, l.devDashListBody),
            (Icons.wifi_off_rounded, l.devDashOffline, l.devDashOfflineBody),
            (Icons.inbox_outlined, l.devDashWaiting, l.devDashWaitingBody),
          ],
        details => [
            (Icons.shield_outlined, l.homeDeviceShared, l.devDetailsSharedBody),
            (Icons.history_rounded, l.homeDeviceActivity, l.devDetailsActivityBody),
            (Icons.system_update_outlined, l.homeDeviceSoftware, l.devDetailsSoftwareBody),
          ],
        microphone => [
            (Icons.toggle_off_outlined, l.devMicSwitch, l.devMicSwitchBody),
            (Icons.hearing_outlined, l.devMicBefore, l.devMicBeforeBody),
            (Icons.lightbulb_outline_rounded, l.devMicAfter, l.devMicAfterBody),
          ],
        remove => [
            (Icons.phonelink_lock_rounded, l.devRemoveOwner, l.devRemoveOwnerBody),
            (Icons.key_off_outlined, l.devRemoveNow, l.devRemoveNowBody),
            (Icons.cloud_off_outlined, l.devRemoveOffline, l.devRemoveOfflineBody),
          ],
      };
}

class DevicePreviewScreen extends StatelessWidget {
  const DevicePreviewScreen(this.page, {super.key});
  final DevicePreview page;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(page.title(l))),
      body: SafeArea(
        child: ListView(key: ValueKey('devicePreview-${page.name}'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl), children: [
          InfoBanner(key: const ValueKey('devicePreviewNotice'), icon: Icons.draw_outlined, text: l.devPreviewNotice),
          const SizedBox(height: Space.lg),
          Center(child: BoloHomeDrawing(size: 180, sign: page.sign)),
          const SizedBox(height: Space.md),
          Text(l.homeDeviceNone, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          SectionHeader(l.devWouldShow),
          BoloCard(
            child: Column(children: [
              for (final (i, (icon, title, body)) in page.points(l).indexed) ...[
                if (i > 0) const Divider(height: Space.xxl),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconBadge(icon, color: palette.accent),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: Space.xxs),
                      Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                ]),
              ],
            ]),
          ),
          const SizedBox(height: Space.xl),
          FilledButton(key: const ValueKey('devicePreviewAction'), onPressed: null, child: Text(page.action(l))),
          const SizedBox(height: Space.sm),
          Text(l.devActionNote, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}
