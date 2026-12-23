import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import '../app/ads/ads_gateway.dart';
import '../app/app.dart';
import '../app/providers.dart';
import '../app/router.dart';
import '../app/routes.dart';
import '../app/theme/app_tokens.dart';
import '../core/clock.dart';
import '../data/database/app_database.dart';
import '../data/providers.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../domain/settings/appearance.dart';
import 'debug_clock.dart';
import 'sample_data.dart';

/// **Debug-only entry point** for the visual fidelity protocol (CLAUDE.md):
///
/// ```
/// flutter run -t lib/debug/main_debug.dart \
///   --dart-define=SEED_PROFILE=base --dart-define=THEME=dark
/// ```
///
/// Fixed clock (Mon 12 Oct 2026, 17:00), en_GB formatting, and a fresh
/// in-memory database seeded with the profile from
/// docs/WIREFRAME_SAMPLE_DATA.md. The production `main.dart` never imports
/// this file, so none of it ships in a release build.
Future<void> main() async {
  if (!kDebugMode) throw StateError('main_debug.dart is debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  AdsConfig.validate();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting();

  final launch = Uri.parse(PlatformDispatcher.instance.defaultRouteName);
  final profile = SampleProfile.values.byName(
    launch.queryParameters['profile'] ??
        const String.fromEnvironment('SEED_PROFILE', defaultValue: 'base'),
  );
  final themeName =
      launch.queryParameters['theme'] ??
      const String.fromEnvironment('THEME', defaultValue: 'dark');
  // The theme (THEME-1): `palette=cobalt|blush|forest|neon`; the Mode is `theme`.
  final paletteName =
      launch.queryParameters['palette'] ??
      const String.fromEnvironment('PALETTE', defaultValue: 'cobalt');

  // Keep the main isolate free while seeding: a blank frame now, SQL on a
  // background isolate (a fresh temp file per launch). Seeding on the main
  // isolate took long enough for Android to report "not responding".
  runApp(ColoredBox(color: AppTokens.dark.bg));
  final file = File(
    '${(await getTemporaryDirectory()).path}/debug_seed.sqlite',
  );
  if (file.existsSync()) file.deleteSync();
  final db = AppDatabase(NativeDatabase.createInBackground(file));
  await seedSampleProfile(db, profile);
  final settingsRepo = DriftSettingsRepository(db);
  // Other query parameters (e.g. `run=1`) are kept for the app's route.
  final rest = {...launch.queryParameters}
    ..remove('profile')
    ..remove('theme')
    ..remove('palette')
    ..remove('clock');
  final path = await _resolveNamed(db, launch.path);
  final start = rest.isEmpty || path.isEmpty
      ? path
      : Uri(path: path, queryParameters: rest).toString();
  await settingsRepo.setMode(ModeSetting.values.byName(themeName));
  await settingsRepo.setThemeId(ThemeId.values.byName(paletteName));

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        // `&clock=real` runs on the phone's clock (notifications whose
        // time is weeks old are dropped by Android, Y5); the sample data
        // stays where it is.
        clockProvider.overrideWithValue(
          launch.queryParameters['clock'] == 'real'
              ? const SystemClock()
              : DebugClock(profileNow(profile)),
        ),
        appLocaleProvider.overrideWithValue('en_GB'),
        initialSettingsProvider.overrideWithValue(await settingsRepo.load()),
        initialLocationProvider.overrideWithValue(
          start.isEmpty ? Routes.home : start,
        ),
      ],
      child: const WorkoutLogApp(),
    ),
  );
}

/// `/exercises/@Bench Press/...` → `/exercises/<id>/...` and
/// `/routines/@Push day/...` → `/routines/<id>/...`, so screenshots can open
/// an exercise or a routine by name (ids are random UUIDs);
/// `/finished/@Core day/rate` is the routine's latest finished run.
Future<String> _resolveNamed(AppDatabase db, String path) async {
  final match = RegExp(
    r'^/(exercises|routines|finished)/@([^/]+)(.*)$',
  ).firstMatch(path);
  if (match == null) return path;
  final name = Uri.decodeComponent(match.group(2)!).trim().toLowerCase();
  if (match.group(1) == 'finished') {
    final rows = await db.select(db.routineCompletions).get();
    final latest =
        (rows.where((c) => c.routineName.toLowerCase() == name).toList()
              ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt)))
            .firstOrNull;
    return latest == null
        ? Routes.home
        : '/finished/${latest.id}${match.group(3)}';
  }
  final exercises = match.group(1) == 'exercises';
  final id = exercises
      ? (await (db.select(
          db.exercises,
        )..where((x) => x.nameKey.equals(name))).getSingleOrNull())?.id
      : (await (db.select(
          db.routines,
        )..where((x) => x.nameKey.equals(name))).getSingleOrNull())?.id;
  if (id == null) return exercises ? Routes.exercises : Routes.routines;
  return '/${match.group(1)}/$id${match.group(3)}';
}
