import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../voice/bolo_character.dart';
import 'feature_pages.dart';
import '../settings/settings_screen.dart';
import 'feature_registry.dart';
import 'feature_text.dart';

/// The primary destination on screen. Not persisted: Bolo always opens on Home.
final shellTabProvider = NotifierProvider<ShellTabNotifier, ShellTab>(ShellTabNotifier.new);

class ShellTabNotifier extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.home;

  void select(ShellTab tab) => state = tab;
}

/// The colour of each status, shared by every badge (paired with text, never
/// colour alone).
Color featureStatusColor(FeatureStatus s, ColorScheme scheme, BoloPalette palette) => switch (s) {
      FeatureStatus.available => palette.success,
      FeatureStatus.beta => palette.sky,
      FeatureStatus.comingSoon => scheme.onSurfaceVariant,
      FeatureStatus.requiresSetup => palette.warning,
      FeatureStatus.unavailable => scheme.error,
    };

/// A small status label ("Coming soon", "Needs setup"…).
class FeatureStatusBadge extends StatelessWidget {
  const FeatureStatusBadge(this.status, {super.key});
  final FeatureStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = featureStatusColor(status, Theme.of(context).colorScheme, context.palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        color: color.withValues(alpha: 0.12),
      ),
      child: Text(
        featureStatusLabel(l, status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Opens a capability the one way its registry entry allows:
/// - available with a page of its own (a tool, or a page of You) → that page;
/// - available with a tab → that tab (the real feature);
/// - not built yet, with a concept page → that page (disabled controls);
/// - everything else → its info page (what it is, its status, and, for
///   capabilities used by asking, an example and "Ask Bolo").
/// Never a silent no-op.
void openFeature(BuildContext context, WidgetRef ref, BoloFeature f) {
  if (f.status == FeatureStatus.available && f.opensDirectly) {
    final settings = settingsPageOf(f.id);
    final page = featurePage(f.id) ?? (settings == null ? null : (_) => SettingsPageScreen(settings));
    if (page != null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
    } else {
      goToTab(context, ref, f.destination.tab!);
    }
    return;
  }
  final concept = f.status == FeatureStatus.comingSoon ? featureConceptPage(f.id) : null;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: concept ?? (_) => FeatureInfoScreen(feature: f)));
}

/// Shows [tab], closing any page pushed over the shell.
void goToTab(BuildContext context, WidgetRef ref, ShellTab tab) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  ref.read(shellTabProvider.notifier).select(tab);
}

/// One capability in a list (Explore, You).
class FeatureListTile extends ConsumerWidget {
  const FeatureListTile(this.feature, {super.key});
  final BoloFeature feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final working = feature.status == FeatureStatus.available;
    return ListTile(
      key: ValueKey('feature-${feature.key}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
      leading: IconBadge(feature.icon, color: working ? context.palette.accent : scheme.onSurfaceVariant),
      title: Text(featureName(l, feature.id)),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(featureDescription(l, feature.id), maxLines: 3, overflow: TextOverflow.ellipsis),
        // Working features carry no badge: "Coming soon" never sits on
        // something that works, and a list of "Available" is just noise.
        if (!working) Padding(padding: const EdgeInsets.only(top: 6), child: FeatureStatusBadge(feature.status)),
      ]),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => openFeature(context, ref, feature),
    );
  }
}

/// The top of Plan, Finance and You: the tab's own tools (working screens,
/// e.g. Daily planner, Notes, Completed). What's coming goes below the
/// user's own content ([UpcomingFeatureStrip] as the screen's footer).
class TabHeader extends StatelessWidget {
  const TabHeader(this.group, {super.key});
  final FeatureGroup group;

  @override
  Widget build(BuildContext context) => FeatureTools(group);
}

/// Shortcuts to the working screens of [group] (no status badge: they
/// work), as an even grid of tiles: three across, two on narrow phones or
/// with large text. Tiles in a row share one height, so long Bangla labels
/// don't leave the grid ragged.
class FeatureTools extends StatelessWidget {
  const FeatureTools(this.group, {super.key});
  final FeatureGroup group;

  @override
  Widget build(BuildContext context) => FeatureGrid(toolsIn(group), keyPrefix: 'tool');
}

/// Capabilities as tiles. One that needs something first says so.
class FeatureGrid extends StatelessWidget {
  const FeatureGrid(this.features, {super.key, required this.keyPrefix});
  final List<BoloFeature> features;

  /// `tool` on a tab, `feature` in Explore.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tools = features;
    if (tools.isEmpty) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth < 340 || textScale > 1.3 ? 2 : 3;
        final rows = <Widget>[];
        for (var i = 0; i < tools.length; i += columns) {
          final row = tools.sublist(i, math.min(i + columns, tools.length));
          rows.add(Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Space.sm),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) const SizedBox(width: Space.sm),
                  Expanded(
                    child: j < row.length
                        ? _ToolTile(row[j], key: ValueKey('$keyPrefix-${row[j].key}'), name: featureName(l, row[j].id))
                        : const SizedBox.shrink(),
                  ),
                ],
              ]),
            ),
          ));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      }),
    );
  }
}

