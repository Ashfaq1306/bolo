import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/bangla_digits.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_logo.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../voice/bolo_character.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/assistant_settings_card.dart';
import '../assistant/memory/memory_card.dart';
import '../assistant/profile/profile_card.dart';
import '../assistant/profile/user_profile.dart';
import '../command/capture_controller.dart';
import '../command/confirmation_sheet.dart';
import '../communication/ai_keyboard_screen.dart';
import '../migration/guest_migration.dart';
import '../records/models.dart';
import '../reminders/notification_privacy.dart';
import '../security/lock_screen.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_widgets.dart';
import '../update/update_prompt.dart';
import '../voice/voice_check_card.dart';
import 'privacy_card.dart';

/// You: who the user is to Bolo, then a short list of places (docs/32 § 32.9).
/// Until v1.9 this was one page of twelve cards; each card is unchanged and
/// now lives on one of the pages below ([SettingsPage]).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.title, this.header, this.footer});

  /// Shown as the app-bar title instead of the default (the shell's tab name).
  final String? title;

  /// Shown under the user's card (the tab's tools).
  final Widget? header;

  /// Shown last (the shell's "Coming to Bolo" strip).
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final waiting = ref.watch(inboxItemsProvider).value ?? const [];
    void open(SettingsPage page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsPageScreen(page)));

    Widget group(List<Widget> rows) => BoloCard(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Column(children: [
            for (final (i, r) in rows.indexed) ...[if (i > 0) const Divider(height: 1, indent: 68), r],
          ]),
        );
    Widget row(SettingsPage page, Color color) => SettingsRow(
          key: ValueKey('you-${page.name}'),
          icon: page.icon,
          title: page.title(l),
          subtitle: page.contents(l),
          color: color,
          onTap: () => open(page),
        );
    final home = featureById(FeatureId.boloHome);
    final plans = featureById(FeatureId.plans);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title ?? l.settingsTitle), backgroundColor: Colors.transparent),
      body: ListView(key: const ValueKey('youList'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl), children: [
        const _YouCard(),
        const SizedBox(height: Space.md),
        ?header,
        // Sentences saved while Bolo couldn't handle them: never buried.
        if (waiting.isNotEmpty) ...[const InboxCard(), const SizedBox(height: Space.md)],
        SectionHeader(l.youSettings, padding: const EdgeInsets.fromLTRB(Space.xs, Space.sm, 0, Space.sm)),
        group([
          row(SettingsPage.profile, palette.sky),
          row(SettingsPage.assistant, palette.accent),
          row(SettingsPage.look, palette.spark),
          row(SettingsPage.notifications, palette.live),
          row(SettingsPage.privacy, palette.success),
          row(SettingsPage.app, Theme.of(context).colorScheme.onSurfaceVariant),
        ]),
        // Who Bolo is for. Its status comes from the registry.
        const SizedBox(height: Space.md),
        BoloCard(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          accent: Theme.of(context).brightness == Brightness.dark ? BoloColors.champagne : BoloColors.champagneDeep,
          child: SettingsRow(
            key: const ValueKey('you-plans'),
            icon: plans.icon,
            title: l.featurePlansName,
            subtitle: l.youPlansBody,
            color: Theme.of(context).brightness == Brightness.dark ? BoloColors.champagne : BoloColors.champagneDeep,
            badge: FeatureStatusBadge(plans.status),
            onTap: () => openFeature(context, ref, plans),
          ),
        ),
        SectionHeader(l.youDevices, padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.sm)),
        group([
          SettingsRow(
            key: const Key('ai-keyboard-entry'),
            icon: Icons.keyboard_voice_rounded,
            title: l.aiTitle,
            subtitle: l.aiSubtitle,
            color: palette.sky,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AiKeyboardScreen())),
          ),
          SettingsRow(
            key: const ValueKey('you-boloHome'),
            icon: home.icon,
            title: l.featureBoloHomeName,
            subtitle: l.featureBoloHomeDesc,
            color: palette.accent,
            badge: FeatureStatusBadge(home.status),
            onTap: () => openFeature(context, ref, home),
          ),
        ]),
        if (footer != null) ...[const SizedBox(height: Space.xxl), footer!],
      ]),
    );
  }
}

/// The pages of You. [contents] says what is inside, so every setting can be
/// found from the list.
enum SettingsPage {
  profile(Icons.face_rounded),
  assistant(Icons.graphic_eq_rounded),
  look(Icons.palette_outlined),
  notifications(Icons.notifications_none_rounded),
  privacy(Icons.shield_outlined),
  app(Icons.info_outline_rounded);

  const SettingsPage(this.icon);
  final IconData icon;

