import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/core/services/feedback_service.dart';
import 'package:fluxbloom/core/services/key_value_store.dart';
import 'package:fluxbloom/core/theme/flux_tokens.dart';
import 'package:fluxbloom/features/game/domain/level_generator.dart';
import 'package:fluxbloom/features/game/view/game_screen.dart';
import 'package:fluxbloom/features/levels/levels_screen.dart';
import 'package:fluxbloom/features/palette/color_wheel.dart';

import 'support.dart';

void main() {
  setUpAll(loadFonts);

  for (final still in [true, false]) {
    testWidgets('play, win, save and move on (reduced motion: $still)',
        (tester) async {
      final store = MemoryStore();
      final sounds = RecordingPlayer();
      await pumpApp(tester, store: store, sounds: sounds, still: still);
      await tester.tap(find.text('PLAY'));
      await step(tester);
      expect(find.text('LEVEL 1'), findsOneWidget);
      final level = LevelGenerator.level(1);
      expect(find.text('Par ${level.par}'), findsOneWidget);

      await solve(tester, level);
      expect(store.values['progress.stars'], '3',
          reason: 'saved before the celebration');
      await step(tester, 4000);
      expect(find.text('IN FULL BLOOM!'), findsOneWidget);
      expect(
          sounds.played, containsAll([Sfx.turn, Sfx.flow, Sfx.bloom, Sfx.win]));

      await tester.tap(find.text('NEXT'));
      await step(tester);
      expect(find.text('LEVEL 2'), findsOneWidget);
      expect(find.text('Moves 0'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await step(tester);
      expect(find.text('Level 2'), findsOneWidget);
    });
  }

  testWidgets('undo, hint and restart update the counters', (tester) async {
    await pumpApp(tester, store: MemoryStore({'progress.stars': '3' * 11}));
    await tester.tap(find.text('PLAY'));
    await step(tester);
    final level = LevelGenerator.level(12);
    await tapTile(tester, level, 0);
    await tapTile(tester, level, 1);
    await step(tester, 100);
    expect(find.text('Moves 2'), findsOneWidget);
    await tester.tap(find.text('UNDO'));
    await step(tester, 100);
    expect(find.text('Moves 1'), findsOneWidget);
    await tester.tap(find.text('HINT'));
    await step(tester, 100);
    expect(find.text('2 left'), findsOneWidget);
    await tester.tap(find.byTooltip('Restart level'));
    await step(tester, 100);
    expect(find.text('Moves 0'), findsOneWidget);
    expect(find.text('3 left'), findsOneWidget);
  });

  testWidgets('win card leads to levels, replay and back', (tester) async {
    await pumpApp(tester);
    final level = LevelGenerator.level(1);
    Future<void> win() async {
      await solve(tester, level);
      await step(tester, 1500);
    }

    await tester.tap(find.text('PLAY'));
    await step(tester);
    await win();
    await tester.tap(find.byTooltip('Play again'));
    await step(tester);
    expect(find.text('Moves 0'), findsOneWidget);
    await win();
    await tester.tap(find.text('LEVELS').last);
    await step(tester);
    expect(find.byType(LevelsScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await step(tester);
    expect(find.text('PLAY'), findsOneWidget);
  });

  testWidgets('levels page through and stay locked until reached',
      (tester) async {
    await pumpApp(tester, store: MemoryStore({'progress.stars': '323'}));
    await tester.tap(find.text('LEVELS'));
    await step(tester);
    expect(find.text('1 – 20'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(16));
    await tester.tap(find.byIcon(Icons.lock_rounded).first,
        warnIfMissed: false);
    await step(tester);
    expect(find.byType(GameScreen), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-320, 0));
    await step(tester);
    expect(find.text('21 – 40'), findsOneWidget);
    await tester.tap(find.text('Back to level 4'));
    await step(tester);
    await tester.tap(find.text('4'));
    await step(tester);
    expect(find.text('LEVEL 4'), findsOneWidget);
  });

  testWidgets('the wheel recolours every screen and is remembered',
      (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store: store);
    FluxTokens tokens(Finder at) => FluxTokens.of(tester.element(at));
    final before = tokens(find.text('PLAY')).water;

    await tester.tap(find.byTooltip('Palette'));
    await step(tester);
    await tester.ensureVisible(find.byType(ColorWheel));
    await step(tester, 100);
    final wheel = tester.getRect(find.byType(ColorWheel));
    await tester.dragFrom(
        wheel.center + Offset(0, wheel.height / 2 - 13), const Offset(-30, 0));
    await step(tester);
    final mixed = tokens(find.text('PALETTE')).water;
    expect(mixed, isNot(before));

    await tester.enterText(find.byType(TextField), 'AA3300');
    await step(tester);
    await tester.tap(find.byTooltip('Back'));
    await step(tester);
    expect(tokens(find.text('PLAY')).water, const Color(0xFFAA3300));

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);
    expect(tokens(find.text('PLAY')).water, const Color(0xFFAA3300));
    await tester.tap(find.text('PLAY'));
    await step(tester);
    expect(tokens(find.text('LEVEL 1')).water, const Color(0xFFAA3300));
  });

  testWidgets('sound and vibration choices are saved', (tester) async {
    final store = MemoryStore();
    await pumpApp(tester, store: store);
    await tester.tap(find.byTooltip('Sound'));
    await tester.tap(find.byTooltip('Vibration'));
    await step(tester, 100);
    expect(store.values['settings.sound'], 'off');
    expect(store.values['settings.haptics'], 'off');
  });

  testWidgets('tiles are described to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await tester.tap(find.text('PLAY'));
    await step(tester);
    expect(find.semantics.byLabel(RegExp('Row 1, column 1, .*(dry|watered)')),
        findsOne);
    handle.dispose();
  });
}
