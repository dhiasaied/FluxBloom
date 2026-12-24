import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/game/view/pipe_painter.dart';
import '../theme/flux_theme.dart';
import '../theme/flux_tokens.dart';

/// The wordmark: the U of FLUX is a running pipe, an O of BLOOM is a flower.
class FluxLogo extends StatefulWidget {
  const FluxLogo({super.key, this.width = 330});

  final double width;

  @override
  State<FluxLogo> createState() => _FluxLogoState();
}

class _FluxLogoState extends State<FluxLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'FluxBloom',
      header: true,
      image: true,
      child: AnimatedBuilder(
        animation: _float,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, math.sin(_float.value * math.pi * 2) * 5),
          child: child,
        ),
        child: CustomPaint(
          size: Size(widget.width, widget.width * LogoPainter.aspect),
          painter: LogoPainter(FluxTokens.of(context), _float),
        ),
      ),
    );
  }
}

class LogoPainter extends CustomPainter {
  LogoPainter(this.t, this.phase) : super(repaint: phase);

  final FluxTokens t;
  final Animation<double> phase;

  static const double aspect = .62;
  static const double _font = 100;
  static const double _cap = _font * .7;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 340);
    canvas.save();
    canvas.translate(0, -12);
    canvas.rotate(-.045);
    _word(canvas, 'FLUX', t.night ? lighten(t.water, .1) : t.water);
    canvas.restore();
    canvas.save();
    canvas.translate(0, 74);
    canvas.rotate(-.025);
    _word(canvas, 'BLOOM', t.bloom);
    canvas.restore();
  }

  /// Draws a word centred on x with its baseline at y = 0, in three sticker
  /// layers: outer ink, white rim, then the coloured letters.
  void _word(Canvas canvas, String word, Color color) {
    TextPainter letter(String c, Paint paint) => TextPainter(
          text: TextSpan(
            text: c,
            style: FluxType.style(_font, Colors.black, weight: 700)
                .copyWith(color: null, foreground: paint),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

    const uWidth = 66.0, flowerWidth = 70.0, gap = 2.0;
    final flowerAt = word.indexOf('O');
    final widths = [
      for (var i = 0; i < word.length; i++)
        if (word[i] == 'U')
          uWidth
        else if (i == flowerAt)
          flowerWidth
        else
          letter(word[i], Paint()).width + gap,
    ];
    final total = widths.fold(0.0, (a, b) => a + b);

    void layer(Color c, double grow, {bool fill = false}) {
      var x = -total / 2;
      final paint = Paint()
        ..color = c
        ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = grow * 2
        ..strokeJoin = StrokeJoin.round;
      for (var i = 0; i < word.length; i++) {
        final centre = x + widths[i] / 2;
        if (word[i] == 'U') {
          _pipeU(canvas, centre, fill ? null : c, grow);
        } else if (i == flowerAt) {
          canvas
            ..save()
            ..translate(centre, -_cap / 2);
          if (fill) {
            final turn = phase.value * math.pi * 2 / 5;
            PipeArt.flower(canvas, t, radius: 35, turn: turn);
          } else {
            canvas.drawCircle(Offset.zero, 34 + grow, Paint()..color = c);
          }
          canvas.restore();
        } else {
          final glyph = letter(word[i], paint);
          final base =
              glyph.computeDistanceToActualBaseline(TextBaseline.alphabetic);
          glyph.paint(canvas, Offset(x + gap / 2, -base));
        }
        x += widths[i];
      }
    }

    final outer = t.night ? const Color(0xFF071012) : t.ink;
    layer(outer, 12);
    layer(Colors.white, 7.5);
    layer(color, 0, fill: true);
  }

  void _pipeU(Canvas canvas, double x, Color? rim, double grow) {
    const half = 17.0, bodyWidth = 24.0;
    final path = Path()
      ..moveTo(x - half, -_cap + 4)
      ..lineTo(x - half, -30)
      ..arcToPoint(Offset(x + half, -30),
          radius: const Radius.circular(half), clockwise: false)
      ..lineTo(x + half, -_cap + 4);
    Paint stroke(double w, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = c;
    Rect lip(double dx) =>
        Rect.fromLTRB(x + dx - 15, -_cap - 2, x + dx + 15, -_cap + 8);

    if (rim != null) {
      canvas.drawPath(path, stroke(bodyWidth + 2 * grow, rim));
      for (final dx in const [-half, half]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              lip(dx).inflate(grow), Radius.circular(grow * .8)),
          Paint()..color = rim,
        );
      }
      return;
    }
    canvas
      ..drawPath(path, stroke(bodyWidth + 2, t.pipeEdge))
      ..drawPath(path, stroke(bodyWidth - 2.5, t.pipe))
      ..drawPath(path, stroke(13, t.pipeHollow))
      ..drawPath(path, stroke(11, t.water));
    final metric = path.computeMetrics().first;
    for (var i = 0; i < 3; i++) {
      final at = (phase.value * 2 + i / 3) % 1.0 * metric.length;
      canvas.drawPath(
        metric.extractPath(at, at + 9),
        stroke(2.6, Colors.white.withValues(alpha: .65))
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final dx in const [-half, half]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(lip(dx), const Radius.circular(3)),
        Paint()..color = t.pipeEdge,
      );
    }
  }

  @override
  bool shouldRepaint(LogoPainter oldDelegate) => oldDelegate.t != t;
}
