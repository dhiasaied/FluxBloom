/// Pipe openings are stored as a 4-bit mask, one bit per side.
///
/// Sides are numbered clockwise from the top: 0 up, 1 right, 2 down, 3 left.
abstract final class Pipes {
  static const int sides = 4;
  static const int cross = 0xF;

  static int bit(int side) => 1 << (side % sides);

  static int opposite(int side) => (side + 2) % sides;

  static bool opens(int mask, int side) => mask & bit(side) != 0;

  /// [mask] after [turns] clockwise quarter turns. Negative turns are allowed.
  static int rotate(int mask, int turns) {
    final t = turns % sides;
    return ((mask << t) | (mask >> (sides - t))) & cross;
  }

  static int openings(int mask) {
    var count = 0;
    for (var side = 0; side < sides; side++) {
      if (opens(mask, side)) count++;
    }
    return count;
  }

  static String describe(int mask) => switch (openings(mask)) {
        1 => 'end pipe',
        2 => mask == 5 || mask == 10 ? 'straight pipe' : 'elbow pipe',
        3 => 'three-way pipe',
        _ => 'four-way pipe',
      };
}
