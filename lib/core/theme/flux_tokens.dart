import 'package:flutter/material.dart';

import 'flux_palette.dart';

/// WCAG contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + .05) / (lo + .05);
}

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

Color darken(Color c, double t) => mix(c, const Color(0xFF0B1413), t);

Color lighten(Color c, double t) => mix(c, Colors.white, t);

/// Every colour the interface paints with, derived from a [FluxPalette] so no
/// player choice can produce unreadable text.
@immutable
class FluxTokens extends ThemeExtension<FluxTokens> {
  const FluxTokens({
    required this.water,
    required this.bloom,
    required this.leaf,
    required this.sun,
    required this.gold,
    required this.pipe,
    required this.pipeEdge,
    required this.pipeHollow,
    required this.backdrop,
    required this.glowWater,
    required this.glowSun,
    required this.glowBloom,
    required this.panel,
    required this.panelEdge,
    required this.inset,
    required this.tileDry,
    required this.tileWet,
    required this.ink,
    required this.inkSoft,
    required this.waterText,
    required this.bloomText,
    required this.sunText,
    required this.night,
  });

  factory FluxTokens.from(FluxPalette p) {
    final n = p.night;
    const ivory = Color(0xFFFFFDF7);
    final backdrop = n
        ? mix(const Color(0xFF0D1B1E), p.leaf, .12)
        : mix(Colors.white, p.leaf, .24);
    final panel = n ? mix(const Color(0xFF17282C), p.leaf, .06) : ivory;
    final inset = n ? lighten(panel, .07) : mix(ivory, p.pipe, .15);
    final ink =
        n ? const Color(0xFFF3F7F2) : mix(const Color(0xFF12332F), p.leaf, .1);
    final gold = _gild(p.sun);
    Color glow(Color color, double day, double dark) =>
        n ? mix(backdrop, color, dark) : mix(Colors.white, color, day);
    var inkSoft = mix(ink, backdrop, .28);
    while (contrastRatio(inkSoft, backdrop) < 4.6 ||
        contrastRatio(inkSoft, panel) < 4.6) {
      inkSoft = mix(inkSoft, ink, .2);
    }
    return FluxTokens(
      water: p.water,
      bloom: p.bloom,
      leaf: p.leaf,
      sun: p.sun,
      gold: gold,
      pipe: p.pipe,
      pipeEdge: darken(p.pipe, n ? .42 : .32),
      pipeHollow: darken(p.pipe, n ? .62 : .5),
      backdrop: backdrop,
      glowWater: glow(p.water, .3, .28),
      glowSun: glow(gold, .32, .18),
      glowBloom: glow(p.bloom, .24, .24),
      panel: panel,
      panelEdge: n ? darken(panel, .45) : mix(inset, p.pipe, .16),
      inset: inset,
      tileDry: inset,
      tileWet: mix(panel, p.water, n ? .28 : .15),
      ink: ink,
      inkSoft: inkSoft,
      waterText: readable(p.water, panel),
      bloomText: readable(p.bloom, panel),
      sunText: readable(p.sun, panel),
      night: n,
    );
  }

  final Color water, bloom, leaf, sun, gold, pipe, pipeEdge, pipeHollow;
  final Color backdrop, glowWater, glowSun, glowBloom;
  final Color panel, panelEdge, inset, tileDry, tileWet;
  final Color ink, inkSoft, waterText, bloomText, sunText;
  final bool night;

  static const Color _darkInk = Color(0xFF12221F);

  /// Label colour for a filled control: white whenever it stays legible.
  static Color onColor(Color fill) =>
      contrastRatio(fill, Colors.white) >= 3 ? Colors.white : _darkInk;

  /// Moves [color] away from [surface] until icons in it reach 3:1.
  static Color readable(Color color, Color surface) {
    final target = surface.computeLuminance() > .4 ? _darkInk : Colors.white;
    var result = color;
    for (var t = 0.0; t < 1 && contrastRatio(result, surface) < 3; t += .05) {
      result = mix(color, target, t);
    }
    return result;
  }

  /// The bright sibling of the sunlight colour, used for stars and glow.
  static Color _gild(Color sun) {
    final hsv = HSVColor.fromColor(sun);
    return hsv
        .withHue((hsv.hue + 13) % 360)
        .withSaturation(hsv.saturation * .82)
        .withValue(1)
        .toColor();
  }

  static FluxTokens of(BuildContext context) =>
      Theme.of(context).extension<FluxTokens>()!;

  List<Color> get _colors => [
        water, bloom, leaf, sun, pipe, pipeEdge, pipeHollow, //
        backdrop, glowWater, glowSun, glowBloom, //
        panel, panelEdge, inset, tileDry, tileWet, //
        ink, inkSoft, waterText, bloomText, sunText, gold,
      ];

  @override
  FluxTokens copyWith() => this;

  @override
  FluxTokens lerp(FluxTokens? other, double t) {
    if (other == null) return this;
    final a = _colors, b = other._colors;
    Color c(int i) => Color.lerp(a[i], b[i], t)!;
    return FluxTokens(
      water: c(0), bloom: c(1), leaf: c(2), sun: c(3), pipe: c(4), //
      pipeEdge: c(5), pipeHollow: c(6), backdrop: c(7), glowWater: c(8), //
      glowSun: c(9), glowBloom: c(10), panel: c(11), panelEdge: c(12), //
      inset: c(13), tileDry: c(14), tileWet: c(15), ink: c(16), //
      inkSoft: c(17), waterText: c(18), bloomText: c(19), sunText: c(20),
      gold: c(21), //
      night: t < .5 ? night : other.night,
    );
  }
}
