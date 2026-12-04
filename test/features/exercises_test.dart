import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/names.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';
import 'package:workoutlog/shared/widgets/app_text_field.dart';
import 'package:workoutlog/shared/widgets/list_search_row.dart';

import '../helpers/categories.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

void main() {
  testWidgets('empty state (16) opens the New exercise sheet', (tester) async {
    await pumpApp(tester, location: Routes.exercises);
    expect(find.text(Strings.exercisesEmptyTitle), findsOneWidget);
    await tester.tap(find.text(Strings.addExercise));
    await tester.pumpAndSettle();
    expect(find.text(Strings.newExercise), findsOneWidget);
    expect(find.text(Strings.newExerciseUnitHint), findsOneWidget);
  });

  testWidgets('create validates the name and saves type and category', (
    tester,
  ) async {
    final container = await pumpApp(tester, location: Routes.exercises);
    final exercises = container.read(exerciseRepositoryProvider);
    final chest = await db(tester, () async {
      final chest = await container
          .read(categoryRepositoryProvider)
          .create('Chest');
      final dips = await exercises.create(name: 'Dips');
      await exercises.setHidden(dips.id, hidden: true);
      return chest;
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.addExercise));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(
      find.text(
        Strings.nameError(NameError.empty, NameRules.exerciseMaxLength),
      ),
      findsOneWidget,
    );

    // A clash with a hidden exercise points to Hidden items (EX-2).
    await tester.enterText(find.byType(TextField), 'dips');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text(Strings.duplicateName(hidden: true)), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Pushups');
    // Count Reps with Use weight off is the old Reps only (TIME-1, TIME-2).
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chest').last);
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();

    expect(find.text(Strings.newExercise), findsNothing);
    expect(find.text('Pushups'), findsOneWidget);
    final created = (await db(
      tester,
      () => exercises.watchSummaries().first,
    )).single.exercise;
    expect(created.name, 'Pushups');
    expect(created.type, ExerciseType.repsOnly);
    expect(created.useWeight, isFalse);
    expect(created.categoryId, chest.id);
  });

  testWidgets('Count Time creates a timed exercise; Use weight stays free '
      '(TIME-1, boards 145, 146)', (tester) async {
    final container = await pumpApp(tester, location: Routes.exercises);
    await tester.tap(find.text(Strings.addExercise));
    await tester.pumpAndSettle();
    expect(inSheet(Strings.useWeight), findsOneWidget);
    expect(inSheet(Strings.countTimeHint), findsNothing);
    await tester.tap(inSheet(Strings.countTime));
    await tester.pumpAndSettle();
    expect(inSheet(Strings.countTimeHint), findsOneWidget);
    expect(inSheet(Strings.timedNamePlaceholder), findsOneWidget);
    // Weight off hides the unit choice.
    expect(inSheet(Strings.fieldWeightUnit), findsOneWidget);
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(inSheet(Strings.fieldWeightUnit), findsNothing);
    await tester.enterText(find.byType(TextField), 'Plank');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    final created = (await db(
      tester,
      () => container.read(exerciseRepositoryProvider).watchSummaries().first,
    )).single.exercise;
    expect(
      (created.type, created.useWeight, created.weightUnit),
      (ExerciseType.timed, false, null),
    );
  });

  testWidgets('rows show meta and top set; search and the filter combine', (
    tester,
  ) async {
    final database = openTestDb();
    final r = TestRepos.over(database, FakeClock(DateTime(2026, 10, 12, 17)));
    await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.lb);
      final abs = await r.categories.create('Abs');
      final back = await r.categories.create('Back');
      final machine = await r.exercises.create(
        name: 'Ab Machine',
        categoryId: abs.id,
      );
      await r.exercises.create(name: 'Batwing Row', categoryId: back.id);
      final d = await r.entries.addDraftSet(
        exerciseId: machine.id,
        set: SetData(
          reps: 12,
          weightKg: UnitConverter.displayToKg(125, WeightUnit.lb),
        ),
        performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 9, 56)),
      );
      await r.entries.finishDraft(d.entry.id);
    });

    await pumpApp(tester, db: database, location: Routes.exercises);
    expect(find.text('Abs · today'), findsOneWidget);
    expect(find.text('12 × 125 lb'), findsOneWidget);
    expect(find.text(Strings.topSet), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'row');
    await tester.pumpAndSettle();
    expect(find.text('Ab Machine'), findsNothing);
    expect(find.text('Batwing Row'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await pickCategory(tester, 'Abs');
    expect(find.text('Ab Machine'), findsOneWidget);
    expect(find.text('Batwing Row'), findsNothing);

    // Search AND category (EX-9').
    await tester.enterText(find.byType(TextField), 'row');
    await tester.pumpAndSettle();
    expect(find.text('Batwing Row'), findsNothing);
    expect(find.text(Strings.exercisesNoMatch), findsOneWidget);
  });

  testWidgets('edit exercise renames, keeps type locked, hides with confirm', (
    tester,
  ) async {
    useTallView(tester);
    final container = await pumpApp(tester, location: Routes.exercises);
    final exercises = container.read(exerciseRepositoryProvider);
    final x = await db(tester, () => exercises.create(name: 'Bench Press'));
    await tester.pumpAndSettle();

    container.read(routerProvider).go(Routes.exercise(x.id));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(Strings.editExercise));
    await tester.pumpAndSettle();
    expect(find.text(Strings.countLockedHint), findsOneWidget);
    expect(
      find.bySemanticsLabel(Strings.countLocked(Strings.countReps)),
      findsOneWidget,
    );
    expect(find.text(Strings.none), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Flat Bench');
    await tester.tap(find.text(Strings.saveChanges));
    await tester.pumpAndSettle();
    expect(find.text('Flat Bench'), findsOneWidget); // detail title

    await tester.tap(find.bySemanticsLabel(Strings.editExercise));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.hideExercise));
    await tester.pumpAndSettle();
    expect(find.text(Strings.hideExerciseTitle('Flat Bench')), findsOneWidget);
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    expect((await db(tester, () => exercises.byId(x.id)))!.hidden, isFalse);

    await tester.tap(find.text(Strings.hideExercise));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.hide));
    await tester.pumpAndSettle();
    // Back on the Exercises list, now empty (EX-5).
    expect(find.text(Strings.exercisesEmptyTitle), findsOneWidget);
    expect((await db(tester, () => exercises.byId(x.id)))!.hidden, isTrue);
  });

  testWidgets('search and the pill share one row (FIX-36a)', (tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    await db(tester, () => r.exercises.create(name: 'Squat'));
    await pumpApp(tester, db: r.db, location: Routes.exercises);
    await settle(tester);
    final search = tester.getRect(find.byType(SearchField));
    final pill = tester.getRect(find.byType(CategoryFilterPill));
    expect(pill.center.dy, closeTo(search.center.dy, 0.5));
    expect(pill.left - search.right, closeTo(10, 0.5));
    expect(pill.right, 390 - 20);
  });

  testWidgets('a long category is cut in the pill, never the search '
      '(FIX-36c)', (tester) async {
    const long = 'Upper back and rear shoulders';
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    await db(tester, () async {
      final c = await r.categories.create(long);
      await r.exercises.create(name: 'Face Pull', categoryId: c.id);
    });
    await pumpApp(tester, db: r.db, location: Routes.exercises);
    await settle(tester);
    await pickCategory(tester, long);
    final search = tester.getRect(find.byType(SearchField));
    expect(search.width, greaterThanOrEqualTo(ListSearchRow.minSearchWidth));
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byType(CategoryFilterPill),
        matching: find.text(long),
      ),
    );
    expect(label.overflow, TextOverflow.ellipsis);
    expect(tester.getRect(find.byType(CategoryFilterPill)).right, 370);
    expect(
      tester.getSemantics(find.byType(CategoryFilterPill)),
      isSemantics(label: Strings.categoryFilterLabel(long)),
    );
  });

  testWidgets('the New exercise sheet offers no Cardio type (CARDIO-1)', (
    tester,
  ) async {
    await pumpApp(tester, location: Routes.exercises);
    await tester.tap(find.text(Strings.addExercise));
    await tester.pumpAndSettle();
    expect(inSheet(Strings.countReps), findsOneWidget);
    expect(inSheet(Strings.countTime), findsOneWidget);
    expect(inSheet('Cardio'), findsNothing);
  });

  group('cardio activities stay out of Exercises (CARDIO-1)', () {
    Future<TestRepos> withRower(
      WidgetTester tester, {
      bool squat = true,
    }) async {
      final r = TestRepos.over(
        openTestDb(),
        FakeClock(DateTime(2026, 10, 12, 17)),
      );
      await db(tester, () async {
        await r.exercises.create(name: 'Rower', type: ExerciseType.cardio);
        if (squat) await r.exercises.create(name: 'Squat');
      });
      return r;
    }

    testWidgets('not in the list nor in the All exercises count', (
      tester,
    ) async {
      final r = await withRower(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('Rower', skipOffstage: false), findsNothing);
      await openCategoryFilter(tester);
      expect(
        find.bySemanticsLabel(
          Strings.categoryFilterRow(Strings.allExercises, 1),
        ),
        findsOneWidget,
      );
    });

    testWidgets('only a cardio activity: Exercises shows its empty state', (
      tester,
    ) async {
      final r = await withRower(tester, squat: false);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      expect(find.text(Strings.exercisesEmptyTitle), findsOneWidget);
      expect(find.text('Rower', skipOffstage: false), findsNothing);
    });

    testWidgets('only a cardio activity: Home offers "Add your first '
        'exercise" (HOME-7)', (tester) async {
      final r = await withRower(tester, squat: false);
      await pumpApp(tester, db: r.db, location: Routes.home);
      await settle(tester);
      expect(find.text(Strings.addFirstExercise), findsOneWidget);
      expect(find.text(Strings.logAnExercise), findsNothing);
    });
  });
}
