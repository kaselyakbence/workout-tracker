import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../core/strings.dart';
import '../data/database/app_database.dart';
import '../data/providers.dart';
import '../data/repositories/drift_install_state_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../domain/first_run.dart';
import '../shared/widgets/app_button.dart';
import 'app.dart';
import 'router.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// Opens the database and builds the app, or a recovery screen when the
/// database cannot be opened (Phase 8 robustness). The data is never
/// touched or deleted here; "Try again" simply repeats the attempt.
/// [initialLocation] is for tests that start on a given screen.
///
/// Sprint 4 (RUN-1, RUN-7): a fresh install opens on the first-run flow.
/// [region] is the phone's country (RUN-4); it defaults to the locale's.
Future<Widget> bootstrap(
  AppDatabase Function() openDatabase, {
  String? initialLocation,
  Clock clock = const SystemClock(),
  String? region,
}) async {
  AppDatabase? db;
  try {
    db = openDatabase();
    // The first query forces the (lazy) open and any migration.
    await DriftSettingsRepository(db).load();
    final install = await DriftInstallStateRepository(db).prepare(
      freshDatabase: db.wasCreated,
      nowMillis: clock.now().millisecondsSinceEpoch,
      region: RegionDefaults.of(
        region ?? PlatformDispatcher.instance.locale.countryCode,
      ),
    );
    // Read after `prepare`, which may have written the region's units.
    final settings = await DriftSettingsRepository(db).load();
    final start =
        initialLocation ?? (install.firstRunDone ? null : Routes.firstRun);
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        if (start != null) initialLocationProvider.overrideWithValue(start),
      ],
      child: const WorkoutLogApp(),
    );
  } on Object {
    await db?.close().catchError((_) {});
    return StartupErrorApp(
      onRetry: () => bootstrap(
        openDatabase,
        initialLocation: initialLocation,
        clock: clock,
        region: region,
      ),
    );
  }
}

/// Shown when the database can't be opened. Cobalt dark (settings are in
/// the database, so the theme and Mode are unknown here; Q65 d).
class StartupErrorApp extends StatefulWidget {
  const StartupErrorApp({super.key, required this.onRetry});

  final Future<Widget> Function() onRetry;

  @override
  State<StartupErrorApp> createState() => _StartupErrorAppState();
}

class _StartupErrorAppState extends State<StartupErrorApp> {
  Widget? _replacement;
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    final next = await widget.onRetry();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (next is! StartupErrorApp) _replacement = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_replacement != null) return _replacement!;
    return MaterialApp(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.dark),
      home: Builder(
        builder: (context) {
          final t = context.tokens;
          final text = context.text;
          return Scaffold(
            backgroundColor: t.bg,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.screen),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        Strings.startupErrorTitle,
                        style: text.detailTitle,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(Strings.startupErrorBody, style: text.bodyMuted),
                    const SizedBox(height: AppSpace.xxl),
                    AppButton.primary(
                      label: Strings.tryAgain,
                      expand: true,
                      onPressed: _busy ? null : _retry,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
