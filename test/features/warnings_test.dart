import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/warning_line.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Unusual-value warnings on the screens (WARN-1 to WARN-10, boards 114 to
/// 119): never blocking, a line and a relabelled outlined button.
void main() {
  /// [r] over a fresh database at Mon 12 Oct 2026, 17:00, in kg.
  Future<(TestRepos, FakeClock)> repos(WidgetTester tester) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.kg);
      // No rest timer left running after Add anyway.
      await r.settings.setAutoStartRestTimer(false);
      await r.seeAllHints();
    });
    return (r, clock);
  }

  /// [count] finished sessions of [exercise] on the days before 12 Oct.
  Future<List<String>> finished(
    TestRepos r,
    Exercise exercise,
    int count,
    SetData set,
  ) async {
    final ids = <String>[];
    for (var i = 0; i < count; i++) {
      final d = await r.entries.addDraftSet(
        exerciseId: exercise.id,
        set: set,
        performedAt: at(2026, 10, 1 + i, 17),
      );
      await r.entries.finishDraft(d.entry.id);
      ids.add(d.entry.id);
    }
    return ids;
  }

  Future<void> typeInto(WidgetTester tester, Pattern label, String v) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
    // The dialog's field is the last one (the Weight page has notes).
    await tester.enterText(find.byType(TextField).last, v);
    await tester.tap(find.text(Strings.save));
    await settle(tester);
  }

  final weightValue = RegExp(r'^Weight.*Tap to type');
  const weightLine = 'That’s far above your usual 60 kg. Check the weight.';

  testWidgets('Log: 620 kg against 60 kg warns; Add anyway adds; a usual '
      'weight clears it (board 114)', (tester) async {
    final (r, clock) = await repos(tester);
    final bench = (await tester.runAsync(() async {
      final e = await r.exercises.create(name: 'Bench Press');
      await finished(r, e, 3, const SetData(reps: 8, weightKg: 60));
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(bench.id),
    );
    await settle(tester);
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.addSet), findsOneWidget);

    await typeInto(tester, weightValue, '620');
    expect(find.text(weightLine), findsOneWidget);
    expect(find.text(Strings.addAnyway), findsOneWidget);
    expect(find.text(Strings.addSet), findsNothing);

    // Never blocking: the set is added.
    await tester.tap(find.text(Strings.addAnyway));
    await settle(tester);
    final draft = await tester.runAsync(() => r.entries.draftFor(bench.id));
    expect(draft!.setData.single, const SetData(reps: 8, weightKg: 620));

    await typeInto(tester, weightValue, '62.5');
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.addSet), findsOneWidget);
  });

  testWidgets('Log: far below (board 116)', (tester) async {
    final (r, clock) = await repos(tester);
    final bench = (await tester.runAsync(() async {
      final e = await r.exercises.create(name: 'Bench Press');
      await finished(r, e, 3, const SetData(reps: 8, weightKg: 60));
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(bench.id),
    );
    await settle(tester);
    await typeInto(tester, weightValue, '6');
    expect(
      find.text('That’s far below your usual 60 kg. Check the weight.'),
      findsOneWidget,
    );
  });

  testWidgets('Log: fewer than 3 finished sessions never warn', (tester) async {
    final (r, clock) = await repos(tester);
    final bench = (await tester.runAsync(() async {
      final e = await r.exercises.create(name: 'Bench Press');
      await finished(r, e, 2, const SetData(reps: 8, weightKg: 60));
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(bench.id),
    );
    await settle(tester);
    await typeInto(tester, weightValue, '620');
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.addSet), findsOneWidget);
  });

  testWidgets('Log: the reps of a Reps only exercise (board 115)', (
    tester,
  ) async {
    final (r, clock) = await repos(tester);
    final pushUp = (await tester.runAsync(() async {
      final e = await r.exercises.create(
        name: 'Push-Up',
        type: ExerciseType.repsOnly,
      );
      await finished(r, e, 3, const SetData(reps: 12));
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(pushUp.id),
    );
    await settle(tester);
    await typeInto(tester, RegExp(r'^Reps \d+\. Tap'), '80');
    expect(
      find.text('That’s far above your usual 12 reps. Check the reps.'),
      findsOneWidget,
    );
    expect(find.text(Strings.addAnyway), findsOneWidget);
  });

  testWidgets('Log: the unit switch shows the usual weight in lb (WARN-10)', (
    tester,
  ) async {
    final (r, clock) = await repos(tester);
    final bench = (await tester.runAsync(() async {
      final e = await r.exercises.create(name: 'Bench Press');
      await finished(r, e, 3, const SetData(reps: 8, weightKg: 60));
      await r.exercises.setWeightUnit(e.id, WeightUnit.lb);
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(bench.id),
    );
    await settle(tester);
    // 260 lb is 117.9 kg: under 2 x 60 kg, so usual.
    await typeInto(tester, weightValue, '260');
    expect(find.byType(WarningLine), findsNothing);
    await typeInto(tester, weightValue, '300');
    expect(
      find.text('That’s far above your usual 132.3 lb. Check the weight.'),
      findsOneWidget,
    );
  });

  testWidgets('Cardio: checked once at Finish session; Finish anyway '
      'finishes (board 117, WARN-7)', (tester) async {
    final (r, clock) = await repos(tester);
    final run = (await tester.runAsync(() async {
      final e = await r.exercises.create(
        name: 'Running',
        type: ExerciseType.cardio,
      );
      for (var i = 0; i < 3; i++) {
        final d = await r.entries.saveCardioDraft(
          exerciseId: e.id,
          data: const CardioData(durationSeconds: 600),
          performedAt: at(2026, 10, 1 + i, 17),
        );
        await r.entries.finishDraft(d.entry.id);
      }
      return e;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(run.id),
    );
    await settle(tester);
    // 10:00 prefilled; 26:00 is above 2.5 x 10:00. No line while stepping.
    for (var i = 0; i < 16; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseDuration));
      await tester.pump();
    }
    await settle(tester);
    expect(find.text('26:00'), findsOneWidget);
    expect(find.byType(WarningLine), findsNothing);

    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    expect(
      find.text('That’s far above your usual 10 min. Check the duration.'),
      findsOneWidget,
    );
    expect(find.text(Strings.finishAnyway), findsOneWidget);
    expect(
      await tester.runAsync(() => r.entries.draftFor(run.id)),
      isNotNull,
      reason: 'the first tap only warns',
    );

    // Back to a usual total (25:00 is exactly 2.5 x 10:00, not above): the
    // line goes and Finish session returns.
    await tester.tap(find.bySemanticsLabel(Strings.decreaseDuration));
    await settle(tester);
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.finishSession), findsOneWidget);

    // Unusual again: nothing until Finish session is tapped again.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseDuration));
      await tester.pump();
    }
    await settle(tester);
    expect(find.byType(WarningLine), findsNothing);
    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    expect(find.byType(WarningLine), findsOneWidget);
    await tester.tap(find.text(Strings.finishAnyway));
    await settle(tester);
    expect(await tester.runAsync(() => r.entries.draftFor(run.id)), isNull);
  });

  testWidgets('Body weight: Save anyway (board 118, WARN-6)', (tester) async {
    final (r, clock) = await repos(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await r.body.add(
          BodyMeasurementInput(
            measuredAt: at(2026, 10, 1 + i, 8),
            weightKg: 72,
          ),
        );
      }
    });
    await pumpApp(tester, db: r.db, clock: clock, location: Routes.toolsWeight);
    await settle(tester);
    expect(find.text(Strings.saveEntry), findsOneWidget);
    await typeInto(tester, weightValue, '715');
    expect(
      find.text('That’s far above your usual 72 kg. Check the weight.'),
      findsOneWidget,
    );
    expect(find.text(Strings.saveAnyway), findsOneWidget);
    await tester.tap(find.text(Strings.saveAnyway));
    await settle(tester);
    final all = await tester.runAsync(() => r.body.watchAll().first);
    expect(all!.first.weightKg, 715);
  });

  /// Weighted Plank (Time and weight) with 4 sessions of 0:45 × 10 kg.
  Future<(TestRepos, FakeClock, List<String>)> weightedPlank(
    WidgetTester tester,
  ) async {
    final (r, clock) = await repos(tester);
    final ids = (await tester.runAsync(() async {
      final e = await r.exercises.create(
        name: 'Weighted Plank',
        type: ExerciseType.timed,
        useWeight: true,
        timeGoalSeconds: 45,
      );
      return [
        e.id,
        ...await finished(
          r,
          e,
          4,
          const SetData.timed(durationSeconds: 45, weightKg: 10),
        ),
      ];
    }))!;
    return (r, clock, ids);
  }

  testWidgets('Log of a timed exercise: the time and the weight each warn, '
      'the time first, a hold in m:ss (WARN-5)', (tester) async {
    final (r, clock, ids) = await weightedPlank(tester);
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(ids.first),
    );
    await settle(tester);
    await tester.tap(
      find.bySemanticsLabel(Strings.typeValue('${Strings.fieldTime} 0:45')),
    );
    await settle(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(fields.evaluate().length - 2), '9');
    await tester.enterText(fields.last, '00');
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    await typeInto(tester, weightValue, '100');
    final lines = tester
        .widgetList<WarningLine>(find.byType(WarningLine))
        .map((w) => w.message);
    expect(lines, [
      'That’s far above your usual 0:45. Check the duration.',
      'That’s far above your usual 10 kg. Check the weight.',
    ]);
    expect(find.text(Strings.addAnyway), findsOneWidget);
  });

  testWidgets('Edit session of a timed exercise checks the weight too '
      '(WARN-5, WARN-8)', (tester) async {
    final (r, clock, ids) = await weightedPlank(tester);
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.editEntry(ids.last),
    );
    await settle(tester);
    expect(find.byType(WarningLine), findsNothing);
    await tester.enterText(
      find.bySemanticsLabel(Strings.weightForSet(1)),
      '100',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    expect(
      find.text('Set 1 is far above your usual 10 kg. Check the weight.'),
      findsOneWidget,
    );
    expect(find.text(Strings.saveAnyway), findsOneWidget);
  });

  testWidgets('Body fat and other measurements are never checked (WARN-6)', (
    tester,
  ) async {
    final (r, clock) = await repos(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < 4; i++) {
        await r.body.add(
          BodyMeasurementInput(
            measuredAt: at(2026, 10, 1 + i, 8),
            weightKg: 72,
            bodyFatPercent: 15,
          ),
        );
      }
    });
    await pumpApp(tester, db: r.db, clock: clock, location: Routes.toolsWeight);
    await settle(tester);
    await typeInto(tester, RegExp(r'^Body fat.*Tap to type'), '80');
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.saveEntry), findsOneWidget);
    expect(find.text(Strings.saveAnyway), findsNothing);
  });

  testWidgets('Edit session: the first unusual set is named; this session '
      'is left out (board 119, WARN-8)', (tester) async {
    final (r, clock) = await repos(tester);
    final (bench, ids) = (await tester.runAsync(() async {
      final e = await r.exercises.create(name: 'Bench Press');
      final ids = await finished(r, e, 4, const SetData(reps: 8, weightKg: 60));
      return (e, ids);
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.editEntry(ids.last),
    );
    await settle(tester);
    expect(find.text(Strings.saveChanges), findsOneWidget);
    await tester.tap(find.text(Strings.addSetRow));
    await settle(tester);
    await tester.tap(find.text(Strings.addSetRow));
    await settle(tester);
    await tester.enterText(
      find.bySemanticsLabel(Strings.weightForSet(3)),
      '600',
    );
    await settle(tester);
    expect(
      find.text('Set 3 is far above your usual 60 kg. Check the weight.'),
      findsOneWidget,
    );
    expect(find.text(Strings.saveAnyway), findsOneWidget);
    expect(bench.name, 'Bench Press');
  });
}
