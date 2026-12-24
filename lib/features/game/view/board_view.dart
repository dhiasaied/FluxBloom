import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/flux_tokens.dart';
import '../domain/pipes.dart';
import '../state/game_controller.dart';
import 'pipe_painter.dart';

/// The playable board: turns taps into moves and animates the water.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.game,
    required this.onTapTile,
    required this.onBloom,
    required this.onSolved,
  });

  final GameController game;
  final ValueChanged<int> onTapTile;

  /// A flower just opened.
  final VoidCallback onBloom;

  /// The board is won and every flower has finished opening.
  final VoidCallback onSolved;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _TileMotion {
  double angle = 0;
  double from = 0;
  int to = 0;
  double turnStart = -10;

  bool wetTarget = false;
  double wetStart = 0;
  double wet = 0;
  int inflow = -1;
  double bloom = 0;
  double hint = 0;
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  static const _turnTime = .26;
  static const _fillTime = .15;
  static const _bloomTime = .7;
  static const _padding = 14.0;

  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<int> _frame = ValueNotifier(0);
  late List<_TileMotion> _tiles;
  Duration _last = Duration.zero;
  double _now = 0;
  double _enterStart = 0;
  int _round = 0;
  bool _solvedSent = false;
  bool _still = false;

  GameController get _game => widget.game;

  @override
  void initState() {
    super.initState();
    _deal();
    _game.addListener(_onGame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _wake();
  }

  @override
  void dispose() {
    _game.removeListener(_onGame);
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  /// Lays out a fresh board; water then runs from the spring.
  void _deal() {
    _round = _game.round;
    _solvedSent = false;
    _enterStart = _now;
    _tiles = [
      for (var i = 0; i < _game.level.size; i++)
        _TileMotion()
          ..to = _game.turnsOf(i)
          ..angle = _game.turnsOf(i).toDouble()
          ..from = _game.turnsOf(i).toDouble(),
    ];
    _pour(.75);
  }

  void _onGame() {
    if (_round != _game.round) {
      _deal();
    } else {
      for (var i = 0; i < _tiles.length; i++) {
        final tile = _tiles[i];
        if (tile.to == _game.turnsOf(i)) continue;
        tile
          ..from = tile.angle
          ..to = _game.turnsOf(i)
          ..turnStart = _now;
      }
      _pour(_turnTime * .7);
    }
    _wake();
  }

  /// Schedules newly reached tiles to fill one after another downstream.
  void _pour(double delay) {
    final flow = _game.flow;
    int? nearest;
    for (var i = 0; i < _tiles.length; i++) {
      if (flow.isWet(i) && !_tiles[i].wetTarget) {
        nearest = math.min(nearest ?? flow.depth[i], flow.depth[i]);
      }
    }
    for (var i = 0; i < _tiles.length; i++) {
      final tile = _tiles[i];
      final wet = flow.isWet(i);
      if (wet) {
        tile.inflow = flow.inflow[i] < 0
            ? -1
            : (flow.inflow[i] - _game.turnsOf(i)) % Pipes.sides;
        if (!tile.wetTarget) {
          tile.wetStart =
              _now + delay + (flow.depth[i] - nearest!) * _fillTime * .8;
        }
      }
      tile.wetTarget = wet;
    }
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // With reduced motion everything lands on its final state at once.
    dt = _still ? 10 : dt.clamp(0, .05);
    _now += dt;

    var bloomed = false;
    var settled = true;
    double step(double value, bool up, double upTime, double downTime) =>
        (value + (up ? dt / upTime : -dt / downTime)).clamp(0.0, 1.0);

    for (var i = 0; i < _tiles.length; i++) {
      final tile = _tiles[i];
      final t = ((_now - tile.turnStart) / _turnTime).clamp(0.0, 1.0);
      tile.angle =
          tile.from + (tile.to - tile.from) * Curves.easeOutBack.transform(t);
      if (t >= 1) tile.angle = tile.to.toDouble();

      if (!tile.wetTarget || _now >= tile.wetStart) {
        tile.wet = step(tile.wet, tile.wetTarget, _fillTime, .12);
      }
      if (_game.level.isFlower(i)) {
        final open = tile.wetTarget && tile.wet >= 1;
        if (open && tile.bloom == 0) bloomed = true;
        tile.bloom = step(tile.bloom, open, _bloomTime, .18);
        if (tile.bloom < 1) settled = false;
      }
      tile.hint = step(tile.hint, _game.hinted == i, .2, .4);
    }
    _frame.value++;
    if (bloomed) widget.onBloom();
    if (settled && _game.isWon && !_solvedSent) {
      _solvedSent = true;
      widget.onSolved();
    }
    if (_still) _ticker.stop();
  }

  double _enterScale(int i) {
    if (_still) return 1;
    final order = i % _game.level.cols + i ~/ _game.level.cols;
    final t = ((_now - _enterStart - .12 - order * .045) / .32).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(t);
  }

  TileVisual _visual(int i) {
    final tile = _tiles[i];
    return TileVisual(
      mask: _game.level.solution[i],
      isSource: i == _game.level.source,
      isFlower: _game.level.isFlower(i),
      angle: tile.angle,
      wet: tile.wet,
      inflow: tile.inflow,
      bloom: tile.bloom,
      scale: _enterScale(i),
      hint: tile.hint,
    );
  }

  String _describe(int i) {
    final level = _game.level;
    const sides = ['up', 'right', 'down', 'left'];
    final open = [
      for (var s = 0; s < Pipes.sides; s++)
        if (Pipes.opens(_game.maskOf(i), s)) sides[s],
    ].join(', ');
    final kind = i == level.source
        ? 'spring'
        : level.isFlower(i)
            ? 'flower'
            : Pipes.describe(level.solution[i]);
    return 'Row ${i ~/ level.cols + 1}, column ${i % level.cols + 1}, $kind, '
        'opens $open, ${_game.flow.isWet(i) ? 'watered' : 'dry'}';
  }

  List<CustomPainterSemantics> _semantics(Size size) {
    final pitch = size.width / _game.level.cols;
    return [
      for (var i = 0; i < _game.level.size; i++)
        CustomPainterSemantics(
          key: ValueKey(i),
          rect: Rect.fromLTWH(i % _game.level.cols * pitch,
              i ~/ _game.level.cols * pitch, pitch, pitch),
          properties: SemanticsProperties(
            label: _describe(i),
            button: true,
            enabled: _game.canTurn(i),
            textDirection: TextDirection.ltr,
            onTap: () => widget.onTapTile(i),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = FluxTokens.of(context);
    final level = _game.level;
    return LayoutBuilder(builder: (context, box) {
      final pitch = math.max(
          1.0,
          math.min(
            math.min((box.maxWidth - _padding * 2) / level.cols,
                (box.maxHeight - _padding * 2 - 6) / level.rows),
            120.0,
          ));
      return Center(
        child: Container(
          padding: const EdgeInsets.all(_padding),
          decoration: BoxDecoration(
            color: tokens.panel,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(color: tokens.panelEdge, offset: const Offset(0, 5)),
              BoxShadow(
                color: darken(tokens.leaf, .5)
                    .withValues(alpha: tokens.night ? .5 : .2),
                blurRadius: 28,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: ListenableBuilder(
            listenable: _game,
            builder: (context, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                final x = details.localPosition.dx ~/ pitch;
                final y = details.localPosition.dy ~/ pitch;
                if (x < 0 || y < 0 || x >= level.cols || y >= level.rows) {
                  return;
                }
                widget.onTapTile(y * level.cols + x);
              },
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: const ValueKey('board'),
                    size: Size(pitch * level.cols, pitch * level.rows),
                    painter: BoardPainter(
                      cols: level.cols,
                      rows: level.rows,
                      tokens: tokens,
                      tiles: _visual,
                      time: () => _now,
                      semantics: _semantics,
                      repaint: _frame,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
