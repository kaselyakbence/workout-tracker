import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import '../app/app.dart';
import '../app/providers.dart';
import '../app/router.dart';
import '../app/routes.dart';
import '../app/theme/app_tokens.dart';
import '../data/database/app_database.dart';
import '../data/providers.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../domain/settings/theme_preference.dart';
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
  final start = await _resolveNamedExercise(db, launch.path);
  await settingsRepo.setTheme(ThemePreference.values.byName(themeName));

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(DebugClock(sampleNow)),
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

/// `/exercises/@Bench Press/...` → `/exercises/<id>/...`, so screenshots can
/// open an exercise by name (ids are random UUIDs).
Future<String> _resolveNamedExercise(AppDatabase db, String path) async {
  final match = RegExp(r'^/exercises/@([^/]+)(.*)$').firstMatch(path);
  if (match == null) return path;
  final name = Uri.decodeComponent(match.group(1)!);
  final row =
      await (db.select(db.exercises)
            ..where((x) => x.nameKey.equals(name.trim().toLowerCase())))
          .getSingleOrNull();
  return row == null
      ? Routes.exercises
      : '/exercises/${row.id}${match.group(2)}';
}