  String title(AppLocalizations l) => switch (this) {
        profile => l.profileTitle,
        assistant => l.assistantTitle,
        look => l.youLookTitle,
        notifications => l.featureNotificationsName,
        privacy => l.youPrivacyTitle,
        app => l.youAppTitle,
      };

  String contents(AppLocalizations l) => switch (this) {
        profile => l.youProfileBody,
        assistant => l.youAssistantBody,
        look => l.youLookBody,
        notifications => l.youNotifyBody,
        privacy => l.youPrivacyBody,
        app => l.youAppBody,
      };

  List<Widget> get cards => switch (this) {
        profile => const [ProfileCard(), MemoryCard()],
        assistant => const [AssistantSettingsCard(), _VoiceRepliesCard(), VoiceCheckCard()],
        look => const [_LanguageCard(), AppearanceCard()],
        notifications => const [_SummaryCard()],
        privacy => const [_PrivacyCard(), AppLockCard(), PrivacyFactsCard(), _PhonePowersCard(), InboxCard()],
        app => const [_VersionCard(), _AccountCard()],
      };
}

class SettingsPageScreen extends StatelessWidget {
  const SettingsPageScreen(this.page, {super.key});
  final SettingsPage page;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(page.title(AppLocalizations.of(context)))),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.xxxl), children: [
            for (final card in page.cards) Padding(padding: const EdgeInsets.only(bottom: Space.md), child: card),
          ]),
        ),
      );
}

/// The user at the top of You: their name if they gave one, and where their
/// records are kept.
class _YouCard extends ConsumerWidget {
  const _YouCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final registered = ref.watch(registeredUidProvider) != null;
    final email = registered ? ref.watch(currentUserProvider)?.email ?? '' : '';
    return BoloCard(
      child: Row(children: [
        const BoloCharacter(size: 52, badge: true, animate: false),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ref.watch(userProfileProvider).name ?? l.navYou, style: theme.textTheme.titleLarge),
            Text(registered ? l.accountSecured(email) : l.youGuest,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard();

  @override
  Widget build(BuildContext context) => BoloCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CardTitle(Icons.translate_rounded, AppLocalizations.of(context).language, color: context.palette.sky),
          const SizedBox(height: Space.md),
          const LanguageSettings(showTitle: false),
        ]),
      );
}

class _VoiceRepliesCard extends ConsumerWidget {
  const _VoiceRepliesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return BoloCard(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.record_voice_over_outlined),
          title: Text(l.voiceReplies),
          value: ref.watch(voiceRepliesProvider),
          onChanged: (v) => ref.read(voiceRepliesProvider.notifier).set(v),
        ),
        if (ref.watch(voiceRepliesProvider))
          FutureBuilder<bool>(
            future: ref.read(voiceReplyProvider).isAvailable(lang),
            builder: (context, snap) => snap.data == false
                ? Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: Text(l.voiceUnavailable, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  )
                : const SizedBox.shrink(),
          ),
      ]),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.wb_twilight_rounded, l.summaryTime, color: context.palette.spark),
        const SizedBox(height: Space.sm),
        DropdownButton<int>(
          key: const ValueKey('summaryHour'),
          value: ref.watch(summaryHourProvider),
          isExpanded: true,
          items: [
            DropdownMenuItem(value: -1, child: Text(l.off)),
            for (final h in [7, 8, 9, 12, 18, 19, 20, 21, 22, 23])
              DropdownMenuItem(value: h, child: Text(localDigits('${h.toString().padLeft(2, '0')}:00', lang))),
          ],
          onChanged: (h) async {
            if (h == null) return;
            await ref.read(summaryHourProvider.notifier).set(h);
            if (h >= 0 && context.mounted) await ensureReminderPermissions(context, ref);
          },
        ),
        SwitchListTile(
          key: const ValueKey('hideNotificationText'),
          contentPadding: EdgeInsets.zero,
          title: Text(l.notifyHideTitle),
          subtitle: Text(l.notifyHideBody),
          value: ref.watch(hideNotificationTextProvider),
          onChanged: (on) async {
            await ref.read(hideNotificationTextProvider.notifier).set(on);
            // Alarms already set carry the old text.
            await ref.read(reminderSchedulerProvider).resync(reminders: await ref.read(remindersProvider.future), tasks: await ref.read(tasksProvider.future));
          },
        ),
      ]),
    );
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final migration = ref.watch(migrationStatusProvider);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.account_circle_outlined, l.account),
        const SizedBox(height: Space.sm),
        if (ref.watch(registeredUidProvider) == null)
          // Account sign-up returns with registered sync (Phase 2). Linking
          // now would hide the guest data, which lives only on this phone.
          Text(l.guestLocalOnly)
        else
          Text(l.accountSecured(ref.watch(currentUserProvider)?.email ?? '')),
        if (migration != null) _MigrationLine(migration),
      ]),
    );
  }
}

