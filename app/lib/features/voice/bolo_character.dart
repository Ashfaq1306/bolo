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

/// Bolo's face (glowing eyes and mouth) centred on [v], for a figure of size
/// [s]. Shared by the robot's visor and the glass sphere on Home, so Bolo has
/// one face everywhere. [mirrored]: the canvas is flipped (the robot's head).
void paintBoloFace(Canvas canvas, Offset v, double s, CharacterPose p, double t, {bool compact = false, bool mirrored = true}) {
  final gaze = Offset((mirrored ? -1 : 1) * p.gazeX.clamp(-1.0, 1.0) * 0.028 * s, p.gazeY.clamp(-1.0, 1.0) * 0.02 * s);
  final face = Paint()
    ..color = BoloColors.faceGlow
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = s * (compact ? 0.04 : 0.03);
  final glowA = 0.24 * (0.5 + 0.5 * p.glow);
  final faceGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = face.strokeWidth * 1.9;

  final ew = 0.086 * s * p.eyeScale;
  for (final side in const [-1.0, 1.0]) {
    final eye = v + Offset(side * 0.092 * s, -0.022 * s) + gaze;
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
      if (!compact) canvas.drawRRect(r.inflate(s * 0.012), Paint()..color = BoloColors.faceGlow.withValues(alpha: 0.22 * wRound));
      canvas.drawRRect(r, Paint()..color = BoloColors.faceGlow.withValues(alpha: wRound));
    }
    // Apologetic eyes: outer ends droop.
    if (wSad > 0.02) {
      final inner = eye + Offset(-side * ew * 0.45, -0.008 * s);
      final outer = eye + Offset(side * ew * 0.45, 0.014 * s);
      canvas.drawLine(inner, outer, face..color = BoloColors.faceGlow.withValues(alpha: wSad));
    }
  }

  // Mouth (or thinking dots).
  final m = v + Offset(0, 0.072 * s) + gaze * 0.5;
  final mouthAlpha = (1 - p.dots).clamp(0.0, 1.0);
  if (mouthAlpha > 0.02) {
    final mw = 0.055 * s * p.mouthWidth;
    final curve = p.smile * 0.042 * s;
    final upper = Path()
      ..moveTo(m.dx - mw, m.dy)
      ..quadraticBezierTo(m.dx, m.dy + curve, m.dx + mw, m.dy);
    if (p.mouthOpen > 0.04) {
      final open = Path()
        ..moveTo(m.dx - mw, m.dy)
        ..quadraticBezierTo(m.dx, m.dy + curve, m.dx + mw, m.dy)
        ..quadraticBezierTo(m.dx, m.dy + curve + p.mouthOpen * 0.07 * s, m.dx - mw, m.dy)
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
        s * (compact ? 0.018 : 0.013),
        Paint()..color = BoloColors.faceGlow.withValues(alpha: p.dots * (0.45 + 0.55 * wave)),
      );
    }
  }
}

/// Bolo, drawn from the v1.8 app icon (`asset/app icon.png`): a glossy
/// lavender-white helmet turned slightly to the right, its front a dark
/// visor with a violet rim and glowing pale-cyan "∩ ∩" eyes and smile; a
/// headphone on its left with a glowing ring; an antenna with a lavender
/// ball; shoulders; all inside the icon's speech-bubble ribbon, which runs
/// from magenta at its tail (lower left) through violet to indigo, passing
/// behind the head and in front of the shoulders. A microphone rises into
/// view only while Bolo is listening; yellow sparks appear only after a
/// confirmed success.
///
/// Coordinates are fractions of the square. The head is drawn facing left
/// and mirrored, so the face matches the icon's pose.
/// Small sizes ([compact]) leave out the shoulders, microphone, ripples and
/// gloss so the face stays readable at 24–40 px.
class BoloCharacterPainter extends CustomPainter {
  BoloCharacterPainter({required this.pose, required this.time, required this.compact, required this.dark, this.badge = false, super.repaint});

  final CharacterPose Function() pose;
  final double Function() time;
  final bool compact;
  final bool dark;

  /// Draw on Bolo's own deep-indigo disc (chat avatars, nav icon), so the
  /// white helmet reads on light backgrounds too.
  final bool badge;

