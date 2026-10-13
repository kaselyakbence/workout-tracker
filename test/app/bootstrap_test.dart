import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/database/app_database.dart';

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
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
