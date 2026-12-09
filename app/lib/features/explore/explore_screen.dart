import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_text.dart';
import '../shell/feature_widgets.dart';

/// Explore: everything Bolo can help with beyond Plan and Finance, grouped,
/// with each capability's honest status from the registry. No data is
/// loaded here and nothing is connected or requested by opening it.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  static const groups = [
    FeatureGroup.everyday,
    FeatureGroup.phone,
    FeatureGroup.communication,
    FeatureGroup.knowledge,
    FeatureGroup.learning,
    FeatureGroup.business,
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(l.navExplore), backgroundColor: Colors.transparent),
      body: ListView(key: const ValueKey('exploreList'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl), children: [
        Text(l.exploreIntro, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        for (final g in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, Space.xxl, Space.xs, Space.sm),
            child: Text(
              featureGroupName(l, g),
              key: ValueKey('group-${g.name}'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          BoloCard(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xs),
            child: Column(children: [
              for (final (i, f) in featuresIn(g).indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 60),
                FeatureListTile(f),
              ],
            ]),
          ),
        ],
      ]),
    );
  }
}
