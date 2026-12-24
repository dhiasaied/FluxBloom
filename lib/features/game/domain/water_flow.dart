import 'level.dart';
import 'pipes.dart';

/// Where the water reaches for one arrangement of the board.
class WaterFlow {
  WaterFlow._(this.depth, this.inflow);

  /// Steps from the spring for each tile, or -1 when dry.
  final List<int> depth;

  /// Side the water enters each tile from, or -1 for dry tiles and the spring.
  final List<int> inflow;

  bool isWet(int i) => depth[i] >= 0;

  static WaterFlow trace(Level level, List<int> turns) {
    final masks = [
      for (var i = 0; i < level.size; i++)
        Pipes.rotate(level.solution[i], turns[i]),
    ];
    final depth = List.filled(level.size, -1);
    final inflow = List.filled(level.size, -1);
    final queue = <int>[level.source];
    depth[level.source] = 0;
    for (var head = 0; head < queue.length; head++) {
      final i = queue[head];
      for (var side = 0; side < Pipes.sides; side++) {
        if (!Pipes.opens(masks[i], side)) continue;
        final next = level.neighbour(i, side);
        if (next == null || depth[next] >= 0) continue;
        if (!Pipes.opens(masks[next], Pipes.opposite(side))) continue;
        depth[next] = depth[i] + 1;
        inflow[next] = Pipes.opposite(side);
        queue.add(next);
      }
    }
    return WaterFlow._(depth, inflow);
  }
}
