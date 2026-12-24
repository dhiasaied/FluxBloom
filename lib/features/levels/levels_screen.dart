import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/flux_theme.dart';
import '../../core/theme/flux_tokens.dart';
import '../../core/widgets/flower_icon.dart';
import '../../core/widgets/flux_button.dart';
import '../../core/widgets/flux_page.dart';
import '../game/domain/level_generator.dart';
import '../game/view/game_screen.dart';
import '../progress/progress_controller.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  static const String routeName = 'levels';
  static const int perPage = 20;
  static const int pageCount = LevelGenerator.levelCount ~/ perPage;

  static Route<void> route() => FluxRoute(
        settings: const RouteSettings(name: routeName),
        builder: (_) => const LevelsScreen(),
      );

  static void open(BuildContext context) =>
      unawaited(Navigator.of(context).push(route()));

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  late int _page = _currentPage;
  late final PageController _pages = PageController(initialPage: _page);

  int get _currentPage =>
      (context.read<ProgressController>().current - 1) ~/ LevelsScreen.perPage;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => unawaited(_pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      ));

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final progress = context.watch<ProgressController>();
    final first = _page * LevelsScreen.perPage + 1;
    final last = first + LevelsScreen.perPage - 1;
    final away = _page != _currentPage;

    return FluxPage(
      child: Column(
        children: [
          FluxHeader(
            title: 'LEVELS',
            trailing: InfoPill(
              icon: Icon(Icons.star_rounded, size: 21, color: t.gold),
              text: '${progress.totalStars}',
              semanticLabel: '${progress.totalStars} stars collected',
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _arrow(t, Icons.chevron_left_rounded, 'Previous page',
                  _page > 0 ? () => _go(_page - 1) : null),
              SizedBox(
                width: 128,
                child: Text(
                  '$first – $last',
                  textAlign: TextAlign.center,
                  style: FluxType.style(18, t.inkSoft, spacing: .5),
                ),
              ),
              _arrow(
                  t,
                  Icons.chevron_right_rounded,
                  'Next page',
                  _page < LevelsScreen.pageCount - 1
                      ? () => _go(_page + 1)
                      : null),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: LevelsScreen.pageCount,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, page) => _LevelGrid(
                first: page * LevelsScreen.perPage + 1,
                progress: progress,
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: away ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !away,
              child: ExcludeSemantics(
                excluding: !away,
                child: TextButton(
                  onPressed: away ? () => _go(_currentPage) : null,
                  child: Text('Back to level ${progress.current}',
                      style: FluxType.style(16, t.ink)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _arrow(
          FluxTokens t, IconData icon, String label, VoidCallback? onPressed) =>
      IconButton(
        icon: Icon(icon, size: 28),
        color: t.ink,
        disabledColor: t.inkSoft.withValues(alpha: .4),
        tooltip: label,
        onPressed: onPressed,
      );
}

class _LevelGrid extends StatelessWidget {
  const _LevelGrid({required this.first, required this.progress});

  final int first;
  final ProgressController progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = switch (box.maxWidth / box.maxHeight) {
        > 2.4 => 10,
        > 1.1 => 5,
        _ => 4,
      };
      final rows = (LevelsScreen.perPage / cols).ceil();
      const gap = 12.0;
      final cell = math.min(
        math.min((box.maxWidth - 40 - gap * (cols - 1)) / cols,
            (box.maxHeight - 28 - gap * (rows - 1)) / rows),
        104.0,
      );
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: cell * cols + gap * (cols - 1),
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var n = first; n < first + LevelsScreen.perPage; n++)
                  SizedBox.square(
                    dimension: cell - .01,
                    child: LevelTile(
                      number: n,
                      stars: progress.starsOf(n),
                      unlocked: progress.isUnlocked(n),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class LevelTile extends StatelessWidget {
  const LevelTile({
    super.key,
    required this.number,
    required this.stars,
    required this.unlocked,
  });

  final int number;
  final int stars;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final isNext = unlocked && stars == 0;
    if (!unlocked) {
      return Semantics(
        label: 'Level $number, locked',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.ink.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(Icons.lock_rounded,
              size: 22, color: t.ink.withValues(alpha: .42)),
        ),
      );
    }

    final fill = isNext ? t.leaf : t.panel;
    final on = isNext ? FluxTokens.onColor(fill) : t.ink;
    final edge = isNext ? darken(fill, .3) : t.panelEdge;
    return Pressable(
      label: isNext
          ? 'Level $number, next to play'
          : 'Level $number, $stars of 3 stars',
      onPressed: () => GameScreen.open(context, number),
      builder: (context, pressed) => Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Padding(
            padding:
                EdgeInsets.only(top: 4 * pressed, bottom: 4 * (1 - pressed)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: edge, offset: Offset(0, 4 * (1 - pressed))),
                  ...softShadow(t),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$number',
                          style: FluxType.style(25, on,
                              weight: 700, height: 1.15)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: i < stars
                                  ? t.gold
                                  : isNext
                                      ? on.withValues(alpha: .5)
                                      : t.ink.withValues(alpha: .18),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (stars == 3)
            const Positioned(top: -7, right: -5, child: FlowerIcon(size: 21)),
        ],
      ),
    );
  }
}
