import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/database/app_database.dart';
import 'core/storage/preferences_storage.dart';
import 'core/utils/logger.dart';
import 'features/tts/data/tts_service.dart';
import 'features/prediction/data/prediction_engine.dart';

/// Runs all async initialisation before the app renders.
/// Failures here are fatal — shown as an error screen.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait by default (landscape unlocked per-profile in v1.1)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );

  AppLogger.info('Bootstrap starting…');

  await PreferencesStorage.instance.init();
  AppLogger.info('Preferences ready.');

  await AppDatabase.instance.init();
  AppLogger.info('Database ready.');

  await TtsService.instance.init();
  AppLogger.info('TTS ready.');

  await PredictionEngine.instance.init();
  AppLogger.info('Prediction engine ready.');

  AppLogger.info('Bootstrap complete.');
}
