import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/services/key_value_store.dart';
import '../game/domain/level_generator.dart';

/// Best star count per finished level. Levels unlock one after another.
class ProgressController extends ChangeNotifier {
  ProgressController(this._store) {
    final saved = _store.read(_key) ?? '';
    for (var i = 0; i < saved.length && i < LevelGenerator.levelCount; i++) {
      final stars = int.tryParse(saved[i]);
      if (stars == null || stars < 1 || stars > 3) break;
      _stars.add(stars);
    }
  }

  static const _key = 'progress.stars';

  final KeyValueStore _store;

  /// One entry per finished level, in order.
  final List<int> _stars = [];

  /// Next level to play; stays on the last level once all are finished.
  int get current => math.min(_stars.length + 1, LevelGenerator.levelCount);

  int get totalStars => _stars.fold(0, (a, b) => a + b);

  int starsOf(int level) => level <= _stars.length ? _stars[level - 1] : 0;

  bool isUnlocked(int level) => level <= current;

  void complete(int level, int stars) {
    assert(isUnlocked(level) && stars >= 1 && stars <= 3);
    if (level == _stars.length + 1) {
      _stars.add(stars);
    } else if (stars > _stars[level - 1]) {
      _stars[level - 1] = stars;
    } else {
      return;
    }
    unawaited(_store.write(_key, _stars.join()));
    notifyListeners();
  }
}
