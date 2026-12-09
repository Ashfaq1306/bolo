import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme.dart';

/// What Bolo is doing, shown on its face.
///
/// [success] is used only after the app has confirmed a result (a record
/// saved, a tool reporting done); never for a proposal or an AI reply.
enum FaceExpression { idle, listening, thinking, speaking, success, clarify, error }

/// Every number that describes Bolo's face and body at one moment. The
/// widget moves the current pose toward the target pose each frame.
@immutable
class CharacterPose {
  const CharacterPose({
    this.eyeArc = 1,
    this.eyeRound = 0,
    this.eyeSad = 0,
    this.eyeOpen = 1,
    this.eyeScale = 1,
    this.smile = 0.8,
    this.mouthOpen = 0,
    this.mouthWidth = 1,
    this.dots = 0,
    this.sparks = 0,
    this.question = 0,
    this.mic = 0,
    this.listen = 0,
    this.orbit = 0,
    this.warm = 0,
    this.tilt = 0,
    this.bob = 0,
    this.glow = 0.5,
    this.gazeX = 0,
    this.gazeY = 0,
  });

  /// Eye shapes, blended: the icon's happy "∩" arcs, round attentive eyes,
  /// and apologetic slanted lines.
  final double eyeArc, eyeRound, eyeSad;
  final double eyeOpen; // 1 open .. 0 closed (blink)
  final double eyeScale;
  final double smile; // -1 frown .. 1.2 big smile
  final double mouthOpen; // 0 closed .. 1 wide (speaking, listening)
  final double mouthWidth;
  final double dots; // thinking dots instead of the mouth
  final double sparks; // the icon's yellow marks (success only)
  final double question; // a small "?" (asking the user)
  final double mic; // the icon's microphone (listening)
  final double listen; // ring pulse and ripples
  final double orbit; // a light travelling round the ring (thinking)
  final double warm; // ring turns warm amber (error), never alarm red
  final double tilt; // head tilt in radians
  final double bob; // vertical offset, fraction of size
  final double glow;
  final double gazeX, gazeY; // -1..1

  static double _l(double a, double b, double t) => a + (b - a) * t;

  CharacterPose lerpTo(CharacterPose b, double t) => CharacterPose(
        eyeArc: _l(eyeArc, b.eyeArc, t),
        eyeRound: _l(eyeRound, b.eyeRound, t),
        eyeSad: _l(eyeSad, b.eyeSad, t),
        eyeOpen: _l(eyeOpen, b.eyeOpen, t),
        eyeScale: _l(eyeScale, b.eyeScale, t),
        smile: _l(smile, b.smile, t),
        mouthOpen: _l(mouthOpen, b.mouthOpen, t),
        mouthWidth: _l(mouthWidth, b.mouthWidth, t),
        dots: _l(dots, b.dots, t),
        sparks: _l(sparks, b.sparks, t),
        question: _l(question, b.question, t),
        mic: _l(mic, b.mic, t),
        listen: _l(listen, b.listen, t),
        orbit: _l(orbit, b.orbit, t),
        warm: _l(warm, b.warm, t),
        tilt: _l(tilt, b.tilt, t),
        bob: _l(bob, b.bob, t),
        glow: _l(glow, b.glow, t),
        gazeX: _l(gazeX, b.gazeX, t),
        gazeY: _l(gazeY, b.gazeY, t),
      );

  CharacterPose withEyeOpen(double open) => CharacterPose(
        eyeArc: eyeArc,
        eyeRound: eyeRound,
        eyeSad: eyeSad,
        eyeOpen: open,
        eyeScale: eyeScale,
        smile: smile,
        mouthOpen: mouthOpen,
        mouthWidth: mouthWidth,
        dots: dots,
        sparks: sparks,
        question: question,
        mic: mic,
        listen: listen,
        orbit: orbit,
        warm: warm,
        tilt: tilt,
        bob: bob,
        glow: glow,
        gazeX: gazeX,
        gazeY: gazeY,
      );

  List<double> get _values => [
        eyeArc, eyeRound, eyeSad, eyeOpen, eyeScale, smile, mouthOpen, mouthWidth, dots, sparks, //
        question, mic, listen, orbit, warm, tilt, bob, glow, gazeX, gazeY,
      ];

