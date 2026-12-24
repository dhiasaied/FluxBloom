import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/fluxbloom_app.dart';
import 'core/services/feedback_service.dart';
import 'core/services/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Fredoka'],
        await rootBundle.loadString('assets/fonts/Fredoka-OFL.txt'));
  });
  runApp(FluxBloomApp(
    store: await PreferencesStore.open(),
    sounds: AssetSoundPlayer(),
  ));
}
