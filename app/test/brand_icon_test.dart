// The launcher and store icons come from the founder's artwork
// (asset/Bolo_app_icon.png) through scripts/make_icons.py.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

Future<(ui.Image, ByteData)> _load(String path) async {
  final image = (await (await ui.instantiateImageCodec(File(path).readAsBytesSync())).getNextFrame()).image;
  return (image, (await image.toByteData())!);
}

void main() {
  test('the artwork the icons are made from is in the repository folder', () {
    expect(File('../asset/Bolo_app_icon.png').existsSync(), isTrue);
  });

  testWidgets('the robot stays inside the part of an adaptive icon every phone shows', (tester) async {
    await tester.runAsync(() async {
      final (img, data) = await _load('$_res/mipmap-xxxhdpi/ic_launcher_foreground.png');
      final px = img.width;
      var drawn = 0;
      for (var y = 0; y < px; y++) {
        for (var x = 0; x < px; x++) {
          final i = (y * px + x) * 4;
          final brightest = [data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2)].reduce((a, b) => a > b ? a : b);
          // Bright and solid: the robot, leaf or ribbon, not its soft edge.
          if (data.getUint8(i + 3) < 200 || brightest < 150) continue;
          drawn++;
          expect((Offset(x + 0.5, y + 0.5) - Offset(px / 2, px / 2)).distance, lessThanOrEqualTo(px * 33.5 / 108), reason: '$x,$y');
        }
      }
      expect(drawn, greaterThan(px * px ~/ 20), reason: 'the robot is there');
    });
  });

  testWidgets('the painted frame of the artwork is gone: every edge is plain ground', (tester) async {
    await tester.runAsync(() async {
      for (final path in ['assets/icon/bolo_icon_512.png', '$_res/mipmap-xxxhdpi/ic_launcher_ground.png']) {
        final (img, data) = await _load(path);
        for (var i = 0; i < img.width; i++) {
          for (final (x, y) in [(i, 0), (i, img.height - 1), (0, i), (img.width - 1, i)]) {
            expect(data.getUint8((y * img.width + x) * 4 + 2), lessThan(90), reason: '$path $x,$y');
          }
        }
      }
    });
  });
}
