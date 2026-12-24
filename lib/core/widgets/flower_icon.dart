import 'package:flutter/material.dart';

import '../../features/game/view/pipe_painter.dart';
import '../theme/flux_tokens.dart';

/// The FluxBloom flower as an inline icon.
class FlowerIcon extends StatelessWidget {
  const FlowerIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _FlowerPainter(FluxTokens.of(context)),
      );
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.tokens);

  final FluxTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    PipeArt.flower(canvas, tokens, radius: size.width / 2);
  }

  @override
  bool shouldRepaint(_FlowerPainter oldDelegate) =>
      oldDelegate.tokens != tokens;
}
