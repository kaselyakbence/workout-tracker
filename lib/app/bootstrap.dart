import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import '../data/database/app_database.dart';
import '../data/providers.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../shared/widgets/app_button.dart';
import 'app.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// Opens the database and builds the app, or a recovery screen when the
/// database cannot be opened (Phase 8 robustness). The data is never
/// touched or deleted here; "Try again" simply repeats the attempt.
/// [initialLocation] is for tests that start on a given screen.
Future<Widget> bootstrap(
  AppDatabase Function() openDatabase, {
  String? initialLocation,
}) async {
  AppDatabase? db;
  try {
    db = openDatabase();
    // The first query forces the (lazy) open and any migration.
    final settings = await DriftSettingsRepository(db).load();
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        if (initialLocation != null)
          initialLocationProvider.overrideWithValue(initialLocation),
      ],
      child: const WorkoutLogApp(),
    );
  } on Object {
    await db?.close().catchError((_) {});
    return StartupErrorApp(
      onRetry: () => bootstrap(openDatabase, initialLocation: initialLocation),
    );
  }
}

/// Shown when the database can't be opened. Dark tokens (settings are in
/// the database, so the theme choice is unknown here).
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
