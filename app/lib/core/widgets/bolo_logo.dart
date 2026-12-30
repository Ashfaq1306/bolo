import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Bolo's logo (v1.9.1, docs/32 § 32.13): a lowercase "b" that is also a
/// speech bubble, because "বলো" means "say it". It is one ribbon, magenta to
/// violet to indigo, the same that wraps Bolo on Home; inside is Bolo's face
/// on dark glass.
///
/// This is the only place the shape is defined. The launcher icons, the splash
/// and the store icon are drawn from it: `BOLO_WRITE_ICONS=1 flutter test
/// test/brand_icon_test.dart`. `ic_stat_bolo.xml` repeats it by hand.
class BoloMark {
  BoloMark._();

  // In a 100 × 100 box.
  static const centre = Offset(56, 56);
  static const radius = 27.0;
  static const stroke = 11.0;
  static const _stemX = 56 - radius;

  /// [mono]: one flat colour (themed icons, print).
  static void paint(Canvas canvas, Rect box, {Color? mono}) {
    canvas.save();
    canvas.translate(box.left, box.top);
    canvas.scale(box.width / 100, box.height / 100);
    const all = Rect.fromLTWH(16, 8, 74, 84);
    final shader = const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [Color(0xFFE65BF5), Color(0xFFB45CFA), BoloColors.violet, Color(0xFF6A5BFF)],
      stops: [0, 0.3, 0.6, 1],
    ).createShader(all);
    Paint ink([PaintingStyle style = PaintingStyle.fill]) => Paint()
      ..isAntiAlias = true
      ..style = style
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = mono == null ? shader : null
      ..color = mono ?? Colors.white;

    // The glass, then the ribbon round it.
    if (mono == null) {
      final glass = Rect.fromCircle(center: centre, radius: radius);
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = const RadialGradient(center: Alignment(-0.3, -0.5), radius: 1.15, colors: [Color(0xFF2C1A57), Color(0xFF0D0719)]).createShader(glass),
      );
    }
    final ring = Path()..addOval(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawPath(ring, ink(PaintingStyle.stroke));

    // The bubble's tail: the foot of the "b", flicking out to the left.
    final tail = Path()
      ..moveTo(_stemX - stroke / 2, 56)
      ..cubicTo(_stemX - stroke / 2, 72, 23, 82, 17, 88)
      ..cubicTo(15.4, 89.6, 16.6, 91.8, 18.9, 91.4)
      ..cubicTo(30, 89.6, 41, 87.6, 50, 82)
      ..lineTo(36, 66)
      ..close();
    canvas.drawPath(tail, ink());

    // Where the ribbon passes over itself it casts a soft shade (the fold).
    if (mono == null) {
      canvas.save();
      canvas.clipPath(Path()
        ..addOval(Rect.fromCircle(center: centre, radius: radius + stroke / 2))
        ..addOval(Rect.fromCircle(center: centre, radius: radius - stroke / 2))
        ..fillType = PathFillType.evenOdd);
      canvas.drawLine(
        const Offset(_stemX + 3, 20),
        const Offset(_stemX + 3, 46),
        Paint()
          ..strokeWidth = stroke
          ..color = const Color(0xFF1B0B45).withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2),
      );
      canvas.restore();
    }
    // The stem, drawn last: it lies on top of the bowl.
    canvas.drawLine(const Offset(_stemX, 14), const Offset(_stemX, 57), ink(PaintingStyle.stroke));

    _face(canvas, mono ?? BoloColors.faceGlow, glow: mono == null);
    canvas.restore();
  }

  static void _face(Canvas canvas, Color color, {required bool glow}) {
    final face = Path()
      ..addArc(Rect.fromCenter(center: centre + const Offset(-8.4, 0.2), width: 10.8, height: 12), math.pi * 1.06, math.pi * 0.88)
      ..addArc(Rect.fromCenter(center: centre + const Offset(8.4, 0.2), width: 10.8, height: 12), math.pi * 1.06, math.pi * 0.88)
      ..addArc(Rect.fromCenter(center: centre + const Offset(0, 4.8), width: 12, height: 10.4), math.pi * 0.14, math.pi * 0.72);
    Paint line(double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = color;
    if (glow) {
      canvas.drawPath(
          face,
          line(5.2)
            ..color = color.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2));
    }
    canvas.drawPath(face, line(4));
  }

  /// The icon's ground: a violet light rising out of obsidian.
  static void paintGround(Canvas canvas, Rect box) {
    canvas.drawRect(box, Paint()..color = BoloColors.iconBackground);
    canvas.drawRect(
      box,
      Paint()
        ..shader = const RadialGradient(center: Alignment(0.1, -0.15), radius: 0.85, colors: [Color(0xFF43258A), Color(0xFF251447), BoloColors.iconBackground], stops: [0, 0.5, 1]).createShader(box),
    );
  }
}

/// The logo in the app: the mark, and with [wordmark] the name beside it.
/// Still, and hidden from screen readers unless it carries the name.
class BoloLogo extends StatelessWidget {
  const BoloLogo({super.key, this.size = 40, this.wordmark = false});
  final double size;
  final bool wordmark;

  @override
  Widget build(BuildContext context) {
    final mark = ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: const _MarkPainter()));
    if (!wordmark) return mark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      mark,
      SizedBox(width: size * 0.12),
      Text('Bolo', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: size * 0.62, height: 1.1, letterSpacing: -0.5)),
    ]);
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) => BoloMark.paint(canvas, Offset.zero & size);
  @override
  bool shouldRepaint(_MarkPainter old) => false;
}
