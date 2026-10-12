import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'data/database/app_database.dart';
import 'data/providers.dart';
import 'data/repositories/drift_settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only for the MVP (also locked in AndroidManifest.xml).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Locale data for date formatting (bundled with intl; no network).
  await initializeDateFormatting();

  final db = AppDatabase.open();
  final settings = await DriftSettingsRepository(db).load();

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
      ],
      child: const WorkoutLogApp(),
    ),
  );
}
