import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/core/services/key_value_store.dart';
import 'package:fluxbloom/core/theme/flux_palette.dart';
import 'package:fluxbloom/core/theme/flux_tokens.dart';
import 'package:fluxbloom/core/theme/palette_controller.dart';

void main() {
  test('text stays readable for any palette', () {
    final random = Random(3);
    Color any() => Color(0xFF000000 | random.nextInt(0x1000000));
    final palettes = [
      ...FluxPalette.presets,
      for (final c in const [Colors.white, Colors.black, Color(0xFFFFFF00)])
        for (final night in [false, true])
          FluxPalette(
              name: 'x',
              water: c,
              bloom: c,
              leaf: c,
              sun: c,
              pipe: c,
              night: night),
      for (var i = 0; i < 400; i++)
        FluxPalette(
            name: 'x',
            water: any(),
            bloom: any(),
            leaf: any(),
            sun: any(),
            pipe: any(),
            night: i.isEven),
    ];
    for (final p in palettes) {
      final t = FluxTokens.from(p);
      final why = p.encode();
      for (final surface in [
        t.panel,
        t.inset,
        t.backdrop,
        t.glowWater,
        t.glowSun,
        t.glowBloom
      ]) {
        expect(contrastRatio(t.ink, surface), greaterThan(4.5), reason: why);
      }
      expect(contrastRatio(t.inkSoft, t.backdrop), greaterThan(4.5),
          reason: why);
      expect(contrastRatio(t.inkSoft, t.panel), greaterThan(4.5), reason: why);
      for (final icon in [t.waterText, t.bloomText, t.sunText]) {
        expect(contrastRatio(icon, t.panel), greaterThanOrEqualTo(3),
            reason: why);
      }
      for (final fill in [t.leaf, t.water, t.sun]) {
        expect(contrastRatio(FluxTokens.onColor(fill), fill),
            greaterThanOrEqualTo(3),
            reason: why);
      }
    }
  });

  test('palettes survive saving, and damaged data falls back', () {
    for (final p in FluxPalette.presets) {
      expect(FluxPalette.decode(p.encode())!.encode(), p.encode());
    }
    expect(FluxPalette.decode('nonsense'), isNull);
    expect(
        FluxPalette.decode('A|zz0000|000000|000000|000000|000000|day'), isNull);
    final c = PaletteController(MemoryStore({'settings.palette': 'broken'}));
    expect(c.palette.name, 'Meadow');
  });

  testWidgets('dragging saves once it rests', (tester) async {
    final store = MemoryStore();
    final c = PaletteController(store)
      ..setRole(PaletteRole.water, const Color(0xFF112233));
    expect(store.values, isEmpty);
    await tester.pump(const Duration(milliseconds: 300));
    expect(PaletteController(store).palette.water, const Color(0xFF112233));
    expect(c.palette.name, FluxPalette.customName);
  });
}