  // Colours sampled from the icon.
  static const _visorRim = Color(0xFF8B5CF6);
  static const _visorTop = Color(0xFF1C1340);
  static const _visorBottom = Color(0xFF05030C);
  static const _band = Color(0xFF2A1F4A);
  static const _helmetLight = Color(0xFFF7F3FF);
  static const _helmetMid = Color(0xFFDCCFFF);
  static const _helmetShade = Color(0xFF9B83E9);
  static const _ringLight = Color(0xFFF0ABFC); // shine
  static const _ringWarmEnd = BoloColors.magenta; // the tail
  static const _ringMid = BoloColors.violet;
  static const _ringCoolEnd = BoloColors.iris;
  static const _cupGlow = Color(0xFFC7B8FF);
  static const _warmLight = Color(0xFFFFDDB0);
  static const _warm = Color(0xFFFFB86B);
  static const _warmDeep = Color(0xFFE08345);
  static const _outline = Color(0xFFB9A9E6); // light theme only

  // Layout (fractions of the square).
  static const _headC = Offset(0.525, 0.40);
  static const _headW = 0.54, _headH = 0.44;
  static const _headTilt = -0.08;
  static const _ringC = Offset(0.5, 0.5);
  static const _ringRx = 0.405, _ringRy = 0.285, _ringRot = -0.1;