  /// True when nothing would visibly change by moving further toward [b].
  bool closeTo(CharacterPose b) {
    final a = _values, c = b._values;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - c[i]).abs() > 0.004) return false;
    }
    return true;
  }

  /// Target pose for [e] at time [t] (seconds) with a 0..1 [level]
  /// (microphone loudness while listening, a speech rhythm while speaking)
  /// and where the user's finger is ([gaze], -1..1, null = look ahead).
  static CharacterPose target(FaceExpression e, double t, double level, Offset? gaze) {
    final gx = gaze?.dx ?? 0;
    final gy = gaze?.dy ?? 0;
    switch (e) {
      case FaceExpression.idle:
        return CharacterPose(smile: 0.8, glow: 0.5, gazeX: gx, gazeY: gy);
      case FaceExpression.listening:
        return CharacterPose(
          eyeArc: 0,
          eyeRound: 1,
          eyeScale: 1.1,
          smile: 0.35,
          mouthOpen: 0.12 + 0.55 * level, // follows your voice
          mouthWidth: 0.7,
          mic: 1,
          listen: 0.55 + 0.45 * level,
          glow: 0.75 + 0.25 * level,
          gazeX: gx,
          gazeY: gy,
        );
      case FaceExpression.thinking:
        return const CharacterPose(eyeArc: 0, eyeRound: 1, eyeScale: 0.9, smile: 0, dots: 1, orbit: 1, glow: 0.65, gazeX: 0.5, gazeY: -0.6);
      case FaceExpression.speaking:
        return CharacterPose(smile: 0.55, mouthOpen: level, mouthWidth: 0.9, glow: 0.6 + 0.3 * level, bob: -0.006 * math.sin(t * 3), gazeX: gx * 0.3);
      case FaceExpression.success:
        return CharacterPose(smile: 1.2, mouthOpen: 0.3, mouthWidth: 1.15, sparks: 1, glow: 1, tilt: 0.06, bob: -0.012 * math.sin(t * 5).abs());
      case FaceExpression.clarify:
        return const CharacterPose(eyeArc: 0, eyeRound: 1, eyeScale: 1.05, smile: 0.1, mouthWidth: 0.6, question: 1, tilt: -0.16, gazeX: -0.3, gazeY: -0.35, glow: 0.55);
      case FaceExpression.error:
        return const CharacterPose(eyeArc: 0, eyeSad: 1, smile: -0.5, mouthWidth: 0.7, warm: 1, glow: 0.3);
    }
  }
}

/// Bolo, drawn from the app icon: a glossy white helmet with a dark visor,
/// glowing blue "∩ ∩" eyes and smile, headphones with a blue ring, an
/// antenna with a glowing tip, inside the icon's blue speech-bubble ring.
/// The icon's microphone appears while listening and its yellow marks only
/// after a confirmed success.
///
/// Small sizes ([compact]) leave out the body, microphone and ripples so the
/// face stays readable at 24–40 px.
class BoloCharacterPainter extends CustomPainter {
  BoloCharacterPainter({required this.pose, required this.time, required this.compact, required this.dark, this.badge = false, super.repaint});

  final CharacterPose Function() pose;
  final double Function() time;
  final bool compact;
  final bool dark;

  /// Draw on Bolo's own deep-indigo disc (chat avatars, nav icon), so the
  /// white helmet reads on light backgrounds too.
  final bool badge;

  static const _visorTop = Color(0xFF1B2238);
  static const _visorBottom = Color(0xFF03050D);
  static const _band = Color(0xFF1D2236);
  static const _helmetTop = Color(0xFFFFFFFF);
  static const _helmetBottom = Color(0xFFD9E0F3);
  static const _ringLight = Color(0xFF86CCFF);
  static const _ringMid = Color(0xFF3D8BFF);
  static const _ringDeep = Color(0xFF1F55E6);
  static const _warmLight = Color(0xFFFFD9A8);
  static const _warm = Color(0xFFFFB86B);
  static const _warmDeep = Color(0xFFE9894B);

