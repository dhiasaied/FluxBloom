import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/feedback_service.dart';
import '../../../core/theme/flux_theme.dart';
import '../../../core/theme/flux_tokens.dart';
import '../../../core/widgets/flower_icon.dart';
import '../../../core/widgets/flux_button.dart';
import '../../../core/widgets/flux_page.dart';
import '../../levels/levels_screen.dart';
import '../../progress/progress_controller.dart';
import '../domain/level_generator.dart';
import '../state/game_controller.dart';
import 'board_view.dart';
import 'win_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.levelNumber});

  final int levelNumber;

  static Route<void> route(int level) => FluxRoute(
        settings: const RouteSettings(name: 'game'),
        builder: (_) => GameScreen(key: ValueKey(level), levelNumber: level),
      );

  static void open(BuildContext context, int level) =>
      unawaited(Navigator.of(context).push(route(level)));

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _game =
      GameController(LevelGenerator.level(widget.levelNumber));
  late final FeedbackService _feedback = context.read<FeedbackService>();

  @override
  void initState() {
    super.initState();
    _game.addListener(_recordWin);
  }

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  /// Saves the moment the last flower is fed, so leaving during the
  /// celebration never loses a win.
  void _recordWin() {
    if (_game.isWon) {
      context
          .read<ProgressController>()
          .complete(widget.levelNumber, _game.stars);
    }
  }

  int get _wetCount {
    var count = 0;
    for (var i = 0; i < _game.level.size; i++) {
      if (_game.flow.isWet(i)) count++;
    }
    return count;
  }

  void _act(bool Function() action, Sfx sound) {
    final before = _wetCount;
    if (!action()) return;
    _feedback.play(sound);
    if (_wetCount > before) _feedback.play(Sfx.flow);
  }

  Future<void> _celebrate() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || !_game.isWon) return;
    _feedback.play(Sfx.win);
    final choice = await showWinDialog(
      context,
      WinSummary(
        level: widget.levelNumber,
        stars: _game.stars,
        moves: _game.moves,
        par: _game.level.par,
        flowers: _game.level.flowers.length,
        hasNext: widget.levelNumber < LevelGenerator.levelCount,
      ),
    );
    if (!mounted) return;
    final navigator = Navigator.of(context);
    switch (choice) {
      case WinChoice.next:
        unawaited(navigator
            .pushReplacement(GameScreen.route(widget.levelNumber + 1)));
      case WinChoice.levels:
        // Reuse the levels page when the game was opened from it.
        var below = false;
        navigator.popUntil((route) {
          below = route.settings.name == LevelsScreen.routeName;
          return below || route.isFirst;
        });
        if (!below) unawaited(navigator.push(LevelsScreen.route()));
      case WinChoice.replay:
        _game.restart();
      case null:
        navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final board = BoardView(
      game: _game,
      onTapTile: (i) => _act(() => _game.turn(i), Sfx.turn),
      onBloom: () => _feedback.play(Sfx.bloom),
      onSolved: _celebrate,
    );

    final restart = RoundButton(
      icon: Icons.refresh_rounded,
      label: 'Restart level',
      sound: Sfx.undo,
      onPressed: _game.restart,
    );
    final title = 'LEVEL ${widget.levelNumber}';

    return FluxPage(
      child: LayoutBuilder(
        builder: (context, box) => ListenableBuilder(
          listenable: _game,
          // The board listens on its own, so it is not rebuilt here.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: board,
          ),
          builder: (context, board) => box.maxWidth > box.maxHeight * 1.25
              ? _landscape(t, title, restart, board!)
              : Column(
                  children: [
                    FluxHeader(title: title, trailing: restart),
                    _stats(t, false),
                    Expanded(child: board!),
                    _tools(t, false),
                  ],
                ),
        ),
      ),
    );
  }

  /// Everything moves beside the board so it can use the full height.
  Widget _landscape(FluxTokens t, String title, Widget restart, Widget board) {
    Widget side(Alignment corner, Widget button, Widget content) => SizedBox(
          width: 176,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Align(alignment: corner, child: button),
                Expanded(child: Center(child: content)),
              ],
            ),
          ),
        );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Row(
          children: [
            const SizedBox(width: 16),
            side(
              Alignment.centerLeft,
              RoundButton(
                icon: Icons.arrow_back_rounded,
                label: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: FluxType.title(t.ink)),
                    ),
                    const SizedBox(height: 14),
                    _stats(t, true),
                  ],
                ),
              ),
            ),
            Expanded(child: board),
            side(Alignment.centerRight, restart, _tools(t, true)),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }

  Widget _stats(FluxTokens t, bool vertical) {
    final level = _game.level;
    final fed = _game.bloomed, flowers = level.flowers.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                InfoPill(
                  icon: const FlowerIcon(size: 20),
                  text: '$fed / $flowers',
                  semanticLabel: '$fed of $flowers flowers in bloom',
                ),
                InfoPill(
                  icon: Icon(Icons.touch_app_rounded,
                      size: 19, color: t.waterText),
                  text: 'Moves ${_game.moves}',
                  semanticLabel: '${_game.moves} moves',
                ),
                InfoPill(
                  icon: Icon(Icons.flag_rounded, size: 19, color: t.sunText),
                  text: 'Par ${level.par}',
                  semanticLabel: 'Par ${level.par} moves',
                ),
              ],
            ),
            if (widget.levelNumber == 1)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: SizedBox(
                  width: vertical ? 170 : null,
                  child: Text(
                    'Tap a pipe to turn it. Lead water to every bud.',
                    textAlign: TextAlign.center,
                    style: FluxType.style(16, t.ink, weight: 500),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tools(FluxTokens t, bool vertical) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: vertical ? 8 : 24, vertical: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Flex(
          direction: vertical ? Axis.vertical : Axis.horizontal,
          mainAxisSize: vertical ? MainAxisSize.min : MainAxisSize.max,
          spacing: 14,
          children: [
            for (final button in [
              FluxButton(
                label: 'UNDO',
                icon: Icons.undo_rounded,
                color: t.water,
                fontSize: 20,
                sound: null,
                onPressed:
                    _game.canUndo ? () => _act(_game.undo, Sfx.undo) : null,
              ),
              FluxButton(
                label: 'HINT',
                caption: '${_game.hintsLeft} left',
                icon: Icons.lightbulb_rounded,
                color: t.sun,
                fontSize: 20,
                sound: null,
                onPressed:
                    _game.canHint ? () => _act(_game.hint, Sfx.hint) : null,
              ),
            ])
              vertical ? button : Expanded(child: button),
          ],
        ),
      ),
    );
  }
}
