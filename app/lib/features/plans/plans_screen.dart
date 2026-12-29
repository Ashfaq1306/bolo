import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_widgets.dart';

/// You → Plans: who Bolo is for, and what each plan is meant to be
/// (docs/21 § 19, docs/32 § 32.11).
///
/// **Nothing is for sale.** Only the first card describes something real.
/// There is no price, no buy button and no trial, because pricing, accounts,
/// cloud AI and billing don't exist. Don't add any of them here before those
/// do: a plan the user can't get must never look purchasable.
class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final gold = theme.brightness == Brightness.dark ? BoloColors.champagne : BoloColors.champagneDeep;
    final status = featureById(FeatureId.plans).status;
    return Scaffold(
      appBar: AppBar(title: Text(l.featurePlansName)),
      body: SafeArea(
        child: ListView(key: const ValueKey('plansList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
          Text(l.plansHeadline, style: theme.textTheme.headlineMedium),
          const SizedBox(height: Space.sm),
          Text(l.plansIntro, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: Space.xl),
          _PlanCard(
            name: l.planFree,
            who: l.planFreeWho,
            points: [l.planFree1, l.planFree2, l.planFree3],
            icon: Icons.person_rounded,
            color: palette.accent,
            badge: _Pill(l.planCurrent, palette.success, key: const ValueKey('planCurrent')),
            ready: true,
          ),
          _PlanCard(
            name: l.planPremium,
            who: l.planPremiumWho,
            points: [l.planPremium1, l.planPremium2, l.planPremium3],
            icon: Icons.workspace_premium_rounded,
            color: gold,
            badge: FeatureStatusBadge(status),
          ),
          _PlanCard(
            name: l.planBusiness,
            who: l.planBusinessWho,
            points: [l.planBusiness1, l.planBusiness2, l.planBusiness3],
            icon: Icons.apartment_rounded,
            color: palette.sky,
            badge: FeatureStatusBadge(status),
          ),
          _PlanCard(
            name: l.planGov,
            who: l.planGovWho,
            points: [l.planGov1, l.planGov2, l.planGov3],
            icon: Icons.account_balance_rounded,
            color: palette.success,
            badge: FeatureStatusBadge(status),
          ),
          InfoBanner(icon: Icons.info_outline_rounded, text: l.plansNotice),
        ]),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.name, required this.who, required this.points, required this.icon, required this.color, required this.badge, this.ready = false});
  final String name;
  final String who;
  final List<String> points;
  final IconData icon;
  final Color color;
  final Widget badge;

  /// Real today (a tick) or only intended (a dot).
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final surface = scheme.brightness == Brightness.dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: BoloCard(
        accent: color,
        padding: EdgeInsets.zero,
        child: DecoratedBox(
          // A little of the plan's colour in the corner, like light on glass.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color.alphaBlend(color.withValues(alpha: 0.20), surface), surface],
              stops: const [0, 0.6],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconBadge(icon, color: color, size: 44),
                const SizedBox(width: Space.md),
                Expanded(child: Semantics(header: true, child: Text(name, style: theme.textTheme.headlineSmall))),
              ]),
              const SizedBox(height: Space.md),
              badge,
              const SizedBox(height: Space.md),
              Text(who, style: theme.textTheme.bodyLarge),
              for (final p in points)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(ready ? Icons.check_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: color),
                    ),
                    const SizedBox(width: Space.sm + 2),
                    Expanded(child: Text(p, style: theme.textTheme.bodyMedium)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.color, {super.key});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: color.withValues(alpha: 0.12),
          shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: 0.6))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.sm + 2, vertical: 2),
          child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
        ),
      );
}
