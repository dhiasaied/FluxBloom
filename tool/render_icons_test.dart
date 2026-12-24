// Draws the launcher icons: flutter test tool/render_icons_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/core/theme/flux_palette.dart';
import 'package:fluxbloom/core/theme/flux_tokens.dart';
import 'package:fluxbloom/features/game/view/pipe_painter.dart';

void _paint(Canvas canvas, double s, double zoom) {
  final t = FluxTokens.from(FluxPalette.standard);
  canvas
    ..drawRect(Offset.zero & Size.square(s), Paint()..color = t.leaf)
    ..drawRect(
        Rect.fromLTWH(0, 0, s, s),
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(s * .25, s * .1), s * .9, [lighten(t.leaf, .35), t.leaf]))
    ..translate(s / 2, s / 2)
    ..scale(s * zoom)
    ..save()
    ..scale(1.5);
  // One pipe crosses the icon, water running into the open flower.
  PipeArt.pipe(canvas, t, const TileVisual(mask: 6, wet: 1, inflow: 1), .4);
  canvas
    ..restore()
    ..drawCircle(Offset.zero, .33, Paint()..color = Colors.white);
  PipeArt.flower(canvas, t, radius: .3, turn: math.pi / 10);
}

Future<void> _write(String path, int size, {double zoom = 1}) async {
  final recorder = ui.PictureRecorder();
  _paint(Canvas(recorder), size.toDouble(), zoom);
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  testWidgets('render icons', (tester) async {
    await tester.runAsync(() async {
      const android = {'m': 48, 'h': 72, 'xh': 96, 'xxh': 144, 'xxxh': 192};
      for (final MapEntry(:key, :value) in android.entries) {
        await _write(
            'android/app/src/main/res/mipmap-${key}dpi/ic_launcher.png', value);
      }
      for (final size in [192, 512]) {
        await _write('web/icons/Icon-$size.png', size);
        await _write('web/icons/Icon-maskable-$size.png', size, zoom: .8);
      }
      await _write('web/favicon.png', 32);
      final ios = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
      for (final file in ios.listSync().whereType<File>()) {
        final m = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$')
            .firstMatch(file.path);
        if (m == null) continue;
        await _write(
            file.path, (double.parse(m[1]!) * int.parse(m[2]!)).round());
      }
    });
  });
}
