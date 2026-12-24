import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/feedback_service.dart';
import '../theme/flux_theme.dart';
import '../theme/flux_tokens.dart';

/// Shared press behaviour: hover cursor, keyboard activation, focus and a
/// tap sound. [builder] receives how far the control is pressed, 0 to 1.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onPressed,
    required this.label,
    required this.builder,
    this.selected,
    this.toggled,
    this.sound = Sfx.tap,
    this.focusRadius = 22,
  });

  final VoidCallback? onPressed;
  final String label;
  final Widget Function(BuildContext context, double pressed) builder;
  final bool? selected;
  final bool? toggled;

  /// Null when the action plays its own sound.
  final Sfx? sound;
  final double focusRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _activate() {
    final sound = widget.sound;
    if (sound != null) context.read<FeedbackService>().play(sound);
    widget.onPressed?.call();
  }

  void _setDown(bool value) {
    if (_down != value && mounted) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      toggled: widget.toggled,
      label: widget.label,
      excludeSemantics: true,
      onTap: enabled ? _activate : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _setDown(true) : null,
          onTapUp: enabled ? (_) => _setDown(false) : null,
          onTapCancel: enabled ? () => _setDown(false) : null,
          onTap: enabled ? _activate : null,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.focusRadius),
              border: _focused
                  ? Border.all(
                      color: FluxTokens.of(context).ink,
                      width: 3,
                      strokeAlign: BorderSide.strokeAlignOutside)
                  : null,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _down && enabled ? 1 : 0),
              duration: Duration(milliseconds: _down ? 60 : 160),
              curve: Curves.easeOut,
              builder: (context, value, _) => widget.builder(context, value),
            ),
          ),
        ),
      ),
    );
  }
}

/// The chunky raised button used for every main action.
class FluxButton extends StatelessWidget {
  const FluxButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.caption,
    this.height = 58,
    this.fontSize = 21,
    this.sound = Sfx.tap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final String? caption;
  final double height;
  final double fontSize;
  final Sfx? sound;

  static const double _lift = 6;

  @override
  Widget build(BuildContext context) {
    final on = FluxTokens.onColor(color);
    final edge = darken(color, .3);
    final radius = BorderRadius.circular(height * .34);
    return Pressable(
      label: caption == null ? label : '$label, $caption',
      onPressed: onPressed,
      sound: sound,
      focusRadius: height * .34,
      builder: (context, pressed) => AnimatedOpacity(
        opacity: onPressed == null ? .5 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: height + _lift,
          padding: EdgeInsets.only(
              top: _lift * pressed, bottom: _lift * (1 - pressed)),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: edge.withValues(alpha: .28 * (1 - pressed * .6)),
                blurRadius: 16,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              color: color,
              boxShadow: [
                BoxShadow(
                    color: edge, offset: Offset(0, _lift * (1 - pressed))),
              ],
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                    color: lighten(color, .26).withValues(alpha: .7),
                    width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: on, size: fontSize * 1.15),
                      SizedBox(width: fontSize * .4),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label,
                              style: FluxType.style(fontSize, on,
                                  weight: 700, spacing: .6, height: 1.1)),
                          if (caption != null)
                            Text(caption!,
                                style: FluxType.style(
                                    (fontSize * .56).clamp(12, 15), on,
                                    height: 1.15)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small round panel button for navigation and toggles.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.toggled,
    this.sound = Sfx.tap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool? toggled;
  final Sfx? sound;

  static const double size = 48;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Pressable(
        label: label,
        toggled: toggled,
        onPressed: onPressed,
        sound: sound,
        focusRadius: size / 2,
        builder: (context, pressed) => Transform.scale(
          scale: 1 - pressed * .1,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: t.panel,
              shape: BoxShape.circle,
              boxShadow: softShadow(t),
            ),
            child: Icon(icon,
                size: 22, color: toggled == false ? t.inkSoft : t.ink),
          ),
        ),
      ),
    );
  }
}

List<BoxShadow> softShadow(FluxTokens t) => [
      BoxShadow(
        color: Colors.black.withValues(alpha: t.night ? .35 : .09),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ];

/// Rounded status chip such as "Moves 6".
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.icon,
    required this.text,
    required this.semanticLabel,
  });

  final Widget icon;
  final String text;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: t.panel,
          borderRadius: BorderRadius.circular(17),
          boxShadow: softShadow(t),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(text, style: FluxType.style(15, t.ink)),
          ],
        ),
      ),
    );
  }
}
