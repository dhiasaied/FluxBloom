import 'pipes.dart';

/// An immutable puzzle: a solved network plus the turns that scramble it.
class Level {
  Level({
    required this.number,
    required this.cols,
    required this.rows,
    required this.source,
    required this.solution,
    required this.startTurns,
  })  : assert(solution.length == cols * rows),
        assert(startTurns.length == cols * rows);

  final int number;
  final int cols;
  final int rows;

  /// Index of the tile holding the spring.
  final int source;

  /// Openings of every tile once the garden is solved.
  final List<int> solution;

  /// Clockwise turns applied to [solution] to get the opening position.
  final List<int> startTurns;

  int get size => cols * rows;

  bool isFlower(int i) => i != source && Pipes.openings(solution[i]) == 1;

  late final List<int> flowers = [
    for (var i = 0; i < size; i++)
      if (isFlower(i)) i,
  ];

  /// Fewest turns that restore the designed network.
  late final int par = [
    for (var i = 0; i < size; i++) turnsToSolve(i, startTurns[i]),
  ].fold(0, (a, b) => a + b);

  /// Clockwise turns tile [i] still needs when it has been turned [turns] times.
  int turnsToSolve(int i, int turns) {
    var needed = 0;
    while (Pipes.rotate(solution[i], turns + needed) != solution[i]) {
      needed++;
    }
    return needed;
  }

  /// Neighbour of [i] across [side], or null at the edge of the board.
  int? neighbour(int i, int side) => neighbourOf(i, side, cols, rows);

  static int? neighbourOf(int i, int side, int cols, int rows) {
    final x = i % cols, y = i ~/ cols;
    return switch (side) {
      0 => y > 0 ? i - cols : null,
      1 => x < cols - 1 ? i + 1 : null,
      2 => y < rows - 1 ? i + cols : null,
      _ => x > 0 ? i - 1 : null,
    };
  }

  /// Three stars at par or better, two within half as many again, else one.
  int starsFor(int moves) {
    if (moves <= par) return 3;
    if (moves <= (par * 1.5).ceil()) return 2;
    return 1;
  }
}