class _ToolTile extends ConsumerWidget {
  const _ToolTile(this.feature, {super.key, required this.name});
  final BoloFeature feature;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return BoloCard(
      padding: const EdgeInsets.fromLTRB(Space.sm, Space.md, Space.sm, Space.md),
      onTap: () => openFeature(context, ref, feature),
      child: Semantics(
        button: true,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconBadge(feature.icon, size: 40),
          const SizedBox(height: Space.sm),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurface),
          ),
          if (feature.status != FeatureStatus.available)
            Padding(padding: const EdgeInsets.only(top: Space.xs + 2), child: FeatureStatusBadge(feature.status)),
        ]),
      ),
    );
  }
}

/// "Coming to Bolo" strip on a tab: the capabilities of [group] that aren't
/// part of the tab's own (working) content yet. Scrolls sideways so it stays
/// one row on small phones; grows in height with large text.
class UpcomingFeatureStrip extends ConsumerWidget {
  const UpcomingFeatureStrip(this.group, {super.key});
  final FeatureGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // One with a concept page has its own place on the tab (You → Bolo Home).
    final features = [for (final f in upcomingIn(group)) if (featureConceptPage(f.id) == null) f];
    if (features.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(l.comingToBolo, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ),
      SingleChildScrollView(
        key: ValueKey('upcoming-${group.name}'),
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final f in features)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 148,
                child: BoloCard(
                  key: ValueKey('feature-${f.key}'),
                  padding: const EdgeInsets.all(12),
                  onTap: () => openFeature(context, ref, f),
                  child: Semantics(
                    button: true,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(f.icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(height: 8),
                      Text(featureName(l, f.id), maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 6),
                      FeatureStatusBadge(f.status),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 16),
    ]);
  }
}

/// The page for a capability that isn't opened directly: what it is, its
/// honest status, and the one thing the user can do about it (if any).
class FeatureInfoScreen extends ConsumerWidget {
  const FeatureInfoScreen({super.key, required this.feature});
  final BoloFeature feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final f = feature;
    final example = featureExample(l, f.id);
    final usable = f.status == FeatureStatus.available || f.status == FeatureStatus.beta;
    final tab = f.destination.tab;

    // The single action this page offers, derived from the registry.
    final (String, IconData, ShellTab)? action = switch (f.status) {
      FeatureStatus.requiresSetup => (l.featureOpenSettings, Icons.settings_rounded, ShellTab.you),
      _ when usable && f.destination == FeatureDestination.assistant => (l.featureAskBolo, Icons.graphic_eq_rounded, ShellTab.home),
      _ when usable && tab != null => (l.featureOpen, Icons.arrow_forward_rounded, tab),
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(featureGroupName(l, f.group))),
      body: SafeArea(
        child: ListView(key: const ValueKey('featureInfo'), padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconBadge(f.icon, size: 64, color: usable ? context.palette.accent : theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: Space.lg),
          Text(featureName(l, f.id), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerStart, child: FeatureStatusBadge(f.status)),
          const SizedBox(height: 16),
          Text(featureDescription(l, f.id), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          Text(featureStatusExplanation(l, f.status), style: theme.textTheme.bodyMedium),
          if (f.status == FeatureStatus.requiresSetup && f.setup != null) ...[
            const SizedBox(height: 12),
            Text(setupText(l, f.setup!), style: theme.textTheme.bodyMedium),
          ],
          if (example != null) ...[
            const SizedBox(height: 20),
            Text(l.featureTrySaying, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            BoloCard(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const BoloCharacter(size: 30, badge: true, animate: false),
                const SizedBox(width: Space.md),
                Expanded(child: Text('"$example"', style: theme.textTheme.titleMedium)),
              ]),
            ),
          ],
          if (f.permissions.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l.featurePermissionsTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in f.permissions) Chip(label: Text(permissionName(l, p))),
            ]),
            const SizedBox(height: 6),
            Text(l.featurePermissionsNote, style: theme.textTheme.bodySmall),
          ],
          if (action != null) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('featureAction'),
              onPressed: () {
                final navigator = Navigator.of(context);
                goToTab(context, ref, action.$3);
                // Straight to the switch, not to the top of You.
                if (f.setup == SetupRequirement.onlineAnswers && f.status == FeatureStatus.requiresSetup) {
                  navigator.push(MaterialPageRoute<void>(builder: (_) => const SettingsPageScreen(SettingsPage.profile)));
                }
              },
              icon: Icon(action.$2),
              label: Text(action.$1),
            ),
          ],
        ]),
      ),
    );
  }
}
