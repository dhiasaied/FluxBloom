import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/core/services/key_value_store.dart';
import 'package:fluxbloom/features/game/domain/level_generator.dart';

import 'package:flutter/material.dart';

import 'support.dart';

/// Overflow throws in tests, so visiting each page is the assertion.
void main() {
  setUpAll(loadFonts);

  for (final size in const [
    Size(320, 568),
    Size(390, 844),
    Size(430, 932),
    Size(740, 360),
    Size(820, 1180),
    Size(1280, 800),
  ]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('fits ${size.width}x${size.height} at text x$scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await pumpApp(tester,
            size: size, store: MemoryStore({'progress.stars': '3' * 699}));
        expect(find.text('PLAY').hitTestable(), findsOneWidget);
        await tester.tap(find.text('LEVELS'));
        await step(tester);
        expect(find.text('700').hitTestable(), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await step(tester);
        await tester.tap(find.byTooltip('Palette'));
        await step(tester);
        await tester.tap(find.byTooltip('Back'));
        await step(tester);
        await tester.tap(find.text('PLAY'));
        await step(tester);
        final level = LevelGenerator.level(700);
        final board = tester.getRect(find.byKey(const ValueKey('board')));
        expect(board.width / level.cols, greaterThan(32));
        expect(find.text('HINT').hitTestable(), findsOneWidget);
        await solve(tester, level);
        await step(tester, 1500);
        expect(find.text('NEXT').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
