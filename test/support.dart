import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/app/fluxbloom_app.dart';
import 'package:fluxbloom/core/services/feedback_service.dart';
import 'package:fluxbloom/core/services/key_value_store.dart';
import 'package:fluxbloom/features/game/domain/level.dart';

Future<void> loadFonts() async {
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  await (FontLoader('Fredoka')
        ..addFont(bytes('assets/fonts/Fredoka-Variable.ttf')))
      .load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? r'C:\flutter';
  await (FontLoader('MaterialIcons')
        ..addFont(bytes(
            '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')))
      .load();
}

class RecordingPlayer implements SoundPlayer {
  final List<Sfx> played = [];

  @override
  void play(Sfx sound) => played.add(sound);
}

Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  KeyValueStore? store,
  SoundPlayer sounds = const SilentPlayer(),
  bool still = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester
      .pumpWidget(FluxBloomApp(store: store ?? MemoryStore(), sounds: sounds));
  await step(tester);
}

/// Advances past any transition without waiting for endless idle motion.
Future<void> step(WidgetTester tester, [int ms = 700]) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapTile(WidgetTester tester, Level level, int i) async {
  final board = tester.getRect(find.byKey(const ValueKey('board')));
  final pitch = board.width / level.cols;
  await tester.tapAt(board.topLeft +
      Offset((i % level.cols + .5) * pitch, (i ~/ level.cols + .5) * pitch));
  await tester.pump(const Duration(milliseconds: 20));
}

/// Plays the designed solution, optionally leaving the last [leave] taps.
Future<void> solve(WidgetTester tester, Level level, {int leave = 0}) async {
  final taps = [
    for (var i = 0; i < level.size; i++)
      for (var n = 0; n < level.turnsToSolve(i, level.startTurns[i]); n++) i,
  ];
  for (final i in taps.take(taps.length - leave)) {
    await tapTile(tester, level, i);
  }
}
