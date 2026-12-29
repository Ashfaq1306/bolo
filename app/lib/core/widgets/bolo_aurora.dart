import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Bolo's light behind the main tabs (docs/32 § 32.2): deep violet from the
/// top, a faint magenta lift at the lower left (the icon's ribbon) and, in
/// the dark theme only, a few fine stars. Painted once (no animation), so it
/// costs nothing while the screen is idle.
///
/// [calm]: the quieter version behind lists; the full one is Home's.
class BoloAurora extends StatelessWidget {
  const BoloAurora({super.key, this.calm = false});
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size.infinite, painter: _AuroraPainter(palette.heroGlow, dark && !calm ? palette.stars : null, dark: dark, calm: calm)),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.glow, this.stars, {required this.dark, required this.calm});
  final Color glow;
  final Color? stars;
  final bool dark;
  final bool calm;

  static const _deep = Color(0xFF4C1D95);
  static final _points = List.generate(18, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble() * 0.45, r.nextDouble()); // x, y (upper part), brightness
  });

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    void light(Offset at, double radius, Color c, double alpha) => canvas.drawRect(
          all,
          Paint()
            ..shader = RadialGradient(colors: [c.withValues(alpha: alpha), c.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: at, radius: radius)),
        );
    // Deep violet from the top right, as light through a window.
    light(Offset(size.width * 0.85, 0), size.width * (calm ? 0.95 : 1.15), dark ? _deep : glow, dark ? (calm ? 0.42 : 0.50) : (calm ? 0.28 : 0.32));
    if (!calm) {
      // Violet behind Bolo.
      light(Offset(size.width / 2, size.height * 0.3), size.width * 0.75, glow, dark ? 0.20 : 0.26);
      // The ribbon's magenta, low and faint.
      light(Offset(size.width * 0.05, size.height * 0.62), size.width * 0.7, BoloColors.magenta, dark ? 0.07 : 0.05);
    }
    final c = stars;
    if (c == null) return;
    final p = Paint();
    for (final (x, y, b) in _points) {
      p.color = c.withValues(alpha: 0.08 + b * 0.26);
      canvas.drawCircle(Offset(x * size.width, y * size.height), 0.5 + b * 0.8, p);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.glow != glow || old.stars != stars || old.dark != dark || old.calm != calm;
}
