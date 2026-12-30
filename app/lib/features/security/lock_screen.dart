import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_aurora.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_logo.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/assistant_settings.dart';
import 'app_lock.dart';

/// Is the lock screen up? Not during a call by name: then Home itself shows
/// nothing personal, and asks to unlock for anything that needs it.
bool _covered(AppLock lock, WakeSession session) => lock.locked && !session.locked;

/// Stands above the whole app: notices Bolo leaving and coming back, and
/// keeps "back" from closing pages behind the lock screen.
class AppLockObserver extends ConsumerStatefulWidget {
  const AppLockObserver({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<AppLockObserver> createState() => _AppLockObserverState();
}

class _AppLockObserverState extends ConsumerState<AppLockObserver> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Registered before the app's own navigator, so this one is asked first.
    WidgetsBinding.instance.addObserver(this);
    if (ref.read(appLockProvider).enabled) ref.read(appLockProvider.notifier).applyRecents();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockProvider.notifier);
    if (state == AppLifecycleState.paused) lock.left();
    if (state == AppLifecycleState.resumed) lock.returned();
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_covered(ref.read(appLockProvider), ref.read(wakeSessionProvider))) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Puts the lock screen over every page, sheet and dialog. What was open
/// stays as it was (a half-typed note isn't lost), but is not painted, read
/// out or reachable.
class AppLockCover extends ConsumerWidget {
  const AppLockCover({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final covered = _covered(ref.watch(appLockProvider), ref.watch(wakeSessionProvider));
    return Stack(fit: StackFit.expand, children: [
      ExcludeFocus(
        excluding: covered,
        child: TickerMode(enabled: !covered, child: Offstage(offstage: covered, child: child)),
      ),
      if (covered) const LockScreen(),
    ]);
  }
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});
  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    // Asks once by itself; after "cancel" the button asks again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (mounted && (state == null || state == AppLifecycleState.resumed)) ref.read(appLockProvider.notifier).unlock();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider);
    return Scaffold(
      key: const ValueKey('lockScreen'),
      body: Stack(children: [
        const Positioned.fill(child: BoloAurora(horizon: true)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.xxl),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const BoloLogo(size: 96),
                const SizedBox(height: Space.xxl),
                Text(l.lockTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                const SizedBox(height: Space.sm),
                Text(l.lockBody, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                if (lock.problem != null) ...[
                  const SizedBox(height: Space.lg),
                  InfoBanner(key: const ValueKey('lockProblem'), icon: Icons.error_outline_rounded, text: l.lockFailed, color: theme.colorScheme.error),
                ],
                const SizedBox(height: Space.xxl),
                FilledButton.icon(
                  key: const ValueKey('lockOpen'),
                  onPressed: lock.asking ? null : () => ref.read(appLockProvider.notifier).unlock(),
                  icon: const Icon(Icons.lock_open_rounded),
                  label: Text(l.lockOpen),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// You → Privacy and data: the switch, and when Bolo locks.
class AppLockCard extends ConsumerWidget {
  const AppLockCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider);
    final notifier = ref.read(appLockProvider.notifier);
    return BoloCard(
      key: const ValueKey('appLockCard'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(
          Icons.fingerprint_rounded,
          l.lockSetting,
          color: context.palette.accent,
          trailing: Switch(
            key: const ValueKey('appLockSwitch'),
            value: lock.enabled,
            onChanged: lock.asking
                ? null
                : (on) async {
                    final messenger = ScaffoldMessenger.of(context);
                    final text = switch (await notifier.setEnabled(on)) {
                      OwnerCheck.confirmed => on ? l.lockIsOn : l.lockIsOff,
                      OwnerCheck.cancelled => l.lockNotChanged,
                      OwnerCheck.noScreenLock => l.lockNeedsScreenLock,
                      OwnerCheck.failed => l.lockFailed,
                    };
                    messenger.showSnackBar(SnackBar(content: Text(text), persist: false));
                  },
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(l.lockSettingBody, style: theme.textTheme.bodyMedium),
        if (lock.enabled) ...[
          const SizedBox(height: Space.md),
          Text(l.lockWhen, style: theme.textTheme.titleSmall),
          const SizedBox(height: Space.sm),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final a in LockAfter.values)
              ChoiceChip(
                key: ValueKey('lockAfter-${a.name}'),
                label: Text(switch (a) {
                  LockAfter.now => l.lockAfterNow,
                  LockAfter.oneMinute => l.lockAfterOne,
                  LockAfter.fiveMinutes => l.lockAfterFive,
                  LockAfter.halfHour => l.lockAfterThirty,
                }),
                selected: lock.after == a,
                onSelected: (_) => notifier.setAfter(a),
              ),
          ]),
          const SizedBox(height: Space.md),
          Text(l.lockLimits, style: theme.textTheme.bodySmall),
        ],
      ]),
    );
  }
}
