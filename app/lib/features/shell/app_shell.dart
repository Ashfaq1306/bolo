import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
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

    final destinations = <(ShellTab, IconData, IconData, String)>[
      (ShellTab.home, Icons.graphic_eq_outlined, Icons.graphic_eq_rounded, l.navHome),
      (ShellTab.plan, Icons.checklist_outlined, Icons.checklist_rounded, l.navPlan),
      (ShellTab.finance, Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, l.navFinance),
      (ShellTab.explore, Icons.explore_outlined, Icons.explore_rounded, l.navExplore),
      (ShellTab.you, Icons.person_outline_rounded, Icons.person_rounded, l.navYou),
    ];
    void select(int i) => ref.read(shellTabProvider.notifier).select(ShellTab.values[i]);

    final body = IndexedStack(
      index: tab.index,
      children: [
        for (final t in ShellTab.values)
          _built.contains(t)
              ? KeyedSubtree(key: ValueKey('tab-${t.name}'), child: Builder(builder: widget.pages[t]!))
              : const SizedBox.shrink(),
      ],
    );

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
                        NavigationRailDestination(icon: Icon(d.$2), selectedIcon: Icon(d.$3), label: Text(d.$4)),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ])
            : body,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                key: const ValueKey('mainNavigation'),
                selectedIndex: tab.index,
                onDestinationSelected: select,
                destinations: [
                  for (final d in destinations)
                    NavigationDestination(
                      key: ValueKey('nav-${d.$1.name}'),
                      icon: Icon(d.$2),
                      selectedIcon: Icon(d.$3),
                      label: d.$4,
                      tooltip: d.$4,
                    ),
                ],
              ),
      ),
    );
  }
}
