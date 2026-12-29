import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_aurora.dart';
import '../../l10n/app_localizations.dart';
import '../voice/bolo_character.dart';
import 'feature_registry.dart';
import 'feature_widgets.dart';

/// The five primary destinations: Home, Plan, Finance, Explore, You.
///
/// - Each tab is built the first time it's opened, then kept (so its scroll
///   position and state survive switching tabs), docs/16 § 16.3.
/// - Android back on another tab returns to Home; back on Home leaves.
/// - Wide screens (tablets, landscape) get a navigation rail instead of the
///   bottom bar.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.pages});

  /// One page per [ShellTab], built lazily.
  final Map<ShellTab, WidgetBuilder> pages;

  static const wideBreakpoint = 720.0;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final Set<ShellTab> _built = {ShellTab.home};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tab = ref.watch(shellTabProvider);
    _built.add(tab);
    final wide = MediaQuery.sizeOf(context).width >= AppShell.wideBreakpoint;

    // Home is Bolo itself: its face (from the app icon) is the tab's icon,
    // still, dimmed when another tab is open.
    const boloIcon = BoloCharacter(size: 28, badge: true, animate: false);
    final destinations = <(ShellTab, Widget, Widget, String)>[
      (ShellTab.home, const Opacity(opacity: 0.72, child: boloIcon), boloIcon, l.navHome),
      (ShellTab.plan, const Icon(Icons.checklist_outlined), const Icon(Icons.checklist_rounded), l.navPlan),
      (ShellTab.finance, const Icon(Icons.account_balance_wallet_outlined), const Icon(Icons.account_balance_wallet_rounded), l.navFinance),
      (ShellTab.explore, const Icon(Icons.explore_outlined), const Icon(Icons.explore_rounded), l.navExplore),
      (ShellTab.you, const Icon(Icons.person_outline_rounded), const Icon(Icons.person_rounded), l.navYou),
    ];
    void select(int i) => ref.read(shellTabProvider.notifier).select(ShellTab.values[i]);

    final pages = IndexedStack(
      index: tab.index,
      children: [
        for (final t in ShellTab.values)
          _built.contains(t)
              ? KeyedSubtree(key: ValueKey('tab-${t.name}'), child: Builder(builder: widget.pages[t]!))
              : const SizedBox.shrink(),
      ],
    );

    // Home paints its own, brighter light.
    final body = Stack(fit: StackFit.expand, children: [
      if (tab != ShellTab.home) const BoloAurora(calm: true),
      pages,
    ]);

    return PopScope(
      canPop: tab == ShellTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(shellTabProvider.notifier).select(ShellTab.home);
      },
      child: Scaffold(
        body: wide
            ? Row(children: [
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: tab.index,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(icon: d.$2, selectedIcon: d.$3, label: Text(d.$4)),
                    ],
                  ),
                ),
                VerticalDivider(width: 1, color: Theme.of(context).colorScheme.outlineVariant),
                Expanded(child: body),
              ])
            : body,
        bottomNavigationBar: wide
            ? null
            // v1.9: a floating glass pill (from the founder's references);
            // the selected tab sits in a violet gradient pill.
            : _FloatingNav(
                child: NavigationBar(
                  key: const ValueKey('mainNavigation'),
                  selectedIndex: tab.index,
                  onDestinationSelected: select,
                  destinations: [
                    for (final d in destinations)
                      NavigationDestination(
                        key: ValueKey('nav-${d.$1.name}'),
                        icon: d.$2,
                        selectedIcon: d.$3,
                        label: d.$4,
                        tooltip: d.$4,
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.bar),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: dark ? 0.6 : 0.8)),
          boxShadow: Shadows.floating(scheme.brightness),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.bar),
          child: NavigationBarTheme(
            data: NavigationBarTheme.of(context).copyWith(
              backgroundColor: dark ? scheme.surfaceContainer.withValues(alpha: 0.96) : scheme.surfaceContainerLowest,
              indicatorShape: const StadiumBorder(),
              indicatorColor: scheme.primary.withValues(alpha: dark ? 0.30 : 0.16),
              height: 68,
              elevation: 0,
            ),
            child: MediaQuery.removePadding(context: context, removeBottom: true, child: child),
          ),
        ),
      ),
    );
  }
}