class _VersionCard extends ConsumerWidget {
  const _VersionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const BoloLogo(key: ValueKey('aboutLogo'), size: 48),
          const SizedBox(width: Space.md),
          Expanded(
            child: FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snap) => Text(
                snap.hasData ? l.appVersion(localDigits('${snap.data!.version} (${snap.data!.buildNumber})', lang)) : '',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ]),
        const SizedBox(height: Space.md),
        FilledButton.tonal(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final updater = ref.read(appUpdaterProvider);
            final update = await updater.check();
            if (!context.mounted) return;
            if (update == null) {
              messenger.showSnackBar(SnackBar(content: Text(l.upToDate)));
            } else {
              await showUpdateDialog(context, updater, update);
            }
          },
          child: Text(l.checkUpdates),
        ),
      ]),
    );
  }
}

/// Sentences kept for later (offline, or not handled): process or leave.
class InboxCard extends ConsumerWidget {
  const InboxCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final inbox = ref.watch(inboxItemsProvider).value ?? const [];
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.inbox_outlined, l.inbox),
        if (inbox.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Text(l.inboxEmpty, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        for (final item in inbox)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(item.fromVoice ? Icons.mic_rounded : Icons.keyboard_rounded),
            title: Text(item.text),
            trailing: FilledButton.tonal(
              onPressed: () async {
                final capture = ref.read(captureControllerProvider.notifier);
                await ref.read(inboxStoreProvider).remove(item);
                await capture.submit(
                  item.text,
                  source: item.fromVoice ? RecordSource.voice : RecordSource.text,
                );
              },
              child: Text(l.process),
            ),
          ),
      ]),
    );
  }
}

class _PhonePowersCard extends StatelessWidget {
  const _PhonePowersCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.devices_rounded, l.devicePowers),
        const SizedBox(height: Space.sm),
        Text(l.devicePowersBody),
        const SizedBox(height: Space.sm),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          Chip(avatar: const Icon(Icons.mic_rounded, size: 18), label: Text(l.navToday)),
          Chip(avatar: const Icon(Icons.record_voice_over_rounded, size: 18), label: Text(l.voiceReplies.split('(').first.trim())),
          Chip(avatar: const Icon(Icons.contacts_rounded, size: 18), label: Text(l.pickContact)),
          Chip(avatar: const Icon(Icons.edit_calendar_rounded, size: 18), label: Text(l.addToCalendar)),
          Chip(avatar: const Icon(Icons.document_scanner_rounded, size: 18), label: Text(l.scanReceipt)),
          Chip(avatar: const Icon(Icons.notifications_rounded, size: 18), label: Text(l.remindersTitle)),
        ]),
      ]),
    );
  }
}

class _PrivacyCard extends ConsumerWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.shield_outlined, l.privacy, color: context.palette.success),
        const SizedBox(height: Space.sm),
        // This build understands speech on the phone unless the AI backend is on.
        Text(ref.watch(cloudAiEligibleProvider) ? l.privacyBody : l.privacyBodyOnDevice),
      ]),
    );
  }
}

/// Light, dark, or follow the phone. Writes [themeModeProvider] (stored on
/// the phone); the whole app switches at once.
class AppearanceCard extends ConsumerWidget {
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mode = ref.watch(themeModeProvider);
    final options = [
      (ThemeMode.dark, Icons.dark_mode_outlined, l.themeDark),
      (ThemeMode.light, Icons.light_mode_outlined, l.themeLight),
      (ThemeMode.system, Icons.brightness_auto_outlined, l.themeSystem),
    ];
    return BoloCard(
      key: const ValueKey('appearanceCard'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(Icons.palette_outlined, l.themeTitle, color: context.palette.spark),
        const SizedBox(height: Space.sm),
        Text(l.themeHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: Space.md),
        // Chips wrap onto a second line with large text instead of overflowing.
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final (value, icon, label) in options)
            ChoiceChip(
              key: ValueKey('theme-${value.name}'),
              avatar: Icon(icon, size: 18),
              label: Text(label),
              selected: mode == value,
              showCheckmark: false,
              onSelected: (_) => ref.read(themeModeProvider.notifier).set(value),
            ),
        ]),
      ]),
    );
  }
}

/// Progress of the one-time move of earlier data onto this phone.
class _MigrationLine extends StatelessWidget {
  const _MigrationLine(this.status);
  final MigrationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final text = switch (status.phase) {
      MigrationPhase.notNeeded => null,
      MigrationPhase.running => l.migrationRunning,
      MigrationPhase.cacheOnly => l.migrationCacheOnly,
      MigrationPhase.done => status.copied == 0 ? null : l.migrationDone(localDigits('${status.copied}', lang)),
      MigrationPhase.failed => l.migrationFailed,
    };
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        Icon(
          status.phase == MigrationPhase.failed ? Icons.error_outline_rounded : Icons.phone_android_rounded,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ]),
    );
  }
}

