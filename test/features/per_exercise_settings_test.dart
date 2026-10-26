import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'log_test.dart' show stopTimer;

/// Phase S5: an exercise's own weight unit (UNIT-10 to UNIT-12, UNIT-6')
/// and rest time (EX-14).
///
/// Settings are in lb. Bench Press uses its own **kg**, with 40 kg sets; in
/// lb that would read 88.2 (FIX-28). Squat follows Settings: 45.359237 kg is 100 lb.
typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  String bench,
  String squat,
  String entry,
});

const kg40 = 40.0;
const lb100 = 45.359237;

Future<Env> open(WidgetTester tester, String Function(Env e) route) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ids = (await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    final bench = await r.exercises.create(
      name: 'Bench Press',
      weightUnit: WeightUnit.kg,
    );
    final squat = await r.exercises.create(name: 'Squat');
    final entry = await finished(r, bench, at(2026, 10, 12, 10, 0, 120), [
      const SetData(reps: 8, weightKg: kg40),
      const SetData(reps: 6, weightKg: kg40),
    ]);
    await finished(r, squat, at(2026, 10, 12, 10, 30, 120), [
      const SetData(reps: 5, weightKg: lb100),
    ]);
    // A draft for the Unfinished sheet.
    await r.entries.addDraftSet(
      exerciseId: bench.id,
      set: const SetData(reps: 3, weightKg: kg40),
      performedAt: at(2026, 10, 12, 16, 0, 120),
    );
    return (bench: bench.id, squat: squat.id, entry: entry);
  }))!;
  late Env env;
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: '/',
  );
  env = (
    r: r,
    container: container,
    bench: ids.bench,
    squat: ids.squat,
    entry: ids.entry,
  );
  container.read(routerProvider).go(route(env));
  await settle(tester);
  return env;
}

/// Bench Press in kg: `40 kg` somewhere, its lb value nowhere.
void expectBenchInKg() {
  expect(find.textContaining('40 kg', skipOffstage: false), findsWidgets);
  expect(find.textContaining('88.2', skipOffstage: false), findsNothing);
}