  @override
  void paint(Canvas canvas, Size size) {
    final p = pose();
    final t = time();
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    Offset o(double x, double y) => Offset(x * s, y * s);

    if (badge) {
      _badge(canvas, s, p, t);
      canvas.restore();
      return;
    }

    canvas.translate(0, p.bob * s);

    // Soft light behind Bolo.
    final glowRect = Rect.fromCircle(center: o(0.53, 0.47), radius: s * 0.46);
    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.sky.withValues(alpha: (dark || badge ? 0.34 : 0.22) * (0.4 + 0.6 * p.glow)),
          BoloColors.sky.withValues(alpha: 0),
        ]).createShader(glowRect),
    );

    if (!compact) _ripples(canvas, s, p, t);
    if (!compact) _body(canvas, s);
    _ring(canvas, s, p, t);
    if (!compact) _sparks(canvas, s, p);
    if (!compact) _question(canvas, s, p);

    // Head, ears, antenna and face tilt together around the head's centre.
    final head = o(0.53, 0.44);
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(-0.08 + p.tilt);
    canvas.translate(-head.dx, -head.dy);
    _leftCup(canvas, s);
    _helmet(canvas, s);
    _antenna(canvas, s, p);
    _rightCup(canvas, s, p, t);
    _visor(canvas, s, p, t);
    canvas.restore();

    if (!compact) _mic(canvas, s, p);
    canvas.restore();
  }

  /// Avatars and the navigation icon: Bolo's head on its deep-indigo disc,
  /// with the speech-bubble ring as the disc's rim, so the face is readable
  /// at 24–40 px.
  void _badge(Canvas canvas, double s, CharacterPose p, double t) {
    final c = Offset(s / 2, s / 2);
    final disc = Rect.fromCircle(center: c, radius: s / 2);
    canvas.drawOval(
      disc,
      Paint()..shader = const RadialGradient(center: Alignment(-0.3, -0.4), colors: [Color(0xFF0E2F91), BoloColors.indigo]).createShader(disc),
    );
    final rim = s * 0.075;
    canvas.drawOval(
      disc.deflate(rim / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rim
        ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _ringColors(p)).createShader(disc),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(disc.deflate(rim)));
    final head = Offset(0.53 * s, 0.44 * s);
    canvas.translate(c.dx, c.dy + s * 0.07);
    canvas.scale(1.18);
    canvas.rotate(-0.08 + p.tilt);
    canvas.translate(-head.dx, -head.dy);
    _helmet(canvas, s);
    _antenna(canvas, s, p);
    _rightCup(canvas, s, p, t);
    _visor(canvas, s, p, t);
    canvas.restore();
  }

  // ---------------- speech-bubble ring ----------------

  static const _ringCenter = Offset(0.52, 0.57);
  static const _ringRx = 0.41, _ringRy = 0.33, _ringRot = -0.18;

  List<Color> _ringColors(CharacterPose p) => [
        Color.lerp(_ringLight, _warmLight, p.warm)!,
        Color.lerp(_ringMid, _warm, p.warm)!,
        Color.lerp(_ringDeep, _warmDeep, p.warm)!,
      ];

  void _ring(Canvas canvas, double s, CharacterPose p, double t) {
    final c = _ringCenter * s;
    final pulse = 1 + 0.03 * p.listen;
    final rx = _ringRx * s * pulse, ry = _ringRy * s * pulse;
    final width = s * (compact ? 0.08 : 0.068);
    final bounds = Rect.fromCenter(center: c, width: rx * 2 + width, height: ry * 2 + width);
    final shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _ringColors(p)).createShader(bounds);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    final oval = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);

    // The bubble's tail, lower left, pointing down and out (as in the icon).
    const a = 2.25;
    Offset onRing(double ang) => Offset(rx * math.cos(ang), ry * math.sin(ang));
    final tail = Path()
      ..moveTo(onRing(a - 0.28).dx, onRing(a - 0.28).dy)
      ..quadraticBezierTo(onRing(a).dx * 1.02, onRing(a).dy * 1.25, onRing(a).dx * 1.08 - 0.02 * s, onRing(a).dy * 1.55)
      ..quadraticBezierTo(onRing(a + 0.05).dx * 1.0, onRing(a + 0.05).dy * 1.18, onRing(a + 0.2).dx, onRing(a + 0.2).dy)
      ..close();
    canvas.drawPath(tail, Paint()..shader = shader);

    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = shader,
    );
    // Glossy light along the top-left of the ring.
    if (!compact) {
      canvas.drawArc(
        oval.deflate(width * 0.18),
        3.6,
        1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * 0.22
          ..color = Colors.white.withValues(alpha: 0.45 * (1 - p.warm * 0.5)),
      );
    }
    // Thinking: a light travels round the ring.
    if (p.orbit > 0.01) {
      canvas.drawArc(
        oval,
        t * 3.2,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * 0.55
          ..color = Colors.white.withValues(alpha: 0.85 * p.orbit),
      );
    }
    canvas.restore();
  }

  void _ripples(Canvas canvas, double s, CharacterPose p, double t) {
    if (p.listen < 0.02) return;
    final c = _ringCenter * s;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    for (var i = 0; i < 2; i++) {
      final phase = ((t * 0.9) + i * 0.5) % 1.0;
      final grow = 1.04 + 0.14 * phase;
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: _ringRx * 2 * s * grow, height: _ringRy * 2 * s * grow),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012
          ..color = BoloColors.sky.withValues(alpha: 0.45 * (1 - phase) * p.listen),
      );
    }
    canvas.restore();
  }

  // ---------------- body ----------------

  void _body(Canvas canvas, double s) {
    // Inside the bubble, as on the icon: the ring hides where the body ends.
    canvas.save();
    final c = _ringCenter * s;
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    canvas.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: _ringRx * 2 * s, height: _ringRy * 2 * s)));
    canvas.rotate(-_ringRot);
    canvas.translate(-c.dx, -c.dy);
    final neck = RRect.fromRectAndRadius(Rect.fromLTRB(0.53 * s, 0.6 * s, 0.595 * s, 0.78 * s), Radius.circular(0.025 * s));
    canvas.drawRRect(neck, Paint()..color = _band);
    final dome = Rect.fromCenter(center: Offset(0.57 * s, 0.95 * s), width: 0.5 * s, height: 0.36 * s);
    final path = Path()..addOval(dome);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_helmetTop, _helmetBottom])
            .createShader(dome),
    );
    if (!dark) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.006
          ..color = const Color(0xFFB9C4E2),
      );
    }
    canvas.restore();
  }

  // ---------------- helmet, cups, antenna ----------------

  static const _headW = 0.56, _headH = 0.44;

  RRect _headShape(double s) => RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0.53 * s, 0.44 * s), width: _headW * s, height: _headH * s),
        Radius.elliptical(_headW * s * 0.47, _headH * s * 0.52),
      );

  void _helmet(Canvas canvas, double s) {
    final head = _headShape(s);
    if (!dark && !badge) {
      canvas.drawShadow(Path()..addRRect(head), const Color(0xFF1A2E7A), s * 0.03, false);
    }
    canvas.drawRRect(
      head,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_helmetTop, _helmetBottom])
            .createShader(head.outerRect),
    );
    // A darker band over the top, as on the icon's headphones.
    canvas.drawArc(
      head.outerRect.inflate(-s * 0.004),
      -1.75,
      1.45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (compact ? 0.035 : 0.028)
        ..color = _band,
    );
    if (!dark && !badge) {
      canvas.drawRRect(
        head,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.006
          ..color = const Color(0xFFB9C4E2),
      );
    }
    if (!compact) {
      // Gloss.
      canvas.drawArc(
        head.outerRect.deflate(s * 0.03),
        3.55,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.018
          ..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  void _leftCup(Canvas canvas, double s) {
    if (compact) return;
    final cup = Rect.fromCenter(center: Offset(0.265 * s, 0.47 * s), width: 0.1 * s, height: 0.18 * s);
    canvas.drawOval(cup, Paint()..color = _band);
    canvas.drawOval(cup.deflate(s * 0.012), Paint()..color = const Color(0xFFE6EBF8));
  }

  void _rightCup(Canvas canvas, double s, CharacterPose p, double t) {
    final c = Offset(0.8 * s, 0.47 * s);
    final outer = Rect.fromCenter(center: c, width: 0.13 * s, height: 0.21 * s);
    canvas.drawOval(outer.inflate(s * 0.01), Paint()..color = _band);
    canvas.drawOval(
      outer,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_helmetTop, _helmetBottom])
            .createShader(outer),
    );
    final ring = Rect.fromCenter(center: c + Offset(0.012 * s, 0), width: 0.075 * s, height: 0.14 * s);
    final light = 0.55 + 0.45 * p.glow;
    canvas.drawOval(ring, Paint()..color = _band);
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (compact ? 0.026 : 0.02)
        ..color = Color.lerp(BoloColors.sky, _warm, p.warm)!.withValues(alpha: light),
    );
  }

  void _antenna(Canvas canvas, double s, CharacterPose p) {
    final base = Offset(0.69 * s, 0.255 * s);
    final tip = Offset(0.76 * s, 0.1 * s);
    canvas.drawLine(
      base,
      tip,
      Paint()
        ..strokeWidth = s * (compact ? 0.026 : 0.018)
        ..strokeCap = StrokeCap.round
        ..color = _band,
    );
    final r = s * (compact ? 0.05 : 0.036);
    final halo = Rect.fromCircle(center: tip, radius: r * 2.4);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.faceGlow.withValues(alpha: 0.55 * p.glow),
          BoloColors.faceGlow.withValues(alpha: 0),
        ]).createShader(halo),
    );
    final ball = Rect.fromCircle(center: tip, radius: r);
    canvas.drawOval(
      ball,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.35, -0.4), colors: [Color(0xFFF1FBFF), Color(0xFF7FD4FF)]).createShader(ball),
    );
  }

  // ---------------- visor and face ----------------

  void _visor(Canvas canvas, double s, CharacterPose p, double t) {
    final v = Offset(0.51 * s, 0.465 * s);
    final vw = 0.44 * s, vh = 0.29 * s;
    final visor = RRect.fromRectAndRadius(Rect.fromCenter(center: v, width: vw, height: vh), Radius.elliptical(vw * 0.46, vh * 0.5));
    canvas.drawRRect(
      visor,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_visorTop, _visorBottom]).createShader(visor.outerRect),
    );
    if (!compact) {
      canvas.drawArc(
        visor.outerRect.deflate(s * 0.02),
        3.5,
        0.8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.01
          ..color = Colors.white.withValues(alpha: 0.2),
      );
    }

    final gaze = Offset(p.gazeX.clamp(-1.0, 1.0) * 0.03 * s, p.gazeY.clamp(-1.0, 1.0) * 0.022 * s);
    final face = Paint()
      ..color = BoloColors.faceGlow
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * (compact ? 0.036 : 0.026);
    final glowA = 0.28 * (0.5 + 0.5 * p.glow);
    final faceGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = face.strokeWidth * 2.4;

    final ew = 0.085 * s * p.eyeScale;
    for (final side in const [-1.0, 1.0]) {
      final eye = v + Offset(side * 0.097 * s, -0.024 * s) + gaze;
      final total = p.eyeArc + p.eyeRound + p.eyeSad;
      final wArc = total == 0 ? 0.0 : p.eyeArc / total;
      final wRound = total == 0 ? 0.0 : p.eyeRound / total;
      final wSad = total == 0 ? 0.0 : p.eyeSad / total;
      final open = p.eyeOpen.clamp(0.06, 1.0);
      // The icon's happy "∩" eyes.
      if (wArc > 0.02) {
        final arc = Rect.fromCenter(center: eye + Offset(0, ew * 0.25), width: ew, height: ew * 0.95 * open);
        if (!compact) canvas.drawArc(arc, math.pi, math.pi, false, faceGlow..color = BoloColors.faceGlow.withValues(alpha: glowA * wArc));
        canvas.drawArc(arc, math.pi, math.pi, false, face..color = BoloColors.faceGlow.withValues(alpha: wArc));
      }
      // Round attentive eyes.
      if (wRound > 0.02) {
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: eye + Offset(0, ew * 0.05), width: ew * 0.55, height: ew * 0.8 * open),
          Radius.circular(ew * 0.3),
        );
        final fill = Paint()..color = BoloColors.faceGlow.withValues(alpha: wRound);
        if (!compact) canvas.drawRRect(r.inflate(s * 0.012), Paint()..color = BoloColors.faceGlow.withValues(alpha: 0.22 * wRound));
        canvas.drawRRect(r, fill);
      }
      // Apologetic eyes: outer ends droop.
      if (wSad > 0.02) {
        final inner = eye + Offset(-side * ew * 0.45, -0.008 * s);
        final outer = eye + Offset(side * ew * 0.45, 0.014 * s);
        canvas.drawLine(inner, outer, face..color = BoloColors.faceGlow.withValues(alpha: wSad));
      }
    }

    // Mouth (or thinking dots).
    final m = v + Offset(0, 0.078 * s) + gaze * 0.5;
    final mouthAlpha = (1 - p.dots).clamp(0.0, 1.0);
    if (mouthAlpha > 0.02) {
      final mw = 0.06 * s * p.mouthWidth;
      final curve = p.smile * 0.045 * s;
      final upper = Path()
        ..moveTo(m.dx - mw, m.dy)
        ..quadraticBezierTo(m.dx, m.dy + curve, m.dx + mw, m.dy);
      if (p.mouthOpen > 0.04) {
        final open = Path()
          ..moveTo(m.dx - mw, m.dy)
          ..quadraticBezierTo(m.dx, m.dy + curve, m.dx + mw, m.dy)
          ..quadraticBezierTo(m.dx, m.dy + curve + p.mouthOpen * 0.075 * s, m.dx - mw, m.dy)
          ..close();
        canvas.drawPath(open, Paint()..color = BoloColors.faceGlow.withValues(alpha: 0.9 * mouthAlpha));
      }
      if (!compact) canvas.drawPath(upper, faceGlow..color = BoloColors.faceGlow.withValues(alpha: glowA * mouthAlpha));
      canvas.drawPath(upper, face..color = BoloColors.faceGlow.withValues(alpha: mouthAlpha));
    }
    if (p.dots > 0.02) {
      for (var i = 0; i < 3; i++) {
        final wave = 0.5 + 0.5 * math.sin(t * 6 - i * 0.9);
        canvas.drawCircle(
          m + Offset((i - 1) * 0.04 * s, -wave * 0.01 * s),
          s * (compact ? 0.018 : 0.012),
          Paint()..color = BoloColors.faceGlow.withValues(alpha: p.dots * (0.45 + 0.55 * wave)),
        );
      }
    }
  }

  // ---------------- icon details: sparks, question, microphone ----------------

  void _sparks(Canvas canvas, double s, CharacterPose p) {
    if (p.sparks < 0.02) return;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.038
      ..color = BoloColors.spark.withValues(alpha: p.sparks.clamp(0.0, 1.0));
    void spark(Offset from, Offset to) => canvas.drawLine(to + (from - to) * p.sparks, to, paint);
    spark(Offset(0.235 * s, 0.255 * s), Offset(0.165 * s, 0.2 * s));
    spark(Offset(0.28 * s, 0.215 * s), Offset(0.262 * s, 0.14 * s));
  }

  void _question(Canvas canvas, double s, CharacterPose p) {
    if (p.question < 0.02) return;
    final tp = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          fontFamily: BoloTheme.fontFamily,
          fontSize: s * 0.17,
          fontWeight: FontWeight.w700,
          color: BoloColors.spark.withValues(alpha: p.question.clamp(0.0, 1.0)),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(0.2 * s - tp.width / 2, 0.2 * s - tp.height / 2));
    tp.dispose();
  }

  void _mic(Canvas canvas, double s, CharacterPose p) {
    if (p.mic < 0.02) return;
    final a = p.mic.clamp(0.0, 1.0);
    final white = Paint()..color = Colors.white.withValues(alpha: a);
    final y = (1 - a) * 0.05 * s; // rises into view
    final capsule = RRect.fromRectAndRadius(Rect.fromLTRB(0.2 * s, 0.56 * s + y, 0.29 * s, 0.72 * s + y), Radius.circular(0.045 * s));
    if (!dark) canvas.drawRRect(capsule.inflate(s * 0.008), Paint()..color = const Color(0xFF9FB0D9).withValues(alpha: a));
    canvas.drawRRect(capsule, white);
    final holder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.016
      ..strokeCap = StrokeCap.round
      ..color = (dark ? Colors.white : const Color(0xFF8FA2D4)).withValues(alpha: a);
    canvas.drawArc(Rect.fromLTRB(0.175 * s, 0.6 * s + y, 0.315 * s, 0.77 * s + y), 0.15, math.pi - 0.3, false, holder);
    canvas.drawLine(Offset(0.245 * s, 0.77 * s + y), Offset(0.245 * s, 0.81 * s + y), holder);
    canvas.drawLine(Offset(0.205 * s, 0.815 * s + y), Offset(0.285 * s, 0.815 * s + y), holder);
  }

  @override
  bool shouldRepaint(BoloCharacterPainter old) => old.compact != compact || old.dark != dark || old.badge != badge;
}

