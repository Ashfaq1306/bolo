import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_text.dart';
import '../shell/feature_widgets.dart';
import 'feature_search.dart';

/// Explore: every function in one place (docs/32 § 32.10). Search on top,
/// then a chip per area. In each area what works comes first, as tiles; what
/// is only planned is folded away under it, with its status from the
/// registry. No data is loaded here and nothing is requested by opening it.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  /// The areas that live only here.
  static const groups = [
    FeatureGroup.everyday,
    FeatureGroup.phone,
    FeatureGroup.communication,
    FeatureGroup.knowledge,
    FeatureGroup.learning,
    FeatureGroup.business,
  ];

  /// Everything, in display order: the areas with working functions first.
  static const catalogue = [
    FeatureGroup.everyday,
    FeatureGroup.plan,
    FeatureGroup.finance,
    FeatureGroup.phone,
    FeatureGroup.communication,
    FeatureGroup.you,
    FeatureGroup.knowledge,
    FeatureGroup.learning,
    FeatureGroup.business,
  ];

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  /// Null: all areas.
  FeatureGroup? _only;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget chip(String label, FeatureGroup? g) => Padding(
          padding: const EdgeInsets.only(right: Space.sm),
          child: ChoiceChip(
            key: ValueKey('area-${g?.name ?? 'all'}'),
            label: Text(label),
            selected: _only == g,
            showCheckmark: false,
            onSelected: (_) => setState(() => _only = g),
          ),
        );
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(l.navExplore), backgroundColor: Colors.transparent),
      body: ListView(key: const ValueKey('exploreList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.xxxl), children: [
        const FeatureSearchBar(),
        const SizedBox(height: Space.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            chip(l.exploreAll, null),
            for (final g in ExploreScreen.catalogue) chip(featureGroupName(l, g), g),
          ]),
        ),
        for (final g in ExploreScreen.catalogue)
          if (_only == null || _only == g) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, Space.xs, Space.sm),
              child: Semantics(
                header: true,
                child: Text(featureGroupName(l, g),
                    key: ValueKey('group-${g.name}'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
            FeatureGrid([for (final f in featuresIn(g)) if (f.status != FeatureStatus.comingSoon) f], keyPrefix: 'feature'),
            _Coming(g, key: ValueKey('coming-${g.name}-${_only == g}'), open: _only == g),
          ],
      ]),
    );
  }
}

/// The planned functions of an area, folded so they don't hide what works.
class _Coming extends StatelessWidget {
  const _Coming(this.group, {super.key, required this.open});
  final FeatureGroup group;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final coming = [for (final f in featuresIn(group)) if (f.status == FeatureStatus.comingSoon) f];
    if (coming.isEmpty) return const SizedBox.shrink();
    final muted = theme.colorScheme.onSurfaceVariant;
    return BoloCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        key: ValueKey('comingTile-${group.name}'),
        initiallyExpanded: open,
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: muted,
        collapsedIconColor: muted,
        title: Text(l.exploreComing, style: theme.textTheme.titleSmall?.copyWith(color: muted)),
        subtitle: Text(coming.map((f) => featureName(l, f.id)).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
        children: [
          for (final f in coming) ...[const Divider(height: 1, indent: 60), FeatureListTile(f)],
        ],
      ),
    );
  }
}
