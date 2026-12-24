import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/flux_theme.dart';
import '../theme/flux_tokens.dart';
import 'flux_button.dart';

/// Cross-fade between transparent pages: the old one leaves as the new rises.
class FluxRoute<T> extends PageRouteBuilder<T> {
  FluxRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (context, animation, secondary, child) {
            final enter =
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            final leave = CurvedAnimation(
                parent: secondary, curve: const Interval(0, .7));
            return FadeTransition(
              opacity: ReverseAnimation(leave),
              child: FadeTransition(
                opacity: enter,
                child: SlideTransition(
                  position:
                      Tween(begin: const Offset(0, .025), end: Offset.zero)
                          .animate(enter),
                  child: child,
                ),
              ),
            );
          },
        );

  /// Only pages replace each other; dialogs open over a visible page.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is PageRoute;
}

/// Transparent page scaffold with safe areas and matching system bars.
class FluxPage extends StatelessWidget {
  const FluxPage({super.key, required this.child, this.bleed = false});

  final Widget child;

  /// Lets scrolling content run under the bottom system bar.
  final bool bleed;

  @override
  Widget build(BuildContext context) {
    final night = FluxTokens.of(context).night;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (night ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: !bleed,
          minimum: EdgeInsets.only(bottom: bleed ? 0 : 12),
          child: child,
        ),
      ),
    );
  }
}

/// Back button, centred title and one trailing control.
class FluxHeader extends StatelessWidget {
  const FluxHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: SizedBox(
        height: RoundButton.size,
        child: NavigationToolbar(
          leading: RoundButton(
            icon: Icons.arrow_back_rounded,
            label: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          middle: Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(title,
                  style: FluxType.title(FluxTokens.of(context).ink)),
            ),
          ),
          trailing: trailing,
        ),
      ),
    );
  }
}
