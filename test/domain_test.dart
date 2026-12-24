import 'package:flutter_test/flutter_test.dart';
import 'package:fluxbloom/features/game/domain/level_generator.dart';
import 'package:fluxbloom/features/game/domain/pipes.dart';
import 'package:fluxbloom/features/game/domain/water_flow.dart';
import 'package:fluxbloom/features/game/state/game_controller.dart';

void main() {
  test('rotation moves openings clockwise and wraps both ways', () {
    expect(Pipes.rotate(1, 1), 2);
    expect(Pipes.rotate(8, 1), 1);
    expect(Pipes.rotate(3, 4), 3);
    expect(Pipes.rotate(3, -1), 9);
    expect(Pipes.rotate(15, 3), 15);
  });

  test('all 1000 levels are solvable, scrambled and fully connected', () {
    for (var n = 1; n <= LevelGenerator.levelCount; n++) {
      final level = LevelGenerator.level(n);
      final solved = WaterFlow.trace(level, List.filled(level.size, 0));
      expect(List.generate(level.size, solved.isWet), everyElement(isTrue),
          reason: 'level $n leaves tiles dry');
      final start = WaterFlow.trace(level, level.startTurns);
      expect(level.flowers.every(start.isWet), isFalse,
          reason: 'level $n starts solved');
      expect(level.par, greaterThanOrEqualTo(3), reason: 'level $n');
      expect(level.flowers.length, greaterThanOrEqualTo(2), reason: 'level $n');
      expect(level.isFlower(level.source), isFalse);
    }
  });

  test('levels never change between releases', () {
    // Saved stars refer to these boards. Changing the generator breaks them.
    var hash = 7;
    for (var n = 1; n <= LevelGenerator.levelCount; n += 37) {
      final l = LevelGenerator.level(n);
      for (final v in [l.source, ...l.solution, ...l.startTurns]) {
        hash = (hash * 31 + v) % 1000000007;
      }
    }
    expect(hash, goldenHash);
  });

  group('game', () {
    final level = LevelGenerator.level(12);

    test('playing to par earns three stars', () {
      final game = GameController(level);
      for (var i = 0; i < level.size; i++) {
        for (var n = level.turnsToSolve(i, level.startTurns[i]); n > 0; n--) {
          game.turn(i);
        }
      }
      expect(game.isWon, isTrue);
      expect(game.moves, lessThanOrEqualTo(level.par));
      expect(game.stars, 3);
      expect(game.turn(0), isFalse, reason: 'a won board is frozen');
      expect(game.canUndo || game.canHint, isFalse);
    });

    test('undo restores the board and the count', () {
      final game = GameController(level);
      final before = [for (var i = 0; i < level.size; i++) game.maskOf(i)];
      game
        ..turn(0)
        ..turn(5)
        ..undo()
        ..undo();
      expect([for (var i = 0; i < level.size; i++) game.maskOf(i)], before);
      expect(game.moves, 0);
      expect(game.undo(), isFalse);
    });

    test('a hint fixes one tile for free, three times', () {
      final game = GameController(level)..turn(0);
      for (var left = 2; left >= 0; left--) {
        expect(game.hint(), isTrue);
        expect(game.hintsLeft, left);
        final fixed = game.hinted!;
        expect(game.maskOf(fixed), level.solution[fixed]);
      }
      expect(game.hint(), isFalse);
      expect(game.moves, 1);
      expect(game.canUndo, isFalse);
      game.restart();
      expect((game.hintsLeft, game.moves), (3, 0));
    });

    test('stars fall as moves pass par', () {
      expect(level.starsFor(level.par), 3);
      expect(level.starsFor(level.par + 1), 2);
      expect(level.starsFor(level.par * 2), 1);
    });
  });
}

const goldenHash = 903536152;