/// Bolo, the assistant, at any size: Home (large, interactive), message
/// avatars and the navigation bar (small, still).
///
/// Performance: animation runs only while Bolo is busy (listening, thinking,
/// speaking, celebrating) or moving toward a new pose. When idle it stops
/// completely, apart from a blink every few seconds. With "reduce motion"
/// (or [animate] false) it is a still picture of the current state.
class BoloCharacter extends StatefulWidget {
  const BoloCharacter({
    super.key,
    this.expression = FaceExpression.idle,
    this.level = 0,
    this.size = 240,
    this.onTap,
    this.semanticLabel,
    this.pointer,
    this.animate = true,
    this.badge = false,
  });

  final FaceExpression expression;

  /// 0..1 microphone loudness while listening.
  final double level;
  final double size;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Global position of the user's finger (Bolo looks at it).
  final ValueListenable<Offset?>? pointer;
  final bool animate;
  final bool badge;

  /// Below this size the details that would turn to noise are left out.
  static const compactBelow = 72.0;

  @override
  State<BoloCharacter> createState() => _BoloCharacterState();
}

class _BoloCharacterState extends State<BoloCharacter> with SingleTickerProviderStateMixin {
  static const _busy = {FaceExpression.listening, FaceExpression.thinking, FaceExpression.speaking, FaceExpression.success};

  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier<int>(0);
  final _rand = math.Random();
  Duration? _last;
  double _t = 0;
  double _level = 0;
  double _blinkAt = -10;
  Timer? _blinkTimer;
  bool _motion = true;
  late CharacterPose _pose = CharacterPose.target(widget.expression, 0, widget.level, null);

