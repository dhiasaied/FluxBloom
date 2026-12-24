import 'package:flutter/material.dart';

extension ColorBits on Color {
  /// The 24-bit RGB value, as written in a hex code.
  int get rgb {
    int byte(double channel) => (channel * 255).round();
    return byte(r) << 16 | byte(g) << 8 | byte(b);
  }
}

/// The five colours a player can choose.
enum PaletteRole {
  water('Water', 'Springs, streams and side buttons'),
  bloom('Blooms', 'Flowers and petals'),
  leaf('Leaves', 'Play button and backdrop'),
  sun('Sunlight', 'Stars, hints and glow'),
  pipe('Pipes', 'Metal and dry tiles');

  const PaletteRole(this.label, this.description);

  final String label;
  final String description;
}

/// A complete player-chosen palette. Every other colour is derived from it.
@immutable
class FluxPalette {
  const FluxPalette({
    required this.name,
    required this.water,
    required this.bloom,
    required this.leaf,
    required this.sun,
    required this.pipe,
    this.night = false,
  });

  static const String customName = 'Custom';

  final String name;
  final Color water;
  final Color bloom;
  final Color leaf;
  final Color sun;
  final Color pipe;
  final bool night;

  static const List<FluxPalette> presets = [
    FluxPalette(
      name: 'Meadow',
      water: Color(0xFF1C8AE0),
      bloom: Color(0xFFF0568D),
      leaf: Color(0xFF2C9C61),
      sun: Color(0xFFDD7414),
      pipe: Color(0xFFC46A3C),
    ),
    FluxPalette(
      name: 'Lagoon',
      water: Color(0xFF0C93A3),
      bloom: Color(0xFFEE6352),
      leaf: Color(0xFF3B8C7A),
      sun: Color(0xFFC98A12),
      pipe: Color(0xFFB08A4A),
    ),
    FluxPalette(
      name: 'Iris',
      water: Color(0xFF4B6BE8),
      bloom: Color(0xFF9B59D0),
      leaf: Color(0xFF5B8F5A),
      sun: Color(0xFFD9793D),
      pipe: Color(0xFF7C7F9C),
    ),
    FluxPalette(
      name: 'Orchard',
      water: Color(0xFF2E86AB),
      bloom: Color(0xFFD7263D),
      leaf: Color(0xFF6C8E23),
      sun: Color(0xFFD98200),
      pipe: Color(0xFF8C5E3C),
    ),
    FluxPalette(
      name: 'Dusk',
      water: Color(0xFF3FA7F0),
      bloom: Color(0xFFFF7BA9),
      leaf: Color(0xFF3FA579),
      sun: Color(0xFFF0A03C),
      pipe: Color(0xFFC9774A),
      night: true,
    ),
    FluxPalette(
      name: 'Firefly',
      water: Color(0xFF22B8B0),
      bloom: Color(0xFFFFC145),
      leaf: Color(0xFF5E9E3E),
      sun: Color(0xFFF2B632),
      pipe: Color(0xFF9A7B5B),
      night: true,
    ),
  ];

  static FluxPalette get standard => presets.first;

  Color of(PaletteRole role) => switch (role) {
        PaletteRole.water => water,
        PaletteRole.bloom => bloom,
        PaletteRole.leaf => leaf,
        PaletteRole.sun => sun,
        PaletteRole.pipe => pipe,
      };

  FluxPalette withRole(PaletteRole role, Color color) => FluxPalette(
        name: customName,
        water: role == PaletteRole.water ? color : water,
        bloom: role == PaletteRole.bloom ? color : bloom,
        leaf: role == PaletteRole.leaf ? color : leaf,
        sun: role == PaletteRole.sun ? color : sun,
        pipe: role == PaletteRole.pipe ? color : pipe,
        night: night,
      );

  FluxPalette withNight(bool value) => FluxPalette(
        name: name,
        water: water,
        bloom: bloom,
        leaf: leaf,
        sun: sun,
        pipe: pipe,
        night: value,
      );

  String encode() => [
        name,
        for (final role in PaletteRole.values) hexOf(of(role)),
        night ? 'night' : 'day',
      ].join('|');

  static FluxPalette? decode(String? text) {
    final parts = text?.split('|') ?? const [];
    if (parts.length != PaletteRole.values.length + 2) return null;
    final colors = [for (final p in parts.sublist(1, 6)) parseHex(p)];
    if (colors.contains(null)) return null;
    return FluxPalette(
      name: parts.first,
      water: colors[0]!,
      bloom: colors[1]!,
      leaf: colors[2]!,
      sun: colors[3]!,
      pipe: colors[4]!,
      night: parts.last == 'night',
    );
  }

  static String hexOf(Color color) =>
      color.rgb.toRadixString(16).padLeft(6, '0').toUpperCase();

  static Color? parseHex(String text) {
    final digits = text.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(digits)) return null;
    return Color(0xFF000000 | int.parse(digits, radix: 16));
  }
}
