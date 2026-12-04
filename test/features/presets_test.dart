import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/features/presets/preset_preview_dialog.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// SAMPLE_DATA_SPRINT4 section 3 (screens 63, 64).
Future<void> seedSettingsProfile(TestRepos r) async {
  final ids = {
    for (final n in ['Chest', 'Back', 'Biceps', 'Legs', 'Abs'])
      n: (await r.categories.create(n)).id,
  };
  await r.exercises.create(name: 'Bench Press', categoryId: ids['Chest']);
  await r.exercises.create(name: 'Back Squat', categoryId: ids['Legs']);
}

Future<TestRepos> open(
  WidgetTester tester,
  String location, [
  Future<void> Function(TestRepos r)? seed,
]) async {
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async => seed?.call(r));
  await pumpApp(tester, db: r.db, clock: clock, location: location);
  await settle(tester);
  return r;
}

Finder packRow(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InkWell));

Future<int> rows(WidgetTester tester, TestRepos r) => db(
  tester,
  () async =>
      (await r.db.select(r.db.exercises).get()).length +
      (await r.db.select(r.db.routines).get()).length,
);

void main() {
  testWidgets('Settings > Load presets opens the picker (PRE-11, CLN-4)', (
    tester,
  ) async {
    useTallView(tester);
    await open(tester, Routes.settings);
    await reveal(tester, find.text(Strings.loadPresets));
    // Last in the Data card: Import / Export, Categories, Hidden items.
    expect(
      tester.getTopLeft(find.text(Strings.loadPresets)).dy,
      greaterThan(tester.getTopLeft(find.text(Strings.titleHiddenItems)).dy),
    );
    await tester.tap(find.text(Strings.loadPresets));
    await settle(tester);
    expect(find.text(Strings.presetsIntro), findsOneWidget);
    expect(find.text(Strings.review), findsOneWidget);
  });

  testWidgets('the Settings profile: counts, preview and Load (63, 64)', (
    tester,
  ) async {
    useTallView(tester);
    final r = await open(tester, Routes.settings, seedSettingsProfile);
    await reveal(tester, find.text(Strings.loadPresets));
    await tester.tap(find.text(Strings.loadPresets));
    await settle(tester);
    expect(find.text('22 new'), findsOneWidget);
    expect(find.text('24 exercises. 2 already exist.'), findsOneWidget);
    expect(find.text('9 new'), findsOneWidget);
    expect(find.text(Strings.neededByRoutines), findsOneWidget);
    expect(
      tester.getSemantics(packRow('Bodyweight')),
      isSemantics(isChecked: false, hasCheckedState: true, isEnabled: true),
    );
    expect(
      tester.getSemantics(packRow('Cardio machines')),
      isSemantics(isChecked: true, hasCheckedState: true),
    );

    await tester.tap(find.text(Strings.review));
    await settle(tester);
    final dialog = find.byType(PresetPreviewDialog);
    String value(String label) => tester
        .widget<Text>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.text(label),
                  matching: find.byType(Row),
                ),
                matching: find.byType(Text),
              )
              .last,
        )
        .data!;
    expect(
      [
        for (final l in [
          Strings.previewExercises,
          Strings.previewCardioActivities,
          Strings.previewRoutines,
          Strings.previewCategories,
          Strings.previewSkipped,
        ])
          value(l),
      ],
      ['22', '6', '4', '2', '2'],
    );

    // Back returns to the picker without loading.
    await tester.tap(find.descendant(of: dialog, matching: find.text('Back')));
    await settle(tester);
    expect(dialog, findsNothing);
    expect(await rows(tester, r), 2);

    await tester.tap(find.text(Strings.review));
    await settle(tester);
    await tester.tap(find.text(Strings.load));
    await settle(tester);
    expect(find.text(Strings.presetsIntro), findsNothing);
    expect(find.text(Strings.titleHiddenItems), findsOneWidget);
    expect(
      find.text('Added 22 exercises, 6 cardio activities, 4 routines'),
      findsOneWidget,
    );
    expect(await rows(tester, r), 2 + 22 + 6 + 4);
  });

  testWidgets('Routines ticks and locks Gym basics (PRE-2)', (tester) async {
    useTallView(tester);
    await open(tester, Routes.loadPresets);
    final gym = packRow('Gym basics');
    expect(
      tester.getSemantics(gym),
      isSemantics(isChecked: true, isEnabled: false),
    );
    await tester.tap(gym);
    await tester.pump();
    expect(tester.getSemantics(gym), isSemantics(isChecked: true));

    await tester.tap(packRow('Routines'));
    await tester.pump();
    expect(find.text(Strings.neededByRoutines), findsNothing);
    await tester.tap(gym);
    await tester.pump();
    expect(
      tester.getSemantics(gym),
      isSemantics(isChecked: false, isEnabled: true),
    );

    // Ticking Routines ticks Gym basics again.
    await tester.tap(packRow('Routines'));
    await tester.pump();
    expect(tester.getSemantics(gym), isSemantics(isChecked: true));
    expect(find.text(Strings.neededByRoutines), findsOneWidget);
  });

  testWidgets('nothing ticked: Review is disabled', (tester) async {
    useTallView(tester);
    await open(tester, Routes.loadPresets);
    for (final name in ['Routines', 'Gym basics', 'Cardio machines']) {
      await tester.tap(packRow(name));
      await tester.pump();
    }
    await tester.tap(find.text(Strings.review));
    await settle(tester);
    expect(find.byType(PresetPreviewDialog), findsNothing);
  });

  testWidgets('a pack with nothing new starts unticked ("0 new")', (
    tester,
  ) async {
    useTallView(tester);
    await open(tester, Routes.loadPresets, (r) async {
      for (final n in [
        'Treadmill',
        'Rowing machine',
        'Stairmaster',
        'Exercise bike',
        'Elliptical',
        'Outdoor run',
      ]) {
        await r.exercises.create(name: n);
      }
    });
    expect(find.text('0 new'), findsOneWidget);
    expect(find.text('6 activities. 6 already exist.'), findsOneWidget);
    expect(
      tester.getSemantics(packRow('Cardio machines')),
      isSemantics(isChecked: false),
    );
  });

  for (final (location, title) in [
    (Routes.exercises, Strings.exercisesEmptyTitle),
    (Routes.cardio, Strings.cardioEmptyTitle),
    (Routes.routines, Strings.routinesEmptyTitle),
  ]) {
    testWidgets('empty $location has Load presets (PRE-11)', (tester) async {
      await open(tester, location);
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.text(Strings.loadPresets));
      await settle(tester);
      expect(find.text(Strings.presetsIntro), findsOneWidget);
    });
  }

  testWidgets('loading from an empty page fills it (PRE-12)', (tester) async {
    useTallView(tester);
    await open(tester, Routes.routines);
    await tester.tap(find.text(Strings.loadPresets));
    await settle(tester);
    await tester.tap(find.text(Strings.review));
    await settle(tester);
    await tester.tap(find.text(Strings.load));
    await settle(tester);
    expect(find.text(Strings.routinesEmptyTitle), findsNothing);
    expect(find.text('Full body'), findsOneWidget);
    expect(
      find.text('Added 24 exercises, 6 cardio activities, 4 routines'),
      findsOneWidget,
    );
  });

  testWidgets('first run: "Add 34 items" loads and goes Home (PRE-10)', (
    tester,
  ) async {
    useTallView(tester);
    final r = await open(tester, Routes.firstRunPresets);
    expect(find.text(Strings.presetsFirstRunTitle), findsOneWidget);
    expect(find.text('24 exercises'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 4 of 4'), findsOneWidget);
    await tester.tap(find.text('Add 34 items'));
    await settle(tester);
    expect(find.byType(PresetPreviewDialog), findsNothing);
    expect(find.text(Strings.presetsFirstRunTitle), findsNothing);
    expect(await rows(tester, r), 34);
  });
}
