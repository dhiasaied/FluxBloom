import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/flux_tokens.dart';
import '../domain/pipes.dart';

/// Everything needed to draw one tile at one instant.
class TileVisual {
  const TileVisual({
    required this.mask,
    this.isSource = false,
    this.isFlower = false,
    this.angle = 0,
    this.wet = 0,
    this.inflow = -1,
    this.bloom = 0,
    this.scale = 1,
    this.hint = 0,
  });

  /// Openings before rotation.
  final int mask;
  final bool isSource;
  final bool isFlower;

  /// Rotation in clockwise quarter turns; fractional while turning.
  final double angle;

  /// How far water has travelled through the tile, 0 to 1.
  final double wet;

  /// Opening the water enters by, before rotation; -1 fills from the centre.
  final int inflow;
  final double bloom;
  final double scale;
  final double hint;
}

/// Draws pipes, springs and flowers in a space where one tile is 1x1 and the
/// tile centre is the origin.
abstract final class PipeArt {
  static const double _shell = .345;
  static const double _metal = .295;
  static const double _hollow = .165;
  static const double _stream = .15;

  static void slab(Canvas canvas, FluxTokens t, TileVisual v) {
    final rect = Rect.fromCenter(center: Offset.zero, width: .93, height: .93);
    const radius = Radius.circular(.17);
    final face = mix(t.tileDry, t.tileWet, v.wet.clamp(0, 1));
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(rect.shift(const Offset(0, .028)), radius),
        Paint()..color = mix(face, t.night ? Colors.black : t.pipe, .26),
      )
      ..drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = face);
    if (v.hint > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(.015), radius),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .045
          ..color = t.gold.withValues(alpha: v.hint),
      );
    }
  }

  static void pipe(Canvas canvas, FluxTokens t, TileVisual v, double time) {
    if (v.scale <= 0) return;
    canvas
      ..save()
      ..scale(v.scale)
      ..rotate(v.angle * math.pi / 2);

    final sides = [
      for (var s = 0; s < Pipes.sides; s++)
        if (Pipes.opens(v.mask, s)) s,
    ];
    _network(canvas, sides, _shell, t.pipeEdge);
    _network(canvas, sides, _metal, t.pipe);
    // A thin sheen along the upper wall keeps the metal from looking flat.
    _network(canvas, sides, _hollow + .045, lighten(t.pipe, .16));
    _network(canvas, sides, _hollow, t.pipeHollow);
    if (v.wet > 0) _water(canvas, t, sides, v, time);
    for (final s in sides) {
      _flange(canvas, t, s);
    }

    // Centre pieces stay upright while the pipe turns beneath them.
    canvas.rotate(-v.angle * math.pi / 2);
    if (v.isSource) spring(canvas, t, time);
    if (v.isFlower) {
      if (v.bloom < 1) bud(canvas, t, 1 - v.bloom);
      if (v.bloom > 0) {
        flower(canvas, t,
            radius: .25 * Curves.elasticOut.transform(v.bloom.clamp(0, 1)),
            turn: (1 - v.bloom) * -.8);
      }
    }
    canvas.restore();
  }

  static Offset _dir(int side) => switch (side) {
        0 => const Offset(0, -1),
        1 => const Offset(1, 0),
        2 => const Offset(0, 1),
        _ => const Offset(-1, 0),
      };

  static void _network(
      Canvas canvas, List<int> sides, double width, Color color) {
    final line = Paint()
      ..color = color
      ..strokeWidth = width;
    for (final s in sides) {
      canvas.drawLine(Offset.zero, _dir(s) * .5, line);
    }
    canvas.drawCircle(Offset.zero, width / 2, Paint()..color = color);
  }

  static void _flange(Canvas canvas, FluxTokens t, int side) {
    canvas
      ..save()
      ..rotate(side * math.pi / 2)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-.2, -.5, .2, -.425),
          const Radius.circular(.025),
        ),
        Paint()..color = t.pipeEdge,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-.185, -.485, .185, -.462),
          const Radius.circular(.012),
        ),
        Paint()..color = mix(t.pipeEdge, t.pipe, .55),
      )
      ..restore();
  }

  static void _water(
      Canvas canvas, FluxTokens t, List<int> sides, TileVisual v, double time) {
    final line = Paint()
      ..color = t.water
      ..strokeWidth = _stream;
    final fromCentre = !sides.contains(v.inflow);
    final incoming = fromCentre ? 1.0 : (v.wet * 2).clamp(0.0, 1.0);
    final outgoing =
        fromCentre ? v.wet.clamp(0.0, 1.0) : (v.wet * 2 - 1).clamp(0.0, 1.0);
    if (!fromCentre) {
      final d = _dir(v.inflow);
      canvas.drawLine(d * .5, d * (.5 * (1 - incoming)), line);
    }
    if (incoming >= 1) {
      canvas.drawCircle(Offset.zero, _stream / 2, Paint()..color = t.water);
      for (final s in sides) {
        if (s != v.inflow) {
          canvas.drawLine(Offset.zero, _dir(s) * (.5 * outgoing), line);
        }
      }
    }
    if (v.wet < 1) return;

    // Glints drift downstream along every arm.
    final glint = Paint()
      ..color = Colors.white.withValues(alpha: .5)
      ..strokeWidth = .028
      ..strokeCap = StrokeCap.round;
    for (final s in sides) {
      final along = (time * .55 + s * .37) % 1.0;
      final at = s == v.inflow ? .4 - along * .3 : .1 + along * .3;
      final d = _dir(s);
      canvas.drawLine(d * (at - .045), d * (at + .045), glint);
    }
  }

  static void spring(Canvas canvas, FluxTokens t, double time) {
    final pulse = (math.sin(time * 2.4) + 1) / 2;
    canvas
      ..drawCircle(Offset.zero, .335, Paint()..color = darken(t.water, .32))
      ..drawCircle(Offset.zero, .275, Paint()..color = t.water)
      ..drawCircle(
          Offset.zero,
          .16 + pulse * .04,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .018
            ..color = Colors.white.withValues(alpha: .4 * (1 - pulse)));
    drop(canvas, Offset.zero, .13, Colors.white);
  }

  static void drop(Canvas canvas, Offset at, double r, Color color) {
    final path = Path()
      ..moveTo(at.dx, at.dy - r * 1.25)
      ..cubicTo(at.dx + r * .35, at.dy - r * .7, at.dx + r * .75,
          at.dy - r * .2, at.dx + r * .75, at.dy + r * .3)
      ..arcToPoint(Offset(at.dx - r * .75, at.dy + r * .3),
          radius: Radius.circular(r * .75))
      ..cubicTo(at.dx - r * .75, at.dy - r * .2, at.dx - r * .35,
          at.dy - r * .7, at.dx, at.dy - r * 1.25)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  static void bud(Canvas canvas, FluxTokens t, double size) {
    canvas
      ..drawCircle(
          Offset.zero, .145 * size, Paint()..color = darken(t.leaf, .18))
      ..drawCircle(
          Offset.zero, .122 * size, Paint()..color = lighten(t.leaf, .2))
      ..drawCircle(const Offset(-.04, -.045) * size, .036 * size,
          Paint()..color = lighten(t.leaf, .62));
  }

  /// A five-petal bloom around the origin.
  static void flower(Canvas canvas, FluxTokens t,
      {required double radius, double turn = 0}) {
    if (radius <= 0) return;
    final edge = Paint()..color = darken(t.bloom, .2);
    final petal = Paint()..color = lighten(t.bloom, .16);
    final tip = Paint()..color = lighten(t.bloom, .4);
    Offset at(int i, double r) =>
        Offset.fromDirection(turn - math.pi / 2 + i * math.pi * 2 / 5, r);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(at(i, radius * .56), radius * .48, edge);
    }
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(at(i, radius * .56), radius * .41, petal);
    }
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(at(i, radius * .72), radius * .15, tip);
    }
    final heart = contrastRatio(t.gold, lighten(t.bloom, .16)) < 1.2
        ? Colors.white
        : t.gold;
    canvas
      ..drawCircle(
          Offset.zero, radius * .33, Paint()..color = darken(heart, .2))
      ..drawCircle(Offset.zero, radius * .27, Paint()..color = heart);
  }
}

