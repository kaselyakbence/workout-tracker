import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/domain/ads.dart';

void main() {
  setUp(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  testWidgets('a corrupt database file shows the recovery screen; Try again '
      'opens the app once the database is readable', (tester) async {
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('wt_boot'),
    ))!;
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite')
      ..writeAsBytesSync(List.filled(4096, 7)); // not a SQLite file
    var healthy = false;
    AppDatabase open() => healthy
        ? AppDatabase(NativeDatabase.memory())
        : AppDatabase(NativeDatabase(file));

    final first = (await tester.runAsync(() => bootstrap(open)))!;
    expect(first, isA<StartupErrorApp>());
    await tester.pumpWidget(first);
    expect(find.text(Strings.startupErrorTitle), findsOneWidget);
    expect(find.text(Strings.startupErrorBody), findsOneWidget);
    // The user's file is left untouched.
    expect(file.lengthSync(), 4096);

    healthy = true;
    await tester.runAsync(() async {
      await tester.tap(find.text(Strings.tryAgain));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.text(Strings.startupErrorTitle), findsNothing);
    // A fresh (in-memory) database: the first-run flow (RUN-1).
    expect(find.text(Strings.getStarted), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a fresh install opens on Welcome with the region units '
      'preselected (RUN-1, RUN-4)', (tester) async {
    final app = (await tester.runAsync(
      () => bootstrap(() => AppDatabase(NativeDatabase.memory()), region: 'US'),
    ))!;
    await tester.pumpWidget(app);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text(Strings.getStarted), findsOneWidget);
    await tester.tap(find.text(Strings.getStarted));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    for (final label in ['lb', 'mi', Strings.sunday]) {
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(isSelected: true, isButton: true),
        reason: label,
      );
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an upgraded install never sees the flow; a flow left early '
      'shows again (A63, RUN-7)', (tester) async {
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('wt_boot'),
    ))!;
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    AppDatabase open() => AppDatabase(NativeDatabase(file));

    Future<void> launch() async {
      final app = (await tester.runAsync(() => bootstrap(open)))!;
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
    }

    Future<void> quit() async {
      // The real mock gateway's banner request (ADS-7) ends first.
      await tester.pump(MockAdsRules.maxDelay);
      final db = ProviderScope.containerOf(
        tester.element(find.byType(WorkoutLogApp)),
      ).read(appDatabaseProvider);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    // An earlier build created the database (no sprint 4 keys).
    await tester.runAsync(() async {
      final db = open();
      await DriftSettingsRepository(db).load();
      await db.close();
    });
    await launch();
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect(find.text(Strings.getStarted), findsNothing);
    await quit();

    // A fresh install left on Welcome: the flow shows again.
    await tester.runAsync(file.delete);
    await launch();
    expect(find.text(Strings.getStarted), findsOneWidget);
    await quit();
    await launch();
    expect(find.text(Strings.getStarted), findsOneWidget);
    await tester.tap(find.text(Strings.skip));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    await quit();
    await launch();
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    await quit();
  });
}
