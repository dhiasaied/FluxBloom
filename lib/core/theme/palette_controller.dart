import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/key_value_store.dart';
import 'flux_palette.dart';

/// Holds the active palette and saves it shortly after the last change.
class PaletteController extends ChangeNotifier {
  PaletteController(this._store)
      : _palette =
            FluxPalette.decode(_store.read(_key)) ?? FluxPalette.standard;

  static const _key = 'settings.palette';

  final KeyValueStore _store;
  FluxPalette _palette;
  Timer? _saveTimer;

  FluxPalette get palette => _palette;

  void apply(FluxPalette palette) {
    _palette = palette;
    notifyListeners();
    // Dragging the wheel changes colour every frame; write only when it rests.
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), _save);
  }

  void setRole(PaletteRole role, Color color) =>
      apply(_palette.withRole(role, color));

  void setNight(bool night) => apply(_palette.withNight(night));

  void reset() => apply(FluxPalette.standard);

  /// A fresh palette with evenly spread hues, so it always looks deliberate.
  void shuffle([math.Random? source]) {
    final random = source ?? math.Random();
    final base = random.nextDouble() * 360;
    Color at(double offset, double saturation, double value) =>
        HSVColor.fromAHSV(1, (base + offset) % 360, saturation, value)
            .toColor();
    apply(FluxPalette(
      name: FluxPalette.customName,
      water: at(0, .78, .84),
      bloom: at(140 + random.nextDouble() * 30, .66, .92),
      leaf: at(285 + random.nextDouble() * 25, .6, .62),
      sun: at(200 + random.nextDouble() * 20, .8, .88),
      pipe: at(175 + random.nextDouble() * 30, .5, .68),
      night: _palette.night,
    ));
  }

  void _save() {
    _saveTimer = null;
    unawaited(_store.write(_key, _palette.encode()));
  }

  @override
  void dispose() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _save();
    }
    super.dispose();
  }
}
