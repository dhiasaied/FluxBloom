import 'package:flutter/material.dart';

import 'flux_palette.dart';
import 'flux_tokens.dart';

/// Text styles on the bundled variable Fredoka.
abstract final class FluxType {
  static TextStyle style(double size, Color color,
          {double weight = 600, double spacing = 0, double? height}) =>
      TextStyle(
        fontFamily: 'Fredoka',
        fontSize: size,
        color: color,
        height: height,
        letterSpacing: spacing,
        fontWeight: FontWeight.values[(weight / 100).round() - 1],
        fontVariations: [
          FontVariation('wght', weight),
          FontVariation('wdth', weight >= 700 ? 112 : 100),
        ],
      );

  static TextStyle title(Color color, [double size = 26]) =>
      style(size, color, weight: 700, spacing: 1);
}

ThemeData buildFluxTheme(FluxPalette palette) {
  final tokens = FluxTokens.from(palette);
  final brightness = palette.night ? Brightness.dark : Brightness.light;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Fredoka',
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.leaf,
      brightness: brightness,
      primary: tokens.leaf,
      onPrimary: FluxTokens.onColor(tokens.leaf),
      surface: tokens.panel,
      onSurface: tokens.ink,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tokens.ink,
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: FluxType.style(13, tokens.panel, weight: 500),
    ),
    extensions: [tokens],
  );
}