  @override
  void paint(Canvas canvas, Size size) {
    final p = pose();
    final t = time();
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    if (badge) {
      _badge(canvas, s, p, t);
      canvas.restore();
      return;
    }

    canvas.translate(0, p.bob * s);

    // Soft light behind Bolo.
    final glowRect = Rect.fromCircle(center: const Offset(0.52, 0.47) * s, radius: s * 0.47);
    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.violet.withValues(alpha: (dark ? 0.34 : 0.2) * (0.4 + 0.6 * p.glow)),
          BoloColors.violet.withValues(alpha: 0),
        ]).createShader(glowRect),
    );

    if (!compact) _ripples(canvas, s, p, t);
    _ring(canvas, s, p, t, front: false);
    if (!compact) {
      _body(canvas, s);
      _ring(canvas, s, p, t, front: true);
      _sparks(canvas, s, p);
      _question(canvas, s, p);
    }

    _withHeadTransform(canvas, s, p, () => _head(canvas, s, p, t));

    if (!compact) _mic(canvas, s, p, t);
    canvas.restore();
  }

  void _withHeadTransform(Canvas canvas, double s, CharacterPose p, VoidCallback draw) {
    final c = _headC * s;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(-1, 1); // the icon's pose: headphone on the left
    canvas.rotate(_headTilt + p.tilt);
    canvas.translate(-c.dx, -c.dy);
    draw();
    canvas.restore();
  }

  void _head(Canvas canvas, double s, CharacterPose p, double t) {
    _leftCup(canvas, s);
    _antenna(canvas, s, p);
    _helmet(canvas, s);
    _headband(canvas, s);
    _rightCup(canvas, s, p);
    _visor(canvas, s, p, t);
  }

  /// Avatars and the navigation icon: Bolo's head (helmet, visor, face,
  /// headphone, antenna) large on its deep-indigo disc, with the
  /// speech-bubble ring as the disc's rim.
  void _badge(Canvas canvas, double s, CharacterPose p, double t) {
    final c = Offset(s / 2, s / 2);
    final disc = Rect.fromCircle(center: c, radius: s / 2);
    canvas.drawOval(
      disc,
      Paint()..shader = const RadialGradient(center: Alignment(-0.3, -0.4), colors: [Color(0xFF2A1360), BoloColors.obsidian]).createShader(disc),
    );
    final rim = s * 0.07;
    canvas.drawOval(
      disc.deflate(rim / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rim
        ..shader = LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight, colors: _ringColors(p)).createShader(disc),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(disc.deflate(rim * 0.9)));
    // Centre the head with its headphone, a little low to leave the antenna room.
    const focus = Offset(0.49, 0.40);
    canvas.translate(c.dx - s * 0.01, c.dy + s * 0.075);
    canvas.scale(1.3);
    canvas.translate(-focus.dx * s, -focus.dy * s);
    _withHeadTransform(canvas, s, p, () => _head(canvas, s, p, t));
    canvas.restore();
  }

  // ---------------- speech-bubble ring ----------------

  List<Color> _ringColors(CharacterPose p) => [
        Color.lerp(_ringWarmEnd, _warmLight, p.warm)!,
        Color.lerp(_ringMid, _warm, p.warm)!,
        Color.lerp(_ringCoolEnd, _warmDeep, p.warm)!,
      ];

  /// The ring is drawn twice: whole, behind everything ([front] false), and
  /// its lower arc again over the shoulders ([front] true), as on the icon.
  void _ring(Canvas canvas, double s, CharacterPose p, double t, {required bool front}) {
    final c = _ringC * s;
    final pulse = 1 + 0.03 * p.listen;
    final rx = _ringRx * s * pulse, ry = _ringRy * s * pulse;
    final width = s * (compact ? 0.085 : 0.064);
    final colors = _ringColors(p);
    final bounds = Rect.fromCenter(center: c, width: rx * 2 + width, height: ry * 2 + width);
    final shader = LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight, colors: colors).createShader(bounds);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    final oval = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
    // The front part: the lower arc, from the right side round to the left.
    const frontStart = 0.25, frontSweep = 2.55;

    void tube(double start, double sweep, {bool whole = false}) {
      Paint stroke(double w) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = whole ? StrokeCap.butt : StrokeCap.round;
      final outer = stroke(width)..shader = shader;
      final inner = stroke(width * 0.3)..color = Color.lerp(_ringLight, _warmLight, p.warm)!.withValues(alpha: 0.45);
      final shine = stroke(width * 0.16)..color = Colors.white.withValues(alpha: 0.55 * (1 - p.warm * 0.5));
      if (whole) {
        canvas.drawOval(oval, outer);
        canvas.drawOval(oval.deflate(width * 0.28), inner);
      } else {
        canvas.drawArc(oval, start, sweep, false, outer);
        canvas.drawArc(oval.deflate(width * 0.28), start, sweep, false, inner);
      }
      if (!compact) canvas.drawArc(oval.deflate(width * 0.2), whole ? 3.5 : start + 0.4, whole ? 1.2 : 0.9, false, shine);
    }

    if (!front) {
      // The bubble's tail, lower left, pointing down and out.
      const a = 2.2;
      Offset on(double ang, [double k = 1]) => Offset(rx * k * math.cos(ang), ry * k * math.sin(ang));
      final tip = on(a, 1.62) + Offset(-0.01 * s, 0);
      final tail = Path()
        ..moveTo(on(a - 0.3).dx, on(a - 0.3).dy)
        ..quadraticBezierTo(on(a - 0.08, 1.18).dx, on(a - 0.08, 1.18).dy, tip.dx, tip.dy)
        ..quadraticBezierTo(on(a + 0.12, 1.12).dx, on(a + 0.12, 1.12).dy, on(a + 0.28).dx, on(a + 0.28).dy)
        ..close();
      canvas.drawPath(tail, Paint()..shader = shader);
      tube(0, 2 * math.pi, whole: true);
    } else {
      tube(frontStart, frontSweep);
    }

    // Thinking: a light travels round the ring.
    if (!front && p.orbit > 0.01) {
      canvas.drawArc(
        oval,
        t * 3.2,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * 0.5
          ..color = Colors.white.withValues(alpha: 0.85 * p.orbit),
      );
    }
    canvas.restore();
  }

  void _ripples(Canvas canvas, double s, CharacterPose p, double t) {
    if (p.listen < 0.02) return;
    final c = _ringC * s;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    for (var i = 0; i < 2; i++) {
      final phase = ((t * 0.9) + i * 0.5) % 1.0;
      final grow = 1.06 + 0.14 * phase;
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: _ringRx * 2 * s * grow, height: _ringRy * 2 * s * grow),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012
          ..color = BoloColors.violet.withValues(alpha: 0.5 * (1 - phase) * p.listen),
      );
    }
    canvas.restore();
  }

  // ---------------- shoulders ----------------

  void _body(Canvas canvas, double s) {
    // Inside the bubble: the ring's front arc covers where the body ends.
    canvas.save();
    final c = _ringC * s;
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_ringRot);
    canvas.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: _ringRx * 2 * s, height: _ringRy * 2 * s)));
    canvas.rotate(-_ringRot);
    canvas.translate(-c.dx, -c.dy);
    final neck = Rect.fromLTRB(0.44 * s, 0.57 * s, 0.54 * s, 0.67 * s);
    canvas.drawRRect(RRect.fromRectAndRadius(neck, Radius.circular(0.03 * s)), Paint()..color = _band);
    final dome = Rect.fromCenter(center: Offset(0.485 * s, 0.8 * s), width: 0.36 * s, height: 0.34 * s);
    final path = Path()..addOval(dome);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.35, -0.7), radius: 0.9, colors: [_helmetLight, _helmetMid, _helmetShade], stops: [0, 0.45, 1])
            .createShader(dome),
    );
    if (!dark) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.006
          ..color = _outline,
      );
    }
    canvas.restore();
  }

  // ---------------- helmet, headphones, antenna ----------------

  RRect _headShape(double s) => RRect.fromRectAndRadius(
        Rect.fromCenter(center: _headC * s, width: _headW * s, height: _headH * s),
        Radius.elliptical(_headW * s * 0.44, _headH * s * 0.48),
      );

  void _helmet(Canvas canvas, double s) {
    final head = _headShape(s);
    if (!dark && !badge) {
      canvas.drawShadow(Path()..addRRect(head), const Color(0xFF1A2E7A), s * 0.03, false);
    }
    canvas.drawRRect(
      head,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.45, -0.6), radius: 1.05, colors: [_helmetLight, _helmetMid, _helmetShade], stops: [0, 0.5, 1])
            .createShader(head.outerRect),
    );
    if (!dark && !badge) {
      canvas.drawRRect(
        head,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.006
          ..color = _outline,
      );
    }
    if (!compact) {
      // Gloss along the top left, as on the icon.
      canvas.drawArc(
        head.outerRect.deflate(s * 0.028),
        3.45,
        1.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.02
          ..color = Colors.white.withValues(alpha: 0.95),
      );
    }
  }

  /// The headphones' dark band, over the top of the helmet to the right cup.
  void _headband(Canvas canvas, double s) {
    final head = _headShape(s).outerRect;
    canvas.drawArc(
      head.inflate(s * 0.004),
      -1.35,
      1.05,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * (compact ? 0.04 : 0.032)
        ..color = _band,
    );
  }

  void _leftCup(Canvas canvas, double s) {
    if (compact) return;
    final cup = Rect.fromCenter(center: Offset(0.258 * s, 0.43 * s), width: 0.085 * s, height: 0.16 * s);
    canvas.drawOval(cup.inflate(s * 0.008), Paint()..color = _band);
    canvas.drawOval(cup, Paint()..color = _helmetMid);
  }

  void _rightCup(Canvas canvas, double s, CharacterPose p) {
    final c = Offset(0.8 * s, 0.41 * s);
    final outer = Rect.fromCenter(center: c, width: 0.13 * s, height: 0.225 * s);
    canvas.drawOval(outer.inflate(s * 0.012), Paint()..color = _band);
    canvas.drawOval(
      outer,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.4, -0.5), colors: [_helmetLight, _helmetMid, _helmetShade], stops: [0, 0.55, 1])
            .createShader(outer),
    );
    // The glowing ring on the cup.
    final ring = Rect.fromCenter(center: c + Offset(0.015 * s, 0), width: 0.075 * s, height: 0.148 * s);
    final light = 0.6 + 0.4 * p.glow;
    final ringColor = Color.lerp(_cupGlow, _warm, p.warm)!;
    canvas.drawOval(ring, Paint()..color = const Color(0xFF2A1A8C)); // the cup's glowing face
    if (!compact) {
      canvas.drawOval(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.034
          ..color = ringColor.withValues(alpha: 0.25 * light),
      );
    }
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (compact ? 0.026 : 0.016)
        ..color = Color.lerp(ringColor, Colors.white, 0.25)!.withValues(alpha: light),
    );
  }

  void _antenna(Canvas canvas, double s, CharacterPose p) {
    final base = Offset(0.71 * s, 0.23 * s);
    final tip = Offset(0.76 * s, 0.1 * s);
    canvas.drawLine(
      base,
      tip,
      Paint()
        ..strokeWidth = s * (compact ? 0.028 : 0.018)
        ..strokeCap = StrokeCap.round
        ..color = _helmetShade, // lavender stalk, as on the icon (the band colour vanished on obsidian)
    );
    final r = s * (compact ? 0.048 : 0.032);
    final halo = Rect.fromCircle(center: tip, radius: r * 2.6);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.violet.withValues(alpha: 0.6 * p.glow),
          BoloColors.violet.withValues(alpha: 0),
        ]).createShader(halo),
    );
    final ball = Rect.fromCircle(center: tip, radius: r);
    canvas.drawOval(
      ball,
      Paint()..shader = const RadialGradient(center: Alignment(-0.35, -0.4), colors: [Color(0xFFF6F2FF), Color(0xFFA78BFA)]).createShader(ball),
    );
  }

  // ---------------- visor and face ----------------

  void _visor(Canvas canvas, double s, CharacterPose p, double t) {
    final v = Offset(0.495 * s, 0.41 * s);
    final vw = 0.43 * s, vh = 0.3 * s;
    final visor = RRect.fromRectAndRadius(Rect.fromCenter(center: v, width: vw, height: vh), Radius.elliptical(vw * 0.44, vh * 0.48));
    final rimColor = Color.lerp(_visorRim, _warmDeep, p.warm)!;
    if (!compact) {
      canvas.drawRRect(
        visor.inflate(s * 0.012),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.02
          ..color = rimColor.withValues(alpha: 0.22 * (0.5 + 0.5 * p.glow)),
      );
    }
    canvas.drawRRect(
      visor,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.25, -0.45), radius: 1.0, colors: [_visorTop, _visorBottom]).createShader(visor.outerRect),
    );
    canvas.drawRRect(
      visor,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (compact ? 0.014 : 0.009)
        ..color = rimColor.withValues(alpha: 0.75),
    );
    if (!compact) {
      canvas.drawArc(
        visor.outerRect.deflate(s * 0.022),
        3.55,
        0.75,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.01
          ..color = Colors.white.withValues(alpha: 0.22),
      );
    }

    paintBoloFace(canvas, v, s, p, t, compact: compact);
  }

  // ---------------- icon details: sparks, question, microphone ----------------

  void _sparks(Canvas canvas, double s, CharacterPose p) {
    if (p.sparks < 0.02) return;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.036
      ..color = BoloColors.spark.withValues(alpha: p.sparks.clamp(0.0, 1.0));
    void spark(Offset from, Offset to) => canvas.drawLine(to + (from - to) * p.sparks, to, paint);
    // Upper right (the antenna is on the left in the v1.8 icon).
    spark(Offset(0.785 * s, 0.245 * s), Offset(0.84 * s, 0.195 * s));
    spark(Offset(0.738 * s, 0.215 * s), Offset(0.75 * s, 0.145 * s));
  }

  void _question(Canvas canvas, double s, CharacterPose p) {
    if (p.question < 0.02) return;
    final tp = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          fontFamily: BoloTheme.fontFamily,
          fontSize: s * 0.16,
          fontWeight: FontWeight.w700,
          color: BoloColors.spark.withValues(alpha: p.question.clamp(0.0, 1.0)),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(0.82 * s - tp.width / 2, 0.19 * s - tp.height / 2)); // upper right, clear of the antenna
    tp.dispose();
  }

  /// A microphone, lower right, that rises into view only while Bolo is
  /// listening ([CharacterPose.mic]); the v1.8 icon itself has none.
  void _mic(Canvas canvas, double s, CharacterPose p, double t) {
    final on = p.mic.clamp(0.0, 1.0);
    if (on < 0.02) return;
    final y = (1 - on) * 0.05 * s;
    final capsule = RRect.fromRectAndRadius(Rect.fromLTRB(0.705 * s, 0.52 * s + y, 0.805 * s, 0.69 * s + y), Radius.circular(0.05 * s));
    final halo = capsule.outerRect.inflate(s * 0.05);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.violet.withValues(alpha: 0.55 * on * (0.6 + 0.4 * p.listen)),
          BoloColors.violet.withValues(alpha: 0),
        ]).createShader(halo),
    );
    if (!dark) canvas.drawRRect(capsule.inflate(s * 0.007), Paint()..color = _outline.withValues(alpha: on));
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_helmetLight, _helmetMid, _helmetShade].map((c) => c.withValues(alpha: on)).toList(),
        ).createShader(capsule.outerRect),
    );
    final holder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..strokeCap = StrokeCap.round
      ..color = (dark ? _helmetMid : _helmetShade).withValues(alpha: on);
    canvas.drawArc(Rect.fromLTRB(0.68 * s, 0.565 * s + y, 0.83 * s, 0.74 * s + y), 0.15, math.pi - 0.3, false, holder);
    canvas.drawLine(Offset(0.755 * s, 0.74 * s + y), Offset(0.755 * s, 0.785 * s + y), holder);
    canvas.drawLine(Offset(0.71 * s, 0.79 * s + y), Offset(0.8 * s, 0.79 * s + y), holder);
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
