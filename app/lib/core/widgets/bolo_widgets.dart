import 'package:flutter/material.dart';

import '../theme.dart';

/// Shared building blocks of the design system: section headers, icon
/// badges, stat tiles, and empty, loading and error states. Screens compose
/// these instead of styling their own.

/// An icon on a soft tinted square: list leading icons, section icons.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 36});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.56, color: c),
    );
  }
}

/// A section title, optionally with an icon and an action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.icon, this.color, this.trailing, this.padding = const EdgeInsets.fromLTRB(0, Space.xl, 0, Space.sm)});
  final String title;
  final IconData? icon;
  final Color? color;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(children: [
        if (icon != null) ...[IconBadge(icon!, color: color, size: 30), const SizedBox(width: Space.sm + 2)],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
        ?trailing,
      ]),
    );
  }
}

/// The title row at the top of a card: an icon badge and the title.
class CardTitle extends StatelessWidget {
  const CardTitle(this.icon, this.title, {super.key, this.color, this.trailing});
  final IconData icon;
  final String title;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(children: [
      IconBadge(icon, color: color, size: 32),
      const SizedBox(width: Space.md),
      Expanded(child: Semantics(header: true, child: Text(title, style: theme.textTheme.titleMedium))),
      ?trailing,
    ]);
  }
}

/// A labelled number (money totals, counts). The value shrinks to fit
/// rather than wrapping, so long Bangla numerals never break the layout.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, required this.icon, required this.color, this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return Material(
      color: dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg), side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.md + 2),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: Space.xs + 2),
              Flexible(
                child: Text(label,
                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ]),
            const SizedBox(height: Space.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontFeatures: BoloTheme.numberFeatures),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Nothing here yet: an icon, a title, one sentence, and at most one action.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxl, horizontal: Space.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: scheme.surfaceContainerHigh, shape: BoxShape.circle),
          child: Icon(icon, size: 30, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: Space.md),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        if (message != null) ...[
          const SizedBox(height: Space.xs),
          Text(message!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
        if (action != null) ...[const SizedBox(height: Space.lg), action!],
      ]),
    );
  }
}

/// Waiting for local data or a slow step. Says what it is waiting for.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
        if (label != null) ...[
          const SizedBox(height: Space.md),
          Text(label!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ]),
    );
  }
}

/// Something failed: a plain sentence and, when it can help, a retry.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry, this.retryLabel});
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline_rounded, size: 40, color: scheme.error),
        const SizedBox(height: Space.md),
        Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
        if (onRetry != null && retryLabel != null) ...[
          const SizedBox(height: Space.lg),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(retryLabel!)),
        ],
      ]),
    );
  }
}

/// A short coloured note inside a card or sheet (privacy, warnings).
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? context.palette.info;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm + 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: c.withValues(alpha: dark ? 0.35 : 0.3)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: c),
        const SizedBox(width: Space.sm + 2),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }
}

/// One place in a list of places (You): icon, name, and one line saying what
/// is inside, so nothing is hidden behind a vague title.
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.icon, required this.title, this.subtitle, this.color, this.badge, required this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;

  /// A status label under the text (from the feature registry).
  final Widget? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
        leading: IconBadge(icon, color: color, size: 40),
        title: Text(title),
        subtitle: subtitle == null && badge == null
            ? null
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (subtitle != null) Text(subtitle!),
                if (badge != null) Padding(padding: const EdgeInsets.only(top: Space.xs + 2), child: badge),
              ]),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}

/// "Microphone is on": shown whenever the app is listening. A dot and words,
/// never colour alone; the same sign a Bolo device would use (docs/32).
class MicLivePill extends StatelessWidget {
  const MicLivePill(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final live = context.palette.live;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs + 1),
      decoration: ShapeDecoration(
        color: live.withValues(alpha: 0.12),
        shape: StadiumBorder(side: BorderSide(color: live.withValues(alpha: 0.5))),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: live, shape: BoxShape.circle)),
        const SizedBox(width: Space.sm),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface))),
      ]),
    );
  }
}
