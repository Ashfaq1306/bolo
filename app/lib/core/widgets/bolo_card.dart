import 'package:flutter/material.dart';

import '../theme.dart';

/// The one card style used across Bolo: a flat surface with a hairline
/// border and the design system's card radius. No blur, no shadows to
/// animate, so it is cheap on low-end phones.
///
/// [accent] tints the border to mark a state or category (a budget that is
/// over, a stopped service). The meaning is always also given in text.
class BoloCard extends StatelessWidget {
  const BoloCard({super.key, required this.child, this.onTap, this.accent, this.padding = const EdgeInsets.all(Space.lg), this.color});

  final Widget child;
  final VoidCallback? onTap;
  final Color? accent;
  final EdgeInsetsGeometry padding;

  /// Background override (e.g. a tinted highlight card).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final border = accent == null ? scheme.outlineVariant.withValues(alpha: dark ? 0.6 : 1) : Color.lerp(scheme.outlineVariant, accent, dark ? 0.55 : 0.45)!;
    return Material(
      color: color ?? (dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: border, width: accent == null ? 1 : 1.4),
      ),
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}