/// Paints a whole board of [TileVisual]s that fills the canvas.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.cols,
    required this.rows,
    required this.tokens,
    required this.tiles,
    required this.time,
    this.semantics,
    super.repaint,
  });

  final int cols;
  final int rows;
  final FluxTokens tokens;
  final TileVisual Function(int index) tiles;
  final double Function() time;
  final List<CustomPainterSemantics> Function(Size size)? semantics;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = size.width / cols;
    final now = time();
    final visuals = [for (var i = 0; i < cols * rows; i++) tiles(i)];

    void each(
        bool Function(TileVisual v) test, void Function(TileVisual v) draw) {
      for (var i = 0; i < visuals.length; i++) {
        if (!test(visuals[i])) continue;
        canvas
          ..save()
          ..translate((i % cols + .5) * pitch, (i ~/ cols + .5) * pitch)
          ..scale(pitch);
        draw(visuals[i]);
        canvas.restore();
      }
    }

    bool turning(TileVisual v) => (v.angle - v.angle.round()).abs() > .001;
    void pipe(TileVisual v) => PipeArt.pipe(canvas, tokens, v, now);

    each((_) => true, (v) => PipeArt.slab(canvas, tokens, v));
    each((v) => !turning(v) && !v.isSource, pipe);
    each((v) => !turning(v) && v.isSource, pipe);
    each(turning, pipe);
  }

  @override
  SemanticsBuilderCallback? get semanticsBuilder => semantics;

  @override
  bool shouldRebuildSemantics(BoardPainter oldDelegate) => semantics != null;

  @override
  bool shouldRepaint(BoardPainter oldDelegate) => true;
}
