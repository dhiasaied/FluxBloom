import 'package:flutter/foundation.dart';

import '../domain/level.dart';
import '../domain/pipes.dart';
import '../domain/water_flow.dart';

/// Rules and state for one play-through of a [Level].
class GameController extends ChangeNotifier {
  GameController(this.level) {
    _reset();
  }

  static const int hintsPerGame = 3;

  final Level level;

  late List<int> _turns;
  late WaterFlow _flow;
  final List<int> _history = [];
  int _moves = 0;
  int _hintsLeft = hintsPerGame;
  int? _hinted;
  int _round = 0;

  int get moves => _moves;
  int get hintsLeft => _hintsLeft;
  WaterFlow get flow => _flow;

  /// Tile most recently fixed by a hint, until the next move.
  int? get hinted => _hinted;

  /// Increases on every restart so views can replay their entrance.
  int get round => _round;

  int turnsOf(int i) => _turns[i];
  int maskOf(int i) => Pipes.rotate(level.solution[i], _turns[i]);

  int get bloomed => level.flowers.where(_flow.isWet).length;
  bool get isWon => bloomed == level.flowers.length;
  bool get canUndo => _history.isNotEmpty && !isWon;
  bool get canHint => _hintsLeft > 0 && !isWon;
  int get stars => level.starsFor(_moves);

  bool canTurn(int i) => !isWon && level.solution[i] != Pipes.cross;

  /// Turns tile [i] a quarter clockwise. Returns whether anything moved.
  bool turn(int i) {
    if (!canTurn(i)) return false;
    _turns[i]++;
    _moves++;
    _history.add(i);
    _hinted = null;
    _changed();
    return true;
  }

  bool undo() {
    if (!canUndo) return false;
    _turns[_history.removeLast()]--;
    _moves--;
    _hinted = null;
    _changed();
    return true;
  }

  /// Fixes the wrong tile closest to the spring. It costs a hint rather than
  /// moves, and earlier moves can no longer be undone.
  bool hint() {
    if (!canHint) return false;
    final distance = WaterFlow.trace(level, List.filled(level.size, 0)).depth;
    int? best;
    for (var i = 0; i < level.size; i++) {
      if (level.turnsToSolve(i, _turns[i]) == 0) continue;
      if (best == null || distance[i] < distance[best]) best = i;
    }
    if (best == null) return false;
    _turns[best] += level.turnsToSolve(best, _turns[best]);
    _hintsLeft--;
    _hinted = best;
    _history.clear();
    _changed();
    return true;
  }

  void restart() {
    _reset();
    _round++;
    notifyListeners();
  }

  void _reset() {
    _turns = [...level.startTurns];
    _flow = WaterFlow.trace(level, _turns);
    _history.clear();
    _moves = 0;
    _hintsLeft = hintsPerGame;
    _hinted = null;
  }

  void _changed() {
    _flow = WaterFlow.trace(level, _turns);
    notifyListeners();
  }
}