  @override
  void initState() {
    super.initState();
    widget.pointer?.addListener(_kick);
    _scheduleBlink();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (_motion) {
      _kick();
    } else {
      if (_ticker.isActive) _ticker.stop();
      _pose = CharacterPose.target(widget.expression, 0, widget.level, null);
    }
  }

  @override
  void didUpdateWidget(BoloCharacter old) {
    super.didUpdateWidget(old);
    if (old.pointer != widget.pointer) {
      old.pointer?.removeListener(_kick);
      widget.pointer?.addListener(_kick);
    }
    if (!_motion) {
      _pose = CharacterPose.target(widget.expression, 0, widget.level, null);
      _frame.value++;
    } else if (old.expression != widget.expression || old.level != widget.level) {
      _kick();
    }
  }

  @override
  void dispose() {
    widget.pointer?.removeListener(_kick);
    _blinkTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _kick() {
    if (!_motion || !mounted || _ticker.isActive) return;
    _last = null;
    _ticker.start();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    if (!widget.animate) return;
    _blinkTimer = Timer(Duration(milliseconds: 2600 + _rand.nextInt(3400)), () {
      if (!mounted) return;
      if (widget.expression == FaceExpression.idle || widget.expression == FaceExpression.listening || widget.expression == FaceExpression.clarify) {
        _blinkAt = _t;
        _kick();
      }
      _scheduleBlink();
    });
  }

  Offset? _gaze() {
    final g = widget.pointer?.value;
    if (g == null) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final local = box.globalToLocal(g) - box.size.center(Offset.zero);
    final reach = box.size.shortestSide * 1.2;
    return Offset((local.dx / reach).clamp(-1.0, 1.0), (local.dy / reach).clamp(-1.0, 1.0));
  }

  void _tick(Duration elapsed) {
    final dt = _last == null ? 1 / 60 : ((elapsed - _last!).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    _t += dt;
    final e = widget.expression;
    final voice = e == FaceExpression.speaking
        ? (0.5 + 0.5 * math.sin(_t * 13) * math.sin(_t * 3.7 + 1)).clamp(0.0, 1.0)
        : widget.level;
    _level += (voice - _level) * (1 - math.exp(-dt * 18));
    final target = CharacterPose.target(e, _t, _level, _gaze());
    _pose = _pose.lerpTo(target, 1 - math.exp(-dt * 10));
    final sinceBlink = _t - _blinkAt;
    final blinking = sinceBlink >= 0 && sinceBlink < 0.18;
    if (blinking) _pose = _pose.withEyeOpen(1 - math.sin(math.pi * sinceBlink / 0.18));
    _frame.value++;
    if (!_busy.contains(e) && !blinking && widget.pointer?.value == null && _pose.closeTo(target)) {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final compact = widget.size < BoloCharacter.compactBelow;
    Widget picture = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: BoloCharacterPainter(
          pose: () => _pose,
          time: () => _t,
          compact: compact,
          dark: dark,
          badge: widget.badge,
          repaint: _frame,
        ),
      ),
    );
    if (widget.onTap == null) {
      return widget.semanticLabel == null
          ? ExcludeSemantics(child: picture)
          : Semantics(image: true, label: widget.semanticLabel, child: ExcludeSemantics(child: picture));
    }
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: ExcludeSemantics(child: picture)),
    );
  }
}
