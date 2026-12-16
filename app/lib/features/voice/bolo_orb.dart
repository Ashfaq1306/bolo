import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme.dart';
import 'bolo_character.dart' show FaceExpression;

/// Bolo's voice: a glass orb with soft iridescent lobes turning inside it
/// (v1.9, from the founder's reference `asset/reference_AI_bot.jpeg`).
///
/// The orb is Bolo *listening, thinking and talking*; the robot from the app
/// icon stays Bolo's face in small places (the Home tab, chat replies, the
/// welcome screen). Drawn in code, no image assets.
///
/// States (from [FaceExpression]): idle (still), listening (the lobes open
/// with the microphone [level]), thinking (they turn faster), speaking
/// (a slow breath), success / clarify / error (a short tint of the rim).
///
/// Battery: like the robot, it animates only while something is happening
/// and for a moment after; idle it is a still picture (no ticker). With
/// "remove animations" on (reduced motion) it never animates.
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

  /// Seconds left to keep moving after the state went quiet (settling).
  double _settle = 0;

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
    final want = widget.animate && !_reduced && (_busy.contains(widget.expression) || _settle > 0);
    if (want && !_ticker.isActive) {
      _last = null;
      _ticker.start();
    } else if (!want && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration now) {
    final dt = _last == null ? 0.0 : (now - _last!).inMicroseconds / 1e6;
    _last = now;
    final speed = switch (widget.expression) {
      FaceExpression.thinking => 1.6,
      FaceExpression.listening => 0.7 + widget.level * 1.2,
      FaceExpression.speaking => 0.55,
      _ => 0.35,
    };
    _t += dt * speed;
    _level += (widget.level - _level) * math.min(1, dt * 10);
    if (!_busy.contains(widget.expression)) {
      _settle -= dt;
      if (_settle <= 0) {
        _settle = 0;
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

class BoloOrbPainter extends CustomPainter {
  BoloOrbPainter({required Listenable repaint, required this.time, required this.level, required this.expression, required this.dark}) : super(repaint: repaint);

  final double Function() time;
  final double Function() level;
  final FaceExpression expression;
  final bool dark;

  // Colours sampled from the reference orb.
  static const _deep = Color(0xFF0A0B2E);
  static const _indigo = Color(0xFF2A2FA8);
  static const _blue = Color(0xFF3D5BFF);
  static const _violet = Color(0xFF8B5CF6);
  static const _pink = Color(0xFFF0A6E8);
  static const _peach = Color(0xFFF7C2A8);
  static const _ice = Color(0xFFDDE6FF);

  Color get _rimTint => switch (expression) {
        FaceExpression.success => const Color(0xFF5EEAA0),
        FaceExpression.error => const Color(0xFFFF7A90),
        FaceExpression.clarify => const Color(0xFFFFC857),
        _ => _pink,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final t = time();
    final lv = level();
    final listening = expression == FaceExpression.listening;
    final speaking = expression == FaceExpression.speaking;
    final breath = speaking ? 0.012 * math.sin(t * 6) : 0.0;
    final r = s * (0.40 + lv * 0.03 + breath);

    // Aura behind the glass.
    final aura = Paint()
      ..shader = RadialGradient(colors: [
        BoloColors.violet.withValues(alpha: dark ? (listening ? 0.42 : 0.28) : 0.22),
        BoloColors.violet.withValues(alpha: 0),
      ]).createShader(Rect.fromCircle(center: c, radius: s * 0.5));
    canvas.drawCircle(c, s * 0.5, aura);

    final sphere = Rect.fromCircle(center: c, radius: r);
    // Glass body: dark core, lighter towards the rim.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.15, -0.2),
          radius: 1.0,
          colors: [const Color(0xFF15124A), _deep, const Color(0xFF1B1550)],
          stops: const [0, 0.65, 1],
        ).createShader(sphere),
    );

    // The folds, clipped to the sphere: soft ribbons crossing it on the
    // diagonal, as in the reference (lower left to upper right).
    canvas.save();
    canvas.clipPath(Path()..addOval(sphere));
    final spin = t * 0.35;
    final open = 1 + lv * 0.16;
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.sin(spin) * 0.18 + spin * 0.25);
    canvas.scale(open);
    canvas.translate(-c.dx, -c.dy);
    for (final (i, f) in _folds.indexed) {
      final wob = math.sin(t * 1.3 + i * 1.7) * 0.04;
      _fold(canvas, c, r, f, wob);
    }
    // A soft inner glow so the centre isn't flat.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: [_blue.withValues(alpha: 0.16 + lv * 0.2), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: r * 0.8)),
    );
    canvas.restore();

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

    // Iridescent rim.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..shader = SweepGradient(
          transform: GradientRotation(spin * 0.5),
          colors: [_rimTint, _violet, _blue, _ice, _peach, _rimTint],
        ).createShader(sphere),
    );
    // Glass highlight: a soft crescent along the upper-left edge.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      math.pi * 1.05,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.07
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.04)
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    // And a glint on the lower right.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.93),
      math.pi * 0.15,
      math.pi * 0.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.03
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.02)
        ..color = _pink.withValues(alpha: 0.4),
    );
  }

  /// The folds: where each starts and ends (in sphere radii from the
  /// centre), how wide and bent it is, and its colours (light edge first).
  static const _folds = <_Fold>[
    _Fold(Offset(-0.85, 0.45), Offset(-0.1, -0.2), 0.36, 0.3, [_peach, _violet, _indigo]),
    _Fold(Offset(-0.7, 0.9), Offset(0.1, 0.35), 0.3, -0.25, [_pink, _violet, _deep]),
    _Fold(Offset(-0.25, -0.8), Offset(0.35, 0.6), 0.36, -0.35, [_pink, _blue, _indigo]),
    _Fold(Offset(0.2, -0.75), Offset(0.7, 0.35), 0.3, 0.25, [_ice, _blue, _deep]),
    _Fold(Offset(-0.45, -0.05), Offset(0.55, 0.05), 0.24, 0.45, [_ice, _violet, _blue]),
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
    // A soft shadow under the fold gives it depth.
    canvas.save();
    canvas.translate(-nm.dx * r * 0.05, -nm.dy * r * 0.05);
    canvas.drawPath(path, Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.05));
    canvas.restore();
    // Across the fold: light on the lit side, deep on the other.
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
    // Along the fold: it fades into the glass at its far end.
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(a, b, [Colors.transparent, Colors.transparent, BoloOrbPainter._deep.withValues(alpha: 0.45)], const [0.0, 0.6, 1.0]),
    );
    // The lit edge (not to the very tips).
    final lit = left.sublist(2, left.length - 3);
    final edge = Path()..moveTo(lit.first.dx, lit.first.dy);
    for (final p in lit.skip(1)) {
      edge.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.03
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.018)
        ..color = Colors.white.withValues(alpha: 0.45),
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
