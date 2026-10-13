// The MVP's main path on a real device or emulator (CLAUDE.md "Integration
// test"; MVP_PLAN definition of done):
//
//   flutter test integration_test/happy_path_test.dart -d <device>
//
// Empty app → create an exercise → add sets → finish → visible on Home,
// History (all) and Calendar. Also: "killing" the app mid-exercise (closing
// the database and starting again on the same file) loses nothing.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/database/app_database.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The simulated restart opens a second connection to the same file.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late File dbFile;
  AppDatabase open() => AppDatabase(NativeDatabase(dbFile));

  setUp(() async {
    final dir = await getTemporaryDirectory();
    dbFile = File(
      '${dir.path}/integration_${DateTime.now().microsecondsSinceEpoch}.sqlite',
    );
  });

  tearDown(() async {
    if (dbFile.existsSync()) dbFile.deleteSync();
  });

  testWidgets('empty → exercise → sets → finish → Home, History, Calendar; '
      'a killed app keeps its sets', (tester) async {
    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();

    // First run.
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    await tapText(tester, Strings.addFirstExercise);
    await tester.enterText(find.byType(EditableText).first, 'Squat');
    await tapText(tester, Strings.save);
    expect(find.text(Strings.logAnExercise), findsOneWidget);

    // Log two sets.
    await tapText(tester, Strings.logAnExercise);
    await tapText(tester, 'Squat');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    }
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
    }
    await tester.pumpAndSettle();
    await tapText(tester, Strings.addSet);
    await tapText(tester, Strings.addSet);
    expect(find.text(Strings.setCount(2)), findsOneWidget);

    // "Kill" the app: drop the widget tree and the database connection,
    // then start again on the same file (LOG-7, LOG-9).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();
    expect(find.text(Strings.draftBannerTitle('Squat')), findsOneWidget);
    await tapText(tester, Strings.draftBannerTitle('Squat'));
    await tapText(tester, Strings.resume);
    expect(find.text(Strings.setCount(2)), findsOneWidget);

    // Finish: lands on Home with the workout.
    await tapText(tester, Strings.finishExercise);
    expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);

    // History (all).
    await tapLabel(tester, Strings.a11yOpenMenu);
    await tapText(tester, Strings.navTools);
    await tapText(tester, 'All exercises');
    expect(find.text('Squat'), findsOneWidget);
    await tapLabel(tester, Strings.backToTools);

    // Calendar: today's card names the exercise.
    await tapText(tester, 'Workout days');
    expect(find.textContaining('Squat'), findsOneWidget);
    expect(find.textContaining('1 exercise · 2 sets'), findsOneWidget);
  });
}
