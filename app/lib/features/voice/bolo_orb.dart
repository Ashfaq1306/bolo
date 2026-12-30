import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme.dart';
import 'bolo_character.dart' show CharacterPose, FaceExpression, paintBoloFace;

/// Bolo on Home: the app icon's two signs, a glowing face on dark glass and
/// the speech-bubble ribbon around it (docs/32 § 32.1). The glass is the v1.9
/// orb (`asset/reference_AI_bot.jpeg`); the face and the ribbon make it Bolo.
/// The robot head stays for small places. Drawn in code, no image assets.
///
/// States (from [FaceExpression], docs/32 § 32.7): the face uses the same
/// poses as the robot; listening opens the glass with the microphone [level]
/// and ripples; thinking sends a light round the ribbon; success, clarify and
/// error tint the rim (the last two also warm the ribbon).
///
/// Battery: it animates only while something is happening and for a moment
/// after; idle it is a still picture (no ticker). With "remove animations"
/// on (reduced motion) it never animates.
class BoloOrb extends StatefulWidget {
  const BoloOrb({super.key, this.expression = FaceExpression.idle, this.level = 0, this.size = 220, this.onTap, this.semanticLabel, this.animate = true});

  final FaceExpression expression;

  /// 0..1 microphone loudness while listening.
  final double level;
  final double size;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool animate;

  @override
  State<BoloOrb> createState() => _BoloOrbState();
}

class _BoloOrbState extends State<BoloOrb> with SingleTickerProviderStateMixin {
  static const _busy = {FaceExpression.listening, FaceExpression.thinking, FaceExpression.speaking};

  late final Ticker _ticker = createTicker(_tick);
  final _repaint = ValueNotifier<int>(0);
  Duration? _last;
  double _t = 0;
  double _level = 0;
  late CharacterPose _pose = CharacterPose.target(widget.expression, 0, widget.level, null);

  /// Seconds left to keep moving after the state went quiet (settling).
  double _settle = 0;

  bool get _moves => widget.animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BoloOrb old) {
    super.didUpdateWidget(old);
    if (old.expression != widget.expression) _settle = 1.2;
    _sync();
  }

  void _sync() {
    if (!_moves) {
      // A still picture of the current state (speaking: mouth open).
      _pose = CharacterPose.target(widget.expression, 0, widget.expression == FaceExpression.speaking ? 0.5 : widget.level, null);
      _settle = 0;
    }
    final want = _moves && (_busy.contains(widget.expression) || _settle > 0);
    if (want && !_ticker.isActive) {
      _last = null;
      _ticker.start();
    } else if (!want && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration now) {
    // Real time settles the orb; a late frame must not make the pose jump.
    final elapsed = _last == null ? 0.0 : (now - _last!).inMicroseconds / 1e6;
    final dt = math.min(0.1, elapsed);
    _last = now;
    _t += dt;
    final e = widget.expression;
    final voice = e == FaceExpression.speaking
        ? (0.5 + 0.5 * math.sin(_t * 13) * math.sin(_t * 3.7 + 1)).clamp(0.0, 1.0)
        : e == FaceExpression.listening
            ? widget.level
            : 0.0;
    _level += (voice - _level) * (1 - math.exp(-dt * 14));
    final target = CharacterPose.target(e, _t, _level, null);
    _pose = _pose.lerpTo(target, 1 - math.exp(-dt * 10));
    if (!_busy.contains(e)) {
      _settle -= elapsed;
      if (_settle <= 0) {
        _settle = 0;
        _pose = target;
        _ticker.stop();
      }
    }
    _repaint.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orb = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: BoloOrbPainter(
          repaint: _repaint,
          time: () => _t,
          pose: () => _pose,
          level: () => widget.expression == FaceExpression.listening ? _level : 0,
          expression: widget.expression,
          dark: Theme.of(context).brightness == Brightness.dark,
        ),
      ),
    );
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(onTap: widget.onTap, behavior: HitTestBehavior.opaque, child: orb),
    );
  }
}

/// The icon's speech-bubble ribbon: a tilted band, wide where it passes in
/// front (below) and narrow behind, with the bubble's tail at the lower left.
/// Draw it once with [front] false, then the object it holds, then once with
/// [front] true. Shared with the Bolo Home concept drawing.
class BoloRibbon {
  BoloRibbon._();

  static const _tilt = -0.10;