/// App language and speaking language (Settings). Two separate choices,
/// each backed by its single app-wide provider; the home-screen toggle and
/// the mic chip write the same providers, so they always agree.
class LanguageSettings extends ConsumerWidget {
  const LanguageSettings({super.key, this.showTitle = true});

  /// False inside a card that already has the title.
  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (showTitle) ...[Text(l.language, style: theme.textTheme.titleMedium), const SizedBox(height: Space.sm)],
      SegmentedButton<String>(
        key: const ValueKey('settingsLanguage'),
        segments: const [
          // Language names stay in their own script (not translated).
          ButtonSegment(value: 'bn', label: Text('বাংলা')),
          ButtonSegment(value: 'en', label: Text('English')),
        ],
        selected: {ref.watch(localeProvider).languageCode},
        onSelectionChanged: (s) => ref.read(localeProvider.notifier).set(s.first),
      ),
      const SizedBox(height: 16),
      Text(l.speechLanguage, style: theme.textTheme.titleMedium),
      Text(l.speechLanguageHelp, style: theme.textTheme.bodySmall),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        key: const ValueKey('settingsSpeechLanguage'),
        segments: const [
          ButtonSegment(value: 'bn-BD', label: Text('বাংলা (bn-BD)')),
          ButtonSegment(value: 'en-US', label: Text('English')),
        ],
        selected: {ref.watch(speechLocaleProvider)},
        onSelectionChanged: (s) => ref.read(speechLocaleProvider.notifier).set(s.first),
      ),
    ]);
  }
}

/// The one-time language choice on a new install (docs/14 § 14.1). Uses the
/// same [LanguageSettings] as Settings, so it writes the same app-wide state.
Future<void> showLanguageOnboarding(BuildContext context) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l = AppLocalizations.of(context);
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        // First run (v1.9 welcome, from the founder's references): Bolo says
        // hello over soft waves, one privacy line, then the two languages.
        // One step only; permissions are asked when first needed.
        final headline = l.welcomeHeadline;
        final accent = l.welcomeAccent;
        final at = headline.indexOf(accent);
        final big = theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.2);
        return Dialog.fullscreen(
          child: Scaffold(
            body: Stack(children: [
              const Positioned(top: 0, left: 0, right: 0, height: 320, child: _WelcomeWaves()),
              SafeArea(
                child: Column(children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Center(child: BoloLogo(key: ValueKey('welcomeLogo'), size: 44, wordmark: true)),
                        const SizedBox(height: Space.lg),
                        const Center(child: BoloCharacter(key: ValueKey('onboardingBolo'), size: 132, animate: false)),
                        const SizedBox(height: Space.xl),
                        Text(l.onboardingWelcome, style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: Space.xs),
                        Text.rich(
                          at < 0
                              ? TextSpan(text: headline)
                              : TextSpan(children: [
                                  TextSpan(text: headline.substring(0, at)),
                                  TextSpan(text: accent, style: TextStyle(color: scheme.primary)),
                                  TextSpan(text: headline.substring(at + accent.length)),
                                ]),
                          key: const ValueKey('welcomeHeadline'),
                          style: big,
                        ),
                        const SizedBox(height: Space.lg),
                        InfoBanner(icon: Icons.lock_outline_rounded, text: l.onboardingPrivacy),
                        const SizedBox(height: Space.xl),
                        Text(l.languageOnboardingTitle, style: theme.textTheme.titleMedium),
                        const SizedBox(height: Space.xs),
                        Text(l.languageOnboardingBody, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: Space.lg),
                        const LanguageSettings(),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.lg),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey('languageOnboardingContinue'),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), shape: const StadiumBorder()),
                        onPressed: () => Navigator.pop(context),
                        child: Text(l.welcomeGetStarted),
                      ),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );

/// Soft violet waves behind the welcome (drawn in code, no image).
class _WelcomeWaves extends StatelessWidget {
  const _WelcomeWaves();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(child: CustomPaint(painter: _WavesPainter(scheme.primary, scheme.surface, scheme.brightness == Brightness.dark)));
  }
}

class _WavesPainter extends CustomPainter {
  _WavesPainter(this.color, this.surface, this.dark);
  final Color color;
  final Color surface;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.35 + i * 0.12);
      final amp = size.height * (0.10 - i * 0.015);
      final path = Path()..moveTo(0, 0)..lineTo(0, y);
      path.cubicTo(size.width * 0.3, y - amp * 2, size.width * 0.6, y + amp * 2, size.width, y - amp);
      path..lineTo(size.width, 0)..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withValues(alpha: (dark ? 0.22 : 0.14) - i * 0.04), surface.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) => old.color != color || old.dark != dark;
}
