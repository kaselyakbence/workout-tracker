import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show seedDraft, seedSampleWorkout;

/// Phase 8 audit: every screen at 360 and 412 dp, at 1.0× and 1.3× text,
/// with data, has no overflow. Phases 4 to 7 sweep their own screens in
/// more states; this adds the Phase 2 and 3 screens and the startup error.
void main() {
  Future<({String exercise, String entry, String cardio, String cardioEntry})>
  seed(TestRepos r) async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await seedSampleWorkout(r);
    final chest = await r.categories.create('Shoulders and upper chest');
    final bench = await r.exercises.create(
      name: 'Incline Dumbbell Bench Press With A Long Name',
      categoryId: chest.id,
    );
    final entry = await finished(r, bench, at(2026, 10, 10, 16, 30, 120), [
      const SetData(reps: 12, weightKg: 102.5),
      const SetData(reps: 10, weightKg: 1000),
    ]);
    await seedDraft(r, DateTime(2026, 10, 11, 17));
    final hidden = await r.exercises.create(name: 'Decline Pushup');
    await r.exercises.setHidden(hidden.id, hidden: true);
    final forearm = await r.categories.create('Forearm');
    await r.categories.setHidden(forearm.id, hidden: true);
    // Sprint 3 (T8): a cardio activity with every preset, a long custom
    // field, a session over an hour with large values, and a draft.
    final cardio = await r.exercises.create(
      name: 'Stairmaster With A Very Long Machine Name',
      type: ExerciseType.cardio,
      cardioFields: [
        for (final p in CardioPreset.values) CardioFieldSpec.preset(p),
        const CardioFieldSpec.custom(
          name: 'Floors climbed in this session',
          unit: 'floors/min',
          step: 0.1,
        ),
      ],
    );
    final fields = await r.cardioFields.fields(cardio.id);
    final values = {for (final f in fields) f.id: 9999.0};
    values[fields.firstWhere((f) => f.preset == CardioPreset.distance).id] =
        9999000;
    final cardioEntry = await r.entries.saveCardioDraft(
      exerciseId: cardio.id,
      data: CardioData(durationSeconds: 23 * 3600 + 3599, values: values),
      performedAt: at(2026, 10, 10, 7, 0, 120),
    );
    await r.entries.finishDraft(cardioEntry.entry.id);
    final rower = await r.exercises.create(
      name: 'Rowing machine',
      type: ExerciseType.cardio,
      cardioFields: const [CardioFieldSpec.preset(CardioPreset.distance)],
    );
    await r.entries.saveCardioDraft(
      exerciseId: rower.id,
      data: const CardioData(durationSeconds: 3907),
      performedAt: at(2026, 10, 12, 14, 0, 120),
    );
    return (
      exercise: bench.id,
      entry: entry,
      cardio: cardio.id,
      cardioEntry: cardioEntry.entry.id,
    );
  }

  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      for (final screen in const [
        'Home',
        'Drawer',
        'Exercises',
        'New exercise sheet',
        'Category filter sheet',
        'Settings: Categories',
        'Settings',
        'Hidden items',
        'Exercise',
        'Date and time modal',
        'Editing a set',
        'Edit exercise',
        'Discard changes dialog',
        'New category dialog',
        'Rename category dialog',
        'Edit session',
        'Tools',
        'Statistics',
        'Statistics by category',
        'Streak sheet',
        'Cardio',
        'New cardio activity sheet',
        'Cardio activity',
        'Cardio history',
        'Cardio graph',
        'Edit cardio activity',
        'Custom field sheet',
        'Edit session (cardio)',
      ]) {
        testWidgets('$screen at ${width.toInt()} dp, ${scale}x text', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = Size(width * 3, 780 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final clock = FakeClock(DateTime(2026, 10, 12, 17));
          final r = TestRepos.over(openTestDb(), clock);
          final ids = (await tester.runAsync(() => seed(r)))!;
          if (screen == 'Editing a set') {
            // The set rows, not H1 under Add set (U9).
            await tester.runAsync(r.seeAllHints);
          }
          if (screen == 'Streak sheet') {
            // A two-digit streak: the widest pill (STREAK-10).
            await tester.runAsync(() async {
              final e = await r.exercises.create(name: 'Weekly');
              // The 12 weeks up to today (Mon 12 Oct; DateTime rolls a
              // day below 1 back into September and earlier).
              for (var w = 0; w < 12; w++) {
                await finished(r, e, at(2026, 10, 12 - 7 * w, 8), [
                  const SetData(reps: 5, weightKg: 50),
                ]);
              }
            });
          }
          final route = switch (screen) {
            'Exercises' ||
            'New exercise sheet' ||
            'Category filter sheet' => Routes.exercises,
            'Settings: Categories' => Routes.settingsCategories,
            'Settings' => Routes.settings,
            'Hidden items' => Routes.settingsHidden,
            'Exercise' ||
            'Date and time modal' ||
            'Editing a set' => Routes.exercise(ids.exercise),
            'Edit exercise' ||
            'Discard changes dialog' ||
            'New category dialog' ||
            'Rename category dialog' => Routes.editExercise(ids.exercise),
            'Edit session' => Routes.editEntry(ids.entry),
            'Tools' => Routes.tools,
            'Statistics' || 'Statistics by category' => Routes.toolsStatistics,
            'Cardio' || 'New cardio activity sheet' => Routes.cardio,
            'Cardio activity' ||
            'Cardio history' ||
            'Cardio graph' => Routes.cardioActivity(ids.cardio),
            'Edit cardio activity' ||
            'Custom field sheet' => Routes.editCardio(ids.cardio),
            'Edit session (cardio)' => Routes.editEntry(ids.cardioEntry),
            _ => Routes.home,
          };
          await pumpApp(tester, db: r.db, clock: clock, location: route);
          await settle(tester);
          if (screen == 'Drawer') {
            await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
            await settle(tester);
          }
          if (screen == 'Date and time modal') {
            // Sprint 3 (wireframe 41): fields, Reset and the buttons.
            await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
            await settle(tester);
            await tester.tap(
              find.bySemanticsLabel(Strings.dateChip('12/10/2026')),
            );
            await settle(tester);
            await tester.tap(find.text('10'));
            await tester.tap(find.text('OK'));
            await settle(tester);
            expect(find.text(Strings.resetToNow), findsOneWidget);
          }
          if (screen == 'Editing a set') {
            // Sprint 4 (wireframe 57): Save set N and the 104 dp Cancel.
            await tester.tap(find.text(Strings.addSet));
            await settle(tester);
            final pencil = find.bySemanticsLabel(Strings.editSet(1));
            await tester.ensureVisible(pencil);
            await settle(tester);
            await tester.tap(pencil);
            await settle(tester);
            expect(find.text(Strings.saveSet(1)), findsOneWidget);
            expect(find.text(Strings.cancel), findsOneWidget);
            ProviderScope.containerOf(
              tester.element(find.text(Strings.cancel)),
            ).read(restTimerProvider.notifier).reset();
          }
          if (screen == 'Discard changes dialog') {
            // Sprint 4 (DISC-1).
            await tester.enterText(find.byType(TextField).first, 'Renamed');
            await tester.pump();
            await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
            await settle(tester);
            expect(find.text(Strings.discardChangesTitle), findsOneWidget);
          }
          if (screen == 'New exercise sheet') {
            // Sprint 2: three-option Weight unit control (wireframe 4).
            await tester.tap(find.byTooltip(Strings.newExercise));
            await settle(tester);
            expect(find.text(Strings.fieldWeightUnit), findsOneWidget);
            // Sprint 3 (wireframe 4): the Rename mode of the chips.
            await tester.tap(find.text(Strings.rename));
            await settle(tester);
            expect(find.text(Strings.categoryRenameHint), findsOneWidget);
          }
          if (screen == 'New category dialog') {
            // Sprint 3 (wireframe 50).
            await tester.scrollUntilVisible(
              find.text(Strings.newChip),
              200,
              scrollable: pageList(),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(Strings.newChip));
            await settle(tester);
            expect(find.text(Strings.newCategory), findsWidgets);
          }
          if (screen == 'Rename category dialog') {
            // Sprint 3 (wireframes 26, 51): the Rename mode, then a chip.
            await tester.scrollUntilVisible(
              find.text(Strings.rename),
              200,
              scrollable: pageList(),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(Strings.rename));
            await settle(tester);
            final chip = find.bySemanticsLabel(
              Strings.renameCategoryLabel('Shoulders and upper chest'),
            );
            await tester.ensureVisible(chip);
            await tester.pumpAndSettle();
            await tester.tap(chip);
            await settle(tester);
            expect(find.text(Strings.renameCategory), findsOneWidget);
          }
          if (screen == 'Statistics by category') {
            // Below the screen at large text: scroll it into view first.
            await tester.ensureVisible(
              find.bySemanticsLabel(Strings.rankCategories),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.bySemanticsLabel(Strings.rankCategories));
            await settle(tester);
          }
          if (screen == 'Streak sheet') {
            // Sprint 4 (wireframes 1, 40): the pill opens the sheet.
            await tester.tap(find.text(Strings.streakPill(12)));
            // A perfect streak: its sparkles loop while the sheet is open
            // (ANIM-4), so it never settles; pump past the opening.
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
            expect(find.text(Strings.weeksOf(12, 12)), findsOneWidget);
          }
          if (screen == 'New cardio activity sheet') {
            await tester.tap(find.byType(FloatingActionButton));
            await settle(tester);
            expect(find.text(Strings.newCardioActivity), findsOneWidget);
          }
          if (screen == 'Cardio history' || screen == 'Cardio graph') {
            await tester.tap(
              find.text(
                screen == 'Cardio history'
                    ? Strings.tabHistory
                    : Strings.tabGraph,
              ),
            );
            await settle(tester);
          }
          if (screen == 'Custom field sheet') {
            final pencil = find.bySemanticsLabel(
              Strings.editCustomField('Floors climbed in this session'),
            );
            await tester.ensureVisible(pencil);
            await settle(tester);
            await tester.tap(pencil);
            await settle(tester);
            expect(find.text(Strings.customFieldTitle), findsOneWidget);
          }
          if (screen == 'Category filter sheet') {
            await tester.tap(
              find.bySemanticsLabel(
                Strings.categoryFilterLabel(Strings.categoryFilterAll),
              ),
            );
            await settle(tester);
            expect(find.text(Strings.allExercises), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: screen);
        });
      }

      testWidgets('startup error at ${width.toInt()} dp, ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final app = (await tester.runAsync(() async {
          final dir = await Directory.systemTemp.createTemp('robust');
          final file = File('${dir.path}/bad.sqlite')
            ..writeAsBytesSync(List.filled(4096, 7));
          addTearDown(() => dir.delete(recursive: true));
          return bootstrap(() => AppDatabase(NativeDatabase(file)));
        }))!;
        await tester.pumpWidget(app);
        await tester.pump();
        expect(find.text(Strings.startupErrorTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
