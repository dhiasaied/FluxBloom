import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/flux_theme.dart';
import '../../../core/theme/flux_tokens.dart';
import '../../../core/widgets/flower_icon.dart';
import '../../../core/widgets/flux_button.dart';

enum WinChoice { next, levels, replay }

class WinSummary {
  const WinSummary({
    required this.level,
    required this.stars,
    required this.moves,
    required this.par,
    required this.flowers,
    required this.hasNext,
  });

  final int level;
  final int stars;
  final int moves;
  final int par;
  final int flowers;
  final bool hasNext;
}

/// Shows the result card. Completes with null when dismissed with back.
Future<WinChoice?> showWinDialog(BuildContext context, WinSummary summary) {
  return showGeneralDialog<WinChoice>(
    context: context,
    barrierLabel: 'Level complete',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (context, _, __) => WinCard(summary: summary),
    transitionBuilder: (context, animation, _, child) {
      final t = Curves.easeOut.transform(animation.value);
      final tokens = FluxTokens.of(context);
      return Stack(
        fit: StackFit.expand,
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 9 * t, sigmaY: 9 * t),
            child: ColoredBox(
              color: darken(tokens.leaf, .55)
                  .withValues(alpha: (tokens.night ? .5 : .3) * t),
            ),
          ),
          Opacity(
            opacity: t,
            child: Transform.scale(
              scale: .9 + .1 * Curves.easeOutBack.transform(animation.value),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

class WinCard extends StatefulWidget {
  const WinCard({super.key, required this.summary});

  final WinSummary summary;

  @override
  State<WinCard> createState() => _WinCardState();
}

class _WinCardState extends State<WinCard> with SingleTickerProviderStateMixin {
  late final AnimationController _party = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _party.value = 1;
    } else if (_party.value == 0) {
      _party.forward();
    }
  }

  @override
  void dispose() {
    _party.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final s = widget.summary;
    void choose(WinChoice choice) => Navigator.of(context).pop(choice);

    final card = Container(
      width: 318,
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
      decoration: BoxDecoration(
        color: t.panel,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .22),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('LEVEL ${s.level}',
              style: FluxType.style(17, t.inkSoft, spacing: 1.2)),
          const SizedBox(height: 2),
          Semantics(
            header: true,
            liveRegion: true,
            child: FittedBox(
              child: Text('IN FULL BLOOM!', style: FluxType.title(t.ink, 27)),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '${s.stars} of 3 stars',
            child: SizedBox(
              height: 82,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++) _star(t, i, i < s.stars)
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: t.inset,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _stat(
                    t,
                    Icon(Icons.touch_app_rounded, size: 21, color: t.waterText),
                    s.moves,
                    'MOVES'),
                _stat(t, Icon(Icons.flag_rounded, size: 21, color: t.sunText),
                    s.par, 'PAR'),
                _stat(t, const FlowerIcon(size: 21), s.flowers, 'FLOWERS'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (s.hasNext) ...[
            SizedBox(
              width: double.infinity,
              child: FluxButton(
                label: 'NEXT',
                icon: Icons.arrow_forward_rounded,
                color: t.leaf,
                height: 60,
                fontSize: 23,
                onPressed: () => choose(WinChoice.next),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: FluxButton(
                  label: 'LEVELS',
                  icon: Icons.grid_view_rounded,
                  color: t.water,
                  height: 50,
                  fontSize: 19,
                  onPressed: () => choose(WinChoice.levels),
                ),
              ),
              const SizedBox(width: 14),
              RoundButton(
                icon: Icons.replay_rounded,
                label: 'Play again',
                onPressed: () => choose(WinChoice.replay),
              ),
            ],
          ),
        ],
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: CustomPaint(painter: _PetalPainter(t, _party))),
          SafeArea(
            minimum: const EdgeInsets.all(16),
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: card)),
          ),
        ],
      ),
    );
  }

  Widget _star(FluxTokens t, int i, bool earned) {
    final size = i == 1 ? 66.0 : 50.0;
    return Padding(
      padding: EdgeInsets.only(left: 5, right: 5, top: i == 1 ? 0 : 24),
      child: AnimatedBuilder(
        animation: _party,
        builder: (context, _) {
          final start = .14 + i * .1;
          final p = ((_party.value - start) / .28).clamp(0.0, 1.0);
          return Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.star_rounded, size: size, color: t.inset),
              if (earned && p > 0)
                Transform.rotate(
                  angle: (1 - Curves.easeOut.transform(p)) * -.9,
                  child: Transform.scale(
                    scale: Curves.elasticOut.transform(p),
                    child: Icon(Icons.star_rounded, size: size, color: t.gold),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(FluxTokens t, Widget icon, int value, String label) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            SizedBox(height: 23, child: Center(child: icon)),
            Text('$value',
                style: FluxType.style(24, t.ink, weight: 700, height: 1.15)),
            Text(label, style: FluxType.style(12, t.inkSoft, spacing: .6)),
          ],
        ),
      ),
    );
  }
}

/// One burst of petals from behind the card.
class _PetalPainter extends CustomPainter {
  _PetalPainter(this.t, this.party) : super(repaint: party);

  final FluxTokens t;
  final Animation<double> party;

  @override
  void paint(Canvas canvas, Size size) {
    final p = party.value;
    if (p <= 0 || p >= 1) return;
    final colors = [t.bloom, lighten(t.bloom, .35), t.gold, t.leaf];
    final centre = Offset(size.width / 2, size.height * .42);
    final reach = math.min(size.width, 560.0) * .75;
    for (var i = 0; i < 34; i++) {
      final angle = i * 2.399963;
      final speed = .45 + (i * 37 % 100) / 180;
      final travel = Curves.easeOutCubic.transform(p) * reach * speed;
      final at = centre +
          Offset.fromDirection(angle, travel) +
          Offset(0, p * p * size.height * .28);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(angle + p * 7)
        ..drawOval(
          Rect.fromCenter(
              center: Offset.zero, width: 9, height: 15.0 + i % 3 * 2),
          Paint()
            ..color = colors[i % colors.length]
                .withValues(alpha: (1 - p).clamp(0, 1)),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_PetalPainter oldDelegate) => oldDelegate.t != t;
}
