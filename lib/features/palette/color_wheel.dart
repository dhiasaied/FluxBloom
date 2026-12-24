import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/flux_palette.dart';
import '../../core/theme/flux_tokens.dart';

/// Hue ring around a saturation/brightness square.
class ColorWheel extends StatefulWidget {
  const ColorWheel({
    super.key,
    required this.color,
    required this.onChanged,
    this.size = 236,
  });

  final Color color;
  final ValueChanged<Color> onChanged;
  final double size;

  @override
  State<ColorWheel> createState() => _ColorWheelState();
}

enum _Grip { none, hue, shade }

class _ColorWheelState extends State<ColorWheel> {
  late HSVColor _hsv = HSVColor.fromColor(widget.color);
  _Grip _grip = _Grip.none;

  static const double _ring = 26;

  double get _half => (widget.size / 2 - _ring - 12) / math.sqrt2;

  @override
  void didUpdateWidget(ColorWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep our own hue for greys, where the colour alone cannot carry it.
    if (widget.color.rgb != _hsv.toColor().rgb) {
      final next = HSVColor.fromColor(widget.color);
      _hsv = next.saturation == 0 ? next.withHue(_hsv.hue) : next;
    }
  }

  void _grab(Offset local) {
    final p = local - Offset(widget.size / 2, widget.size / 2);
    if ((p.distance - (widget.size / 2 - _ring / 2)).abs() < _ring) {
      _grip = _Grip.hue;
    } else if (p.dx.abs() < _half + 10 && p.dy.abs() < _half + 10) {
      _grip = _Grip.shade;
    } else {
      _grip = _Grip.none;
    }
    _drag(local);
  }

  void _drag(Offset local) {
    final p = local - Offset(widget.size / 2, widget.size / 2);
    switch (_grip) {
      case _Grip.none:
        return;
      case _Grip.hue:
        _set(_hsv.withHue(
            (math.atan2(p.dy, p.dx) * 180 / math.pi + 90 + 360) % 360));
      case _Grip.shade:
        _set(_hsv
            .withSaturation(((p.dx + _half) / (_half * 2)).clamp(0, 1))
            .withValue((1 - (p.dy + _half) / (_half * 2)).clamp(0, 1)));
    }
  }

  void _set(HSVColor next) {
    setState(() => _hsv = next);
    widget.onChanged(next.toColor());
  }

  @override
  Widget build(BuildContext context) {
    void nudge(double by) => _set(_hsv.withHue((_hsv.hue + by) % 360));
    return Semantics(
      label: 'Colour wheel',
      value: 'Hue ${_hsv.hue.round()} degrees',
      increasedValue: 'Hue ${((_hsv.hue + 10) % 360).round()} degrees',
      decreasedValue: 'Hue ${((_hsv.hue - 10) % 360).round()} degrees',
      onIncrease: () => nudge(10),
      onDecrease: () => nudge(-10),
      child: RawGestureDetector(
        // Claims the pointer at once so the page does not scroll mid-drag.
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new, (_) {}),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _grab(e.localPosition),
          onPointerMove: (e) => _drag(e.localPosition),
          child: CustomPaint(
            size: Size.square(widget.size),
            painter:
                _WheelPainter(_hsv, _half, _ring, FluxTokens.of(context).panel),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.hsv, this.half, this.ring, this.rim);

  final HSVColor hsv;
  final double half;
  final double ring;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2 - ring / 2;
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring - 6
        ..shader = SweepGradient(
          transform: const GradientRotation(-math.pi / 2),
          colors: [
            for (var h = 0; h <= 360; h += 30)
              HSVColor.fromAHSV(1, h % 360, .85, .95).toColor(),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );

    final square =
        Rect.fromCenter(center: centre, width: half * 2, height: half * 2);
    final rounded = RRect.fromRectAndRadius(square, const Radius.circular(18));
    canvas
      ..drawRRect(
        rounded,
        Paint()
          ..shader = LinearGradient(colors: [
            Colors.white,
            HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor(),
          ]).createShader(square),
      )
      ..drawRRect(
        rounded,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
          ).createShader(square),
      );

    void knob(Offset at, Color color) {
      canvas
        ..drawCircle(
            at,
            15,
            Paint()
              ..color = const Color(0x40000000)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3))
        ..drawCircle(at, 14, Paint()..color = Colors.white)
        ..drawCircle(at, 10.5, Paint()..color = color);
    }

    knob(
      centre + Offset.fromDirection((hsv.hue - 90) * math.pi / 180, radius),
      HSVColor.fromAHSV(1, hsv.hue, .85, .95).toColor(),
    );
    knob(
      square.topLeft +
          Offset(hsv.saturation * half * 2, (1 - hsv.value) * half * 2),
      hsv.toColor(),
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.hsv != hsv || old.rim != rim;
}