void main() {
  group('the exercise\'s own unit everywhere (UNIT-11)', () {
    testWidgets('Exercises list: top sets in each exercise\'s unit', (
      tester,
    ) async {
      await open(tester, (_) => Routes.exercises);
      expect(find.text('8 × 40 kg'), findsOneWidget);
      expect(find.text('5 × 100 lb'), findsOneWidget);
    });

    testWidgets('Home: cards in the exercise\'s unit, totals in Settings\' '
        '(UNIT-12)', (tester) async {
      await open(tester, (_) => Routes.home);
      expect(find.text('8 reps × 40 kg'), findsOneWidget);
      expect(find.text('5 reps × 100 lb'), findsOneWidget);
      // 14 × 40 kg + 5 × 100 lb = 560 kg + 500 lb = 1,734.6 lb.
      expect(find.text('1,735'), findsOneWidget);
      expect(find.text(Strings.lifted(WeightUnit.lb)), findsOneWidget);
    });

    testWidgets('Unfinished sheet: the draft in its exercise\'s unit', (
      tester,
    ) async {
      await open(tester, (_) => Routes.home);
      await tester.tap(find.text(Strings.draftBannerTitle('Bench Press')));
      await settle(tester);
      expect(find.text('3 reps × 40 kg'), findsOneWidget);
    });

    testWidgets('Log: steppers, typed input label and set rows', (
      tester,
    ) async {
      final env = await open(tester, (e) => Routes.exercise(e.bench));
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.useKg)),
        isSemantics(isSelected: true),
      );
      expect(find.text('3 reps × 40 kg'), findsOneWidget); // the draft's set
      // + steps 1 in the exercise's unit: 40 → 41 kg.
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
      expect(
        find.bySemanticsLabel(
          Strings.typeValue('${Strings.fieldWeight(WeightUnit.kg)} 41'),
        ),
        findsOneWidget,
      );
      stopTimer(env.container);
    });

    testWidgets('History tab and Graph', (tester) async {
      await open(tester, (e) => Routes.exercise(e.bench));
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text('8 reps × 40 kg'), findsOneWidget);
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      expect(find.text('40 kg'), findsOneWidget); // Best (max weight)
      expectBenchInKg();
    });

    testWidgets('Edit session: fields and column label in kg', (tester) async {
      await open(tester, (e) => Routes.editEntry(e.entry));
      expect(find.textContaining('KG'), findsWidgets);
      final fields = find.byType(EditableText);
      expect(
        tester.widgetList<EditableText>(fields).map((e) => e.controller.text),
        containsAll(['40']),
      );
    });

    testWidgets('History (all)', (tester) async {
      await open(
        tester,
        (_) => Routes.toolsHistoryRange(
          LocalDate(2026, 10, 12),
          LocalDate(2026, 10, 12),
        ),
      );
      expect(find.text('8 reps × 40 kg'), findsOneWidget);
      expect(find.text('5 reps × 100 lb'), findsOneWidget);
    });
  });

  testWidgets('changing units never changes stored kg (UNIT-6\')', (
    tester,
  ) async {
    final env = await open(tester, (_) => Routes.home);
    Future<List<double?>> stored() async => [
      for (final s in await env.r.db.select(env.r.db.workoutSets).get())
        s.weightKg,
    ];
    final before = await db(tester, stored);
    await db(tester, () async {
      await env.r.exercises.setWeightUnit(env.bench, WeightUnit.lb);
      await env.r.exercises.setWeightUnit(env.squat, WeightUnit.kg);
      await env.r.settings.setWeightUnit(WeightUnit.kg);
    });
    await settle(tester);
    expect(find.text('8 reps × 88.2 lb'), findsOneWidget); // now lb
    expect(await db(tester, stored), before);
  });

  group('rest time per exercise (EX-14, TEST_NOTES 3)', () {
    testWidgets('idle minus/plus is stored for the exercise', (tester) async {
      final env = await open(tester, (e) => Routes.exercise(e.squat));
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await settle(tester);
      expect(find.text('02:00'), findsOneWidget);
      final Exercise? squat = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.squat),
      );
      expect(squat?.restSeconds, 120);
      // Leave and come back: the screen reads the stored value again.
      env.container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      env.container.read(routerProvider).go(Routes.exercise(env.squat));
      await settle(tester);
      expect(find.text('02:00'), findsOneWidget);
    });

    testWidgets('Edit exercise: own value, "Use default rest time" goes back '
        'to the Settings default', (tester) async {
      final env = await open(tester, (e) => Routes.editExercise(e.squat));
      expect(find.text(Strings.restDefault), findsOneWidget);
      expect(find.text(Strings.useDefaultRestTime), findsNothing);
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await tester.pump();
      expect(find.text(Strings.restThisExercise), findsOneWidget);
      expect(find.text('02:00'), findsOneWidget);
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      Exercise? squat = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.squat),
      );
      expect(squat?.restSeconds, 120);

      unawaited(
        env.container.read(routerProvider).push(Routes.editExercise(env.squat)),
      );
      await settle(tester);
      await tester.tap(find.text(Strings.useDefaultRestTime));
      await tester.pump();
      expect(find.text(Strings.restDefault), findsOneWidget);
      expect(find.text('01:45'), findsOneWidget);
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      squat = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.squat),
      );
      expect(squat?.restSeconds, isNull);
    });
  });

  group('choosing the unit (UNIT-10)', () {
    testWidgets('Edit exercise saves the unit; close discards it', (
      tester,
    ) async {
      final env = await open(tester, (e) => Routes.editExercise(e.squat));
      expect(
        find.text(Strings.unitFollowSettings(WeightUnit.lb)),
        findsOneWidget,
      );
      await tester.tap(find.text('kg'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      Exercise? squat = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.squat),
      );
      expect(squat?.weightUnit, isNull);

      unawaited(
        env.container.read(routerProvider).push(Routes.editExercise(env.squat)),
      );
      await settle(tester);
      await tester.tap(find.text('kg'));
      await tester.pump();
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      squat = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.squat),
      );
      expect(squat?.weightUnit, WeightUnit.kg);
    });

    testWidgets('Edit exercise: back to following Settings clears the own '
        'unit', (tester) async {
      final env = await open(tester, (e) => Routes.editExercise(e.bench));
      await tester.tap(find.text(Strings.unitFollowSettings(WeightUnit.lb)));
      await tester.pump();
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      final bench = await db<Exercise?>(
        tester,
        () => env.r.exercises.byId(env.bench),
      );
      expect(bench?.weightUnit, isNull);

      env.container.read(routerProvider).go(Routes.exercise(env.bench));
      await settle(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.useLb)),
        isSemantics(isSelected: true),
      );
      expect(find.text('3 reps × 88.2 lb'), findsOneWidget);
    });

    testWidgets('New exercise saves the chosen unit', (tester) async {
      final env = await open(tester, (_) => Routes.exercises);
      await tester.tap(find.byTooltip(Strings.addExercise));
      await settle(tester);
      expect(find.text(Strings.newExerciseUnitHint), findsOneWidget);
      await tester.enterText(find.byType(EditableText).last, 'Leg Press');
      await tester.tap(find.text('lb').last);
      await tester.pump();
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      final all = await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      );
      final legPress = all.singleWhere((s) => s.exercise.name == 'Leg Press');
      expect(legPress.exercise.weightUnit, WeightUnit.lb);
    });
  });
}