  /// [colors]: three colours to use instead of the brand's (the device
  /// drawing: light almost off, microphone switched off).
  static void paint(Canvas canvas, Rect box, {required bool front, List<Color>? colors, double warm = 0, double orbit = 0, double glow = 0.5, double time = 0}) {
    final w = box.width, h = box.height;
    canvas.save();
    canvas.translate(box.center.dx, box.center.dy);
    canvas.rotate(_tilt);
    final outer = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    // The hole sits a little high, so the band is widest at the front.
    final inner = Rect.fromCenter(center: Offset(0, -h * 0.055), width: w * 0.905, height: h * 0.80);
    var band = Path.combine(PathOperation.difference, Path()..addOval(outer), Path()..addOval(inner));
    if (front) {
      canvas.clipRect(Rect.fromLTRB(-w, h * 0.02, w, h * 1.5));
      const a = 2.2; // lower left
      Offset on(double ang, [double k = 1]) => Offset(w / 2 * k * math.cos(ang), h / 2 * k * math.sin(ang));
      final tip = on(a, 1.42);
      final tail = Path()
        ..moveTo(on(a - 0.26, 0.97).dx, on(a - 0.26, 0.97).dy)
        ..quadraticBezierTo(on(a - 0.06, 1.1).dx, on(a - 0.06, 1.1).dy, tip.dx, tip.dy)
        ..quadraticBezierTo(on(a + 0.13, 1.12).dx, on(a + 0.13, 1.12).dy, on(a + 0.24, 0.97).dx, on(a + 0.24, 0.97).dy)
        ..close();
      band = Path.combine(PathOperation.union, band, tail);
    }
    const amber = [Color(0xFFFFDDB0), Color(0xFFFFB86B), Color(0xFFE08345)];
    final base = BoloGradients.ribbon.colors;
    final band3 = colors ?? [for (var i = 0; i < 3; i++) Color.lerp(base[i], amber[i], warm)!];
    canvas.drawPath(
      band,
      Paint()..shader = LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight, colors: band3).createShader(outer),
    );
    if (!front) {
      // Behind the glass the band is in shade, fading out towards the sides
      // where it comes round to the front.
      canvas.drawPath(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [const Color(0xFF0B0912).withValues(alpha: 0.5), const Color(0xFF0B0912).withValues(alpha: 0)],
            stops: const [0, 0.5],
          ).createShader(outer),
      );
    } else {
      // Light along the upper edge of the front, as on the icon.
      canvas.drawArc(
        inner.inflate(w * 0.008),
        0.35,
        math.pi - 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * 0.009
          ..color = Colors.white.withValues(alpha: 0.30 + 0.35 * glow),
      );
    }
    // Thinking: a light travels round, passing behind and in front.
    if (orbit > 0.01) {
      final angle = (time * 2.6) % (2 * math.pi);
      canvas.clipPath(band);
      final at = Offset(w * 0.475 * math.cos(angle), h * 0.45 * math.sin(angle));
      final r = w * 0.15;
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withValues(alpha: 0.95 * orbit),
            Colors.white.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: at, radius: r)),
      );
    }
    canvas.restore();
  }
}

class BoloOrbPainter extends CustomPainter {
  BoloOrbPainter({required Listenable repaint, required this.time, required this.pose, required this.level, required this.expression, required this.dark})
      : super(repaint: repaint);

  final double Function() time;
  final CharacterPose Function() pose;
  final double Function() level;
  final FaceExpression expression;
  final bool dark;

  // Violet glass (v1.9's folds were blue).
  static const _deep = Color(0xFF0B0716);
  static const _plum = Color(0xFF3B1F7A);
  static const _indigo = Color(0xFF4C35B8);
  static const _violet = BoloColors.violet;
  static const _pink = Color(0xFFF0A6E8);
  static const _peach = Color(0xFFF7C2A8);
  static const _ice = Color(0xFFE6DEFF);

