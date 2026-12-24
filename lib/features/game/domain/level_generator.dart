import 'level.dart';
import 'pipes.dart';
import 'water_flow.dart';

/// Small deterministic generator (Park-Miller). Unlike `dart:math`'s Random it
/// is guaranteed to give the same garden on every platform and SDK version.
class SeededRandom {
  SeededRandom(int seed) : _state = seed % 2147483646 + 1 {
    for (var i = 0; i < 4; i++) {
      _next();
    }
  }

  int _state;

  int _next() => _state = _state * 48271 % 2147483647;

  int nextInt(int max) => _next() % max;

  bool chance(double p) => _next() / 2147483647 < p;
}

/// Builds each numbered level from its number alone, so nothing is downloaded
/// or stored and everyone plays the same thousand gardens.
abstract final class LevelGenerator {
  static const int levelCount = 1000;
  static const int _maxOpenings = 3;

  /// Weighted so most wrong tiles sit one tap from home (three turns past it),
  /// which keeps par close to one move per tile.
  static const List<int> _startTurns = [0, 0, 3, 3, 3, 3, 3, 2, 2, 1];

  static final Map<int, Level> _cache = {};

  static Level level(int number) {
    assert(number >= 1 && number <= levelCount);
    return _cache.putIfAbsent(number, () => _build(number));
  }

  /// Board dimensions grow with the level number.
  static (int cols, int rows) sizeFor(int number) => switch (number) {
        <= 3 => (3, 3),
        <= 8 => (3, 4),
        <= 30 => (4, 4),
        <= 80 => (4, 5),
        <= 180 => (5, 5),
        <= 350 => (5, 6),
        <= 600 => (6, 7),
        _ => (6, 8),
      };

  static Level _build(int number) {
    final (cols, rows) = sizeFor(number);
    for (var attempt = 0;; attempt++) {
      final random = SeededRandom(number * 7919 + attempt * 104729);
      final network = _growNetwork(cols, rows, random);
      if (network == null) continue;

      // The spring sits on the busiest central tile available.
      final source = _pickSource(network, cols, rows, random);
      final turns = [
        for (var i = 0; i < network.length; i++) _scramble(random)
      ];
      final level = Level(
        number: number,
        cols: cols,
        rows: rows,
        source: source,
        solution: List.unmodifiable(network),
        startTurns: List.unmodifiable(turns),
      );
      final flow = WaterFlow.trace(level, turns);
      final fed = level.flowers.where(flow.isWet).length;
      final wrong = [
        for (var i = 0; i < level.size; i++)
          if (level.turnsToSolve(i, turns[i]) > 0) i,
      ].length;
      if (fed * 3 <= level.flowers.length && wrong * 2 >= level.size) {
        return level;
      }
    }
  }

  /// Grows a spanning tree. Mixing "newest" and "random" picks gives gardens
  /// with both long runs and short side branches.
  static List<int>? _growNetwork(int cols, int rows, SeededRandom random) {
    final total = cols * rows;
    final masks = List.filled(total, 0);
    final first = random.nextInt(total);
    final seen = {first};
    final active = [first];
    while (active.isNotEmpty) {
      final at =
          random.chance(.3) ? active.length - 1 : random.nextInt(active.length);
      final i = active[at];
      final options = <int>[
        if (Pipes.openings(masks[i]) < _maxOpenings)
          for (var side = 0; side < Pipes.sides; side++)
            if (Level.neighbourOf(i, side, cols, rows) case final n?
                when !seen.contains(n))
              side,
      ];
      if (options.isEmpty) {
        active.removeAt(at);
        continue;
      }
      final side = options[random.nextInt(options.length)];
      final next = Level.neighbourOf(i, side, cols, rows)!;
      masks[i] |= Pipes.bit(side);
      masks[next] |= Pipes.bit(Pipes.opposite(side));
      seen.add(next);
      active.add(next);
    }
    return seen.length == total ? masks : null;
  }

  static int _pickSource(
      List<int> masks, int cols, int rows, SeededRandom random) {
    double score(int i) {
      final dx = (i % cols - (cols - 1) / 2).abs();
      final dy = (i ~/ cols - (rows - 1) / 2).abs();
      return Pipes.openings(masks[i]) * 2 - dx - dy;
    }

    final candidates = [
      for (var i = 0; i < masks.length; i++)
        if (Pipes.openings(masks[i]) > 1) i,
    ]..sort((a, b) {
        final byScore = score(b).compareTo(score(a));
        return byScore != 0 ? byScore : a.compareTo(b);
      });
    final pool = candidates.length < 3 ? candidates.length : 3;
    return candidates[random.nextInt(pool)];
  }

  static int _scramble(SeededRandom random) =>
      _startTurns[random.nextInt(_startTurns.length)];
}
