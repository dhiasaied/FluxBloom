import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/feedback_service.dart';
import '../core/services/key_value_store.dart';
import '../core/theme/flux_theme.dart';
import '../core/theme/palette_controller.dart';
import '../core/widgets/flux_page.dart';
import '../core/widgets/garden_background.dart';
import '../features/home/home_screen.dart';
import '../features/progress/progress_controller.dart';

/// Composition root: wires services to state and state to the interface.
class FluxBloomApp extends StatelessWidget {
  const FluxBloomApp({super.key, required this.store, required this.sounds});

  final KeyValueStore store;
  final SoundPlayer sounds;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PaletteController(store)),
        ChangeNotifierProvider(create: (_) => FeedbackService(store, sounds)),
        ChangeNotifierProvider(create: (_) => ProgressController(store)),
      ],
      child: Consumer<PaletteController>(
        builder: (context, controller, _) => MaterialApp(
          title: 'FluxBloom',
          debugShowCheckedModeBanner: false,
          theme: buildFluxTheme(controller.palette),
          themeAnimationDuration: const Duration(milliseconds: 220),
          builder: (context, child) => GardenBackground(child: child!),
          onGenerateRoute: (settings) => FluxRoute<void>(
            settings: settings,
            builder: (_) => const HomeScreen(),
          ),
        ),
      ),
    );
  }
}
