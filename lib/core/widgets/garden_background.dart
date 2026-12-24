import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/flux_tokens.dart';

/// Soft pools of the palette's colours with leaves drifting through.
/// It sits below the navigator, so pages cross-fade over a still garden.
class GardenBackground extends StatefulWidget {
  const GardenBackground({super.key, required this.child});

  final Widget child;

  @override
  State<GardenBackground> createState() => _GardenBackgroundState();
}

class _GardenBackgroundState extends State<GardenBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = FluxTokens.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _GlowPainter(tokens))),
        RepaintBoundary(
            child: CustomPaint(painter: _LeafPainter(tokens, _drift))),
        widget.child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.t);

  final FluxTokens t;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = t.backdrop);
    void pool(Alignment at, double reach, Color color) {
      final rect = Rect.fromCircle(
          center: at.withinRect(all), radius: size.longestSide * reach);
      canvas.drawRect(
        all,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(rect),
      );
    }

    pool(const Alignment(-1.1, -.35), .42, t.glowWater);
    pool(const Alignment(1.05, -.95), .46, t.glowSun);
    pool(const Alignment(1.1, .62), .4, t.glowBloom);
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => oldDelegate.t != t;
}

class _LeafPainter extends CustomPainter {
  _LeafPainter(this.t, this.drift) : super(repaint: drift);

  final FluxTokens t;
  final Animation<double> drift;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = t.leaf.withValues(alpha: t.night ? .2 : .15);
    for (var i = 0; i < 9; i++) {
      // Whole numbers of loops per cycle keep the repeat seamless.
      final p = (drift.value * (1 + i % 3) + i * .37) % 1.0;
      final sway = math.sin((drift.value * (3 + i % 4) + i / 9) * math.pi * 2);
      final s = 7.0 + i % 4 * 3;
      final leaf = Path()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * .8, 0, 0, s)
        ..quadraticBezierTo(-s * .8, 0, 0, -s);
      canvas
        ..save()
        ..translate((i * .618 + .08) % 1.0 * size.width + sway * 18,
            (p * 1.2 - .1) * size.height)
        ..rotate(i + sway * .7)
        ..drawPath(leaf, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => oldDelegate.t != t;
}
