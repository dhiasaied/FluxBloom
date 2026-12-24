import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/feedback_service.dart';
import '../../core/theme/flux_theme.dart';
import '../../core/theme/flux_tokens.dart';
import '../../core/widgets/flux_button.dart';
import '../../core/widgets/flux_logo.dart';
import '../../core/widgets/flux_page.dart';
import '../game/view/game_screen.dart';
import '../levels/levels_screen.dart';
import '../palette/palette_screen.dart';
import '../progress/progress_controller.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = FluxTokens.of(context);
    final progress = context.watch<ProgressController>();
    final feedback = context.watch<FeedbackService>();

    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 230,
          child: FluxButton(
            label: 'PLAY',
            caption: 'Level ${progress.current}',
            icon: Icons.play_arrow_rounded,
            color: t.leaf,
            height: 72,
            fontSize: 28,
            onPressed: () => GameScreen.open(context, progress.current),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 196,
          child: FluxButton(
            label: 'LEVELS',
            icon: Icons.grid_view_rounded,
            color: t.water,
            onPressed: () => LevelsScreen.open(context),
          ),
        ),
      ],
    );

    Widget brand(double width) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FluxLogo(width: width),
            const SizedBox(height: 14),
            Text(
              'Turn the pipes. Water the garden.',
              textAlign: TextAlign.center,
              style: FluxType.style(17, t.inkSoft, weight: 500),
            ),
          ],
        );

    return FluxPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                InfoPill(
                  icon: Icon(Icons.star_rounded, size: 21, color: t.gold),
                  text: '${progress.totalStars}',
                  semanticLabel: '${progress.totalStars} stars collected',
                ),
                const Spacer(),
                RoundButton(
                  icon: Icons.palette_rounded,
                  label: 'Palette',
                  onPressed: () => PaletteScreen.open(context),
                ),
                const SizedBox(width: 10),
                RoundButton(
                  icon: feedback.hapticsOn
                      ? Icons.vibration_rounded
                      : Icons.mobile_off_rounded,
                  label: 'Vibration',
                  toggled: feedback.hapticsOn,
                  sound: null,
                  onPressed: feedback.toggleHaptics,
                ),
                const SizedBox(width: 10),
                RoundButton(
                  icon: feedback.soundOn
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  label: 'Sound',
                  toggled: feedback.soundOn,
                  sound: null,
                  onPressed: feedback.toggleSound,
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              if (box.maxWidth > box.maxHeight * 1.25 && box.maxHeight < 520) {
                final width = (box.maxWidth * .44)
                    .clamp(160.0, (box.maxHeight - 50) / LogoPainter.aspect);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Flexible(child: FittedBox(child: brand(width))),
                    Flexible(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: actions))),
                  ],
                );
              }
              final width = (box.maxWidth * .84).clamp(180.0, 420.0);
              return Column(
                children: [
                  const Spacer(flex: 5),
                  Flexible(
                      flex: 24,
                      child: FittedBox(
                          fit: BoxFit.scaleDown, child: brand(width))),
                  const Spacer(flex: 5),
                  actions,
                  const Spacer(flex: 6),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
