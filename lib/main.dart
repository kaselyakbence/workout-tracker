import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/ads/ads_gateway.dart';
import 'app/bootstrap.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ADS-2: ADS_MODE=live (or a bad ADS_SCENARIO) fails here in debug,
  // before anything is drawn; release falls back to mock.
  AdsConfig.validate();
  // Portrait only for the MVP (also locked in AndroidManifest.xml).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Locale data for date formatting (bundled with intl; no network).
  await initializeDateFormatting();

  runApp(await bootstrap(AppDatabase.open));
}
