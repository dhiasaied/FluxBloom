// Renders every screen to build/screens: flutter test tool/screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/core/services/key_value_store.dart';
import 'package:fluxbloom/core/theme/flux_palette.dart';
import 'package:fluxbloom/features/game/domain/level_generator.dart';

import '../test/support.dart';

Future<void> shoot(WidgetTester tester, String name) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final view = tester.view;
  await tester.runAsync(() async {
    final image =
        await layer.toImage(Offset.zero & view.physicalSize, pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await (await File('build/screens/$name.png').create(recursive: true))
        .writeAsBytes(data!.buffer.asUint8List());
  });
}

const stars = '33323333233';

void main() {
  setUpAll(loadFonts);

  Future<void> tour(WidgetTester tester, String prefix, Size size,
      [FluxPalette? palette]) async {
    debugDisableShadows = false;
    await pumpApp(tester,
        size: size,
        still: false,
        store: MemoryStore({
          'progress.stars': stars,
          if (palette != null) 'settings.palette': palette.encode(),
        }));
    await shoot(tester, '$prefix-1-home');
    await tester.tap(find.text('PLAY'));
    await step(tester, 1500);
    await shoot(tester, '$prefix-2-game');
    final level = LevelGenerator.level(12);
    await solve(tester, level, leave: level.par ~/ 3);
    await tester.pump(const Duration(milliseconds: 90));
    await shoot(tester, '$prefix-3-turning');
    await step(tester, 1200);
    await tester.tap(find.text('HINT'));
    await step(tester, 1000);
    await shoot(tester, '$prefix-4-hint');
    await tester.tap(find.byTooltip('Restart level'));
    await step(tester, 1200);
    await solve(tester, level);
    await step(tester, 3100);
    await shoot(tester, '$prefix-5-win');
    await step(tester, 1800);
    await tester.tap(find.text('LEVELS').last);
    await step(tester);
    await shoot(tester, '$prefix-6-levels');
    await tester.tap(find.byTooltip('Back'));
    await step(tester);
    await tester.tap(find.byTooltip('Palette'));
    await step(tester);
    await shoot(tester, '$prefix-7-palette');
    debugDisableShadows = true;
  }

  testWidgets('phone', (t) => tour(t, 'phone', const Size(390, 844)));
  testWidgets('night',
      (t) => tour(t, 'night', const Size(390, 844), FluxPalette.presets[4]));
  testWidgets('landscape',
      (t) => tour(t, 'land', const Size(740, 360), FluxPalette.presets[2]));
  testWidgets('tablet',
      (t) => tour(t, 'tablet', const Size(1180, 820), FluxPalette.presets[1]));
}