  Color get _rimTint => switch (expression) {
        FaceExpression.success => const Color(0xFF5EEAA0),
        FaceExpression.error => const Color(0xFFFF7A90),
        FaceExpression.clarify => const Color(0xFFFFC857),
        _ => _pink,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final t = time();
    final p = pose();
    final lv = level();
    final listening = expression == FaceExpression.listening;
    final breath = expression == FaceExpression.speaking ? 0.006 * math.sin(t * 3) : 0.0;
    final c = Offset(size.width / 2, size.height * 0.455);
    final r = s * (0.335 + lv * 0.02 + breath);
    // Clarify and error warm the ribbon; success keeps the brand colours.
    final warm = expression == FaceExpression.clarify ? 1.0 : p.warm;
    final ribbon = Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.60), width: s * 0.93, height: s * 0.47);

    // Aura behind the glass.
    canvas.drawCircle(
      c,
      s * 0.5,
      Paint()
        ..shader = RadialGradient(colors: [
          _violet.withValues(alpha: dark ? (listening ? 0.42 : 0.28) : 0.20),
          _violet.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: c, radius: s * 0.5)),
    );

    // Listening: two soft rings leave the glass.
    if (p.listen > 0.02) {
      for (var i = 0; i < 2; i++) {
        final phase = (t * 0.8 + i * 0.5) % 1.0;
        canvas.drawCircle(
          c,
          r * (1.04 + 0.28 * phase),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.008
            ..color = _violet.withValues(alpha: 0.5 * (1 - phase) * p.listen),
        );
      }
    }

    BoloRibbon.paint(canvas, ribbon, front: false, warm: warm, orbit: p.orbit, glow: p.glow, time: t);
    _glass(canvas, s, c, r, t, lv);
    paintBoloFace(canvas, c - Offset(0, r * 0.12), s * 1.18, p, t, mirrored: false);
    BoloRibbon.paint(canvas, ribbon, front: true, warm: warm, orbit: p.orbit, glow: p.glow, time: t);
  }

  void _glass(Canvas canvas, double s, Offset c, double r, double t, double lv) {
    final sphere = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.15, -0.2),
          radius: 1.0,
          colors: [Color(0xFF1E1240), _deep, Color(0xFF2A1760)],
          stops: [0, 0.65, 1],
        ).createShader(sphere),
    );

    // The folds, clipped to the sphere, turning slowly while Bolo is busy.
    canvas.save();
    canvas.clipPath(Path()..addOval(sphere));
    final spin = t * 0.3;
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.sin(spin) * 0.18 + spin * 0.25);
    canvas.scale(1 + lv * 0.16);
    canvas.translate(-c.dx, -c.dy);
    for (final (i, f) in _folds.indexed) {
      _fold(canvas, c, r, f, math.sin(t * 1.3 + i * 1.7) * 0.04);
    }
    canvas.restore();

    // The face needs a dark, quiet centre: the folds show towards the rim.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.1),
          radius: 0.98,
          colors: [_deep.withValues(alpha: 0.88), _deep.withValues(alpha: 0.78), _deep.withValues(alpha: 0)],
          stops: const [0, 0.52, 1],
        ).createShader(sphere),
    );
    // Fresnel: glass is lighter at the edge.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.transparent, Colors.transparent, _ice.withValues(alpha: 0.10), _pink.withValues(alpha: 0.28)],
          stops: const [0, 0.78, 0.93, 1],
        ).createShader(sphere),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.15),
          colors: [_rimTint, _violet, _indigo, _ice, _peach, _rimTint],
        ).createShader(sphere),
    );
    // A soft crescent of light along the upper-left edge.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      math.pi * 1.08,
      math.pi * 0.36,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.06
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.035)
        ..color = Colors.white.withValues(alpha: 0.32),
    );
  }

  /// The folds: where each starts and ends (in sphere radii from the
  /// centre), how wide and bent it is, and its colours (light edge first).
  static const _folds = <_Fold>[
    _Fold(Offset(-0.85, 0.45), Offset(-0.1, -0.2), 0.36, 0.3, [_peach, _violet, _indigo]),
    _Fold(Offset(-0.7, 0.9), Offset(0.1, 0.35), 0.3, -0.25, [_pink, _violet, _deep]),
    _Fold(Offset(-0.25, -0.8), Offset(0.35, 0.6), 0.36, -0.35, [_pink, _indigo, _plum]),
    _Fold(Offset(0.2, -0.75), Offset(0.7, 0.35), 0.3, 0.25, [_ice, _violet, _deep]),
  ];

  /// One tapered ribbon along a bent centre line, lit along one edge.
  void _fold(Canvas canvas, Offset c, double r, _Fold f, double wob) {
    final a = c + f.from * r;
    final b = c + f.to * r;
    final d = b - a;
    final n = Offset(-d.dy, d.dx) / d.distance;
    final ctrl = Offset.lerp(a, b, 0.5)! + n * r * (f.bend + wob);
    Offset at(double t) => a * ((1 - t) * (1 - t)) + ctrl * (2 * (1 - t) * t) + b * (t * t);
    Offset normal(double t) {
      final tan = (ctrl - a) * (2 * (1 - t)) + (b - ctrl) * (2 * t);
      return Offset(-tan.dy, tan.dx) / tan.distance;
    }

    const steps = 18;
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      // Rounded ends, widest a little past the middle.
      final w = r * f.width * math.pow(math.sin(math.pi * t), 0.38) * (0.8 + 0.35 * t);
      left.add(at(t) + normal(t) * w);
      right.add(at(t) - normal(t) * w);
    }
    final outline = [...left, ...right.reversed];
    final path = Path()..moveTo(outline.first.dx, outline.first.dy);
    for (var i = 1; i < outline.length; i++) {
      final p = outline[i - 1], q = outline[i];
      path.quadraticBezierTo(p.dx, p.dy, (p.dx + q.dx) / 2, (p.dy + q.dy) / 2);
    }
    path.close();
    final mid = at(0.5), nm = normal(0.5);
    final across = r * f.width * 1.1;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          mid + nm * across,
          mid - nm * across,
          [f.colors[0].withValues(alpha: 0.95), f.colors[1].withValues(alpha: 0.88), f.colors[2].withValues(alpha: 0.82)],
          const [0.0, 0.42, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(BoloOrbPainter old) => old.expression != expression || old.dark != dark;
}

class _Fold {
  const _Fold(this.from, this.to, this.width, this.bend, this.colors);
  final Offset from;
  final Offset to;
  final double width;
  final double bend;
  final List<Color> colors;
}
