// The launcher, splash and store icons are drawn from BoloMark, so the icon and
// the logo in the app can't drift apart.
//   BOLO_WRITE_ICONS=1 flutter test test/brand_icon_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bolo_app/core/widgets/bolo_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

/// Adaptive layers are 108 dp, of which a circle of 66 dp is always visible.
const _markInForeground = 0.56;

Future<ui.Image> _draw(int px, void Function(Canvas, Rect) paint) {
  final r = ui.PictureRecorder();
  final box = Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble());
  paint(Canvas(r), box);
  return r.endRecording().toImage(px, px);
}

Rect _centred(Rect b, double part) {
  final s = b.width * part;
  // The mark's own weight sits slightly low and right in its box.
  return Rect.fromLTWH(b.center.dx - s * 0.52, b.center.dy - s * 0.505, s, s);
}

void _ground(Canvas c, Rect b) => BoloMark.paintGround(c, b);
void _foreground(Canvas c, Rect b) => BoloMark.paint(c, _centred(b, _markInForeground));
void _legacy(Canvas c, Rect b) {
  c.clipRRect(RRect.fromRectAndRadius(b.deflate(b.width * 0.03), Radius.circular(b.width * 0.23)));
  _ground(c, b);
  BoloMark.paint(c, _centred(b, 0.80));
}

void _store(Canvas c, Rect b) {
  _ground(c, b); // Play rounds the corners itself
  BoloMark.paint(c, _centred(b, 0.76));
}

final _files = <String, (int, void Function(Canvas, Rect))>{
  for (final (d, k) in [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) ...{
    '$_res/mipmap-$d/ic_launcher.png': ((48 * k).round(), _legacy),
    '$_res/mipmap-$d/ic_launcher_foreground.png': ((108 * k).round(), _foreground),
    '$_res/mipmap-$d/ic_launcher_ground.png': ((108 * k).round(), _ground),
  },
  'assets/icon/bolo_icon_512.png': (512, _store),
  '../asset/bolo_logo_1024.png': (1024, _store),
  '../asset/bolo_mark_1024.png': (1024, (c, b) => BoloMark.paint(c, b)),
};

void main() {
  testWidgets('every icon file is the logo in the code', (tester) async {
    await tester.runAsync(() async {
      for (final MapEntry(key: path, value: (px, paint)) in _files.entries) {
        final img = await _draw(px, paint);
        if (Platform.environment['BOLO_WRITE_ICONS'] == '1') {
          File(path).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        }
        final file = (await (await ui.instantiateImageCodec(File(path).readAsBytesSync())).getNextFrame()).image;
        expect((file.width, file.height), (px, px), reason: path);
        final a = (await img.toByteData())!, b = (await file.toByteData())!;
        var diff = 0;
        for (var i = 0; i < a.lengthInBytes; i++) {
          diff += (a.getUint8(i) - b.getUint8(i)).abs();
        }
        // Rounding differs a little between machines; a different drawing doesn't pass.
        expect(diff / a.lengthInBytes, lessThan(2), reason: '$path: run with BOLO_WRITE_ICONS=1');
      }
    });
  });

  testWidgets('the mark stays inside the part of an adaptive icon every phone shows', (tester) async {
    await tester.runAsync(() async {
      const px = 432;
      final data = (await (await _draw(px, _foreground)).toByteData())!;
      for (var y = 0; y < px; y++) {
        for (var x = 0; x < px; x++) {
          if (data.getUint8((y * px + x) * 4 + 3) < 128) continue;
          expect((Offset(x + 0.5, y + 0.5) - const Offset(px / 2, px / 2)).distance, lessThanOrEqualTo(px * 33 / 108), reason: '$x,$y');
        }
      }
    });
  });
}
