import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/number_input.dart';
import 'package:workoutlog/shared/widgets/set_number_field.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

double lb(double v) => UnitConverter.displayToKg(v, WeightUnit.lb);

/// Logs and finishes an entry of [exercise] at [when] with [sets].
Future<String> finished(
  TestRepos r,
  Exercise exercise,
  ZonedInstant when,
  List<SetData> sets,
) async {
  late EntryDetail draft;
  for (final s in sets) {
    draft = await r.entries.addDraftSet(
      exerciseId: exercise.id,
      set: s,
      performedAt: when,
    );
  }
  await r.entries.finishDraft(draft.entry.id);
  return draft.entry.id;
}

typedef Env = ({TestRepos r, Exercise bench, String nov, String jun});

/// Bench Press with two finished sessions (the wireframe 8 data, trimmed):
/// Fri 21 Nov 2025 11:56 (8, 8, 6 × 88 lb) and Mon 30 Jun 2025 19:26
/// (10 × 99, 10 × 88).
Future<Env> openHistory(
  WidgetTester tester, {
  WeightUnit unit = WeightUnit.lb,
  String? location,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final env = (await tester.runAsync(() async {
    await r.settings.setWeightUnit(unit);
    final bench = await r.exercises.create(name: 'Bench Press');
    final jun = await finished(r, bench, at(2025, 6, 30, 17, 26, 120), [
      SetData(reps: 10, weightKg: lb(99)),
      SetData(reps: 10, weightKg: lb(88)),
    ]);
    final nov = await finished(r, bench, at(2025, 11, 21, 10, 56, 60), [
      SetData(reps: 8, weightKg: lb(88)),
      SetData(reps: 8, weightKg: lb(88)),
      SetData(reps: 6, weightKg: lb(88)),
    ]);
    return (r: r, bench: bench, nov: nov, jun: jun);
  }))!;
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: location ?? Routes.exercise(env.bench.id),
  );
  await settle(tester);
  if (location == null) {
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
  }
  return env;
}

Future<void> openEdit(WidgetTester tester, {int card = 0}) async {
  await tester.tap(find.bySemanticsLabel(Strings.editSession).at(card));
  await settle(tester);
  expect(find.text(Strings.titleEditSession), findsOneWidget);
}

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is SetNumberField && w.semanticLabel == label,
  ),
  matching: find.byType(EditableText),
);

Future<List<SetData>> storedSets(WidgetTester tester, TestRepos r, String id) =>
    db(tester, () async => (await r.entries.byId(id))!.setData);

void main() {
  group('History tab (8, 19)', () {
    testWidgets('empty: "No history yet"; Log a set opens the Log tab', (
      tester,
    ) async {
      useTallView(tester);
      final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
      final ex = await db(
        tester,
        () => r.exercises.create(name: 'Incline Dumbbell Press'),
      );
      await pumpApp(tester, db: r.db, location: Routes.exercise(ex.id));
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text(Strings.historyEmptyTitle), findsOneWidget);
      expect(find.text(Strings.historyEmptyBody), findsOneWidget);
      await tester.tap(find.text(Strings.logASet));
      await settle(tester);
      expect(find.text(Strings.addSet), findsOneWidget);
    });

    testWidgets('cards newest first with date, time, summary and sets', (
      tester,
    ) async {
      await openHistory(tester);
      final nov = find.text('Fri, 21 Nov 2025');
      final jun = find.text('Mon, 30 Jun 2025');
      expect(nov, findsOneWidget);
      expect(jun, findsOneWidget);
      expect(tester.getTopLeft(nov).dy, lessThan(tester.getTopLeft(jun).dy));
      // Times read in each entry's stored offset (TIME-2).
      expect(find.text('11:56'), findsOneWidget);
      expect(find.text('19:26'), findsOneWidget);
      expect(find.text('3 sets · 22 reps'), findsOneWidget);
      expect(find.text('2 sets · 20 reps'), findsOneWidget);
      expect(find.text('8 reps × 88 lb'), findsNWidgets(2));
      expect(find.text('6 reps × 88 lb'), findsOneWidget);
      expect(find.text('10 reps × 99 lb'), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.editSession), findsNWidgets(2));
    });
  });

  group('Edit session (25)', () {
    testWidgets('shows the session; saving edits updates History and the '
        'Exercises list', (tester) async {
      final env = await openHistory(tester);
      await openEdit(tester);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('21/11/2025'), findsOneWidget);
      expect(find.text('11:56'), findsOneWidget);
      expect(find.text(Strings.columnWeight(WeightUnit.lb)), findsOneWidget);
      expect(field(Strings.repsForSet(3)), findsOneWidget);

      await tester.enterText(field(Strings.repsForSet(1)), '12');
      await tester.enterText(field(Strings.weightForSet(1)), '100');
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);

      expect(find.text(Strings.titleEditSession), findsNothing);
      expect(find.text('12 reps × 100 lb'), findsOneWidget);
      expect(find.text('3 sets · 26 reps'), findsOneWidget);
      final sets = await storedSets(tester, env.r, env.nov);
      expect(sets.first.weightKg, lb(100));
      // Untouched rows keep their exact stored kg.
      expect(sets[1].weightKg, lb(88));

      // The Exercises list's top set follows the edit (Phase 4 task 4).
      final summary = await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      );
      expect(summary.single.topSet, SetData(reps: 12, weightKg: lb(100)));
    });

    testWidgets('remove a set (X), add a set (copies the last row), save', (
      tester,
    ) async {
      final env = await openHistory(tester);
      await openEdit(tester);
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(1)));
      await tester.pump();
      expect(field(Strings.repsForSet(3)), findsNothing);
      await tester.tap(find.text(Strings.addSetRow));
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(field(Strings.repsForSet(3)))
            .controller
            .text,
        '6',
      );
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      final sets = await storedSets(tester, env.r, env.nov);
      expect(sets.map((s) => s.reps), [8, 6, 6]);
    });

    testWidgets('invalid values show inline errors and nothing is saved', (
      tester,
    ) async {
      final env = await openHistory(tester);
      await openEdit(tester);
      await tester.enterText(field(Strings.repsForSet(2)), '0');
      await tester.enterText(field(Strings.weightForSet(3)), '1.234');
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsOneWidget);
      expect(find.text(Strings.needOneRep), findsOneWidget);
      expect(
        find.text(Strings.numberError(NumberInputError.tooManyDecimals)),
        findsOneWidget,
      );
      expect((await storedSets(tester, env.r, env.nov)).map((s) => s.reps), [
        8,
        8,
        6,
      ]);
      // Correcting a row clears its error.
      await tester.enterText(field(Strings.repsForSet(2)), '7');
      await tester.pump();
      expect(find.text(Strings.needOneRep), findsNothing);
    });

    testWidgets('a session without sets cannot be saved (HIST-3)', (
      tester,
    ) async {
      final env = await openHistory(tester);
      await openEdit(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.bySemanticsLabel(Strings.deleteSet(1)));
        await tester.pump();
      }
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      expect(find.text(Strings.sessionNeedsSet), findsOneWidget);
      expect(await storedSets(tester, env.r, env.nov), hasLength(3));
    });

    testWidgets('delete asks first, then removes the session (HIST-4)', (
      tester,
    ) async {
      final env = await openHistory(tester);
      await openEdit(tester);
      await tester.tap(find.text(Strings.deleteSession));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteSessionTitle), findsOneWidget);
      expect(
        find.text(
          'This permanently removes Bench Press from Fri, 21 Nov 2025, '
          "including its 3 sets. This can't be undone.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      expect(await db(tester, () => env.r.entries.byId(env.nov)), isNotNull);

      await tester.tap(find.text(Strings.deleteSession));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.delete));
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsNothing);
      expect(await db(tester, () => env.r.entries.byId(env.nov)), isNull);
      expect(find.text('Fri, 21 Nov 2025'), findsNothing);
      expect(find.text('Mon, 30 Jun 2025'), findsOneWidget);
      // The Exercises list now shows the older session's top set.
      final summary = await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      );
      expect(summary.single.topSet, SetData(reps: 10, weightKg: lb(99)));
    });

    testWidgets('close: asks only with unsaved changes (HIST-5)', (
      tester,
    ) async {
      final env = await openHistory(tester);
      // No changes: closes straight away.
      await openEdit(tester);
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsNothing);

      await openEdit(tester);
      await tester.enterText(field(Strings.repsForSet(1)), '9');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await tester.pumpAndSettle();
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.keepEditing));
      await tester.pumpAndSettle();
      expect(find.text(Strings.titleEditSession), findsOneWidget);

      // System back asks too; Discard leaves without saving.
      final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
      await nav.maybePop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.discard));
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsNothing);
      expect(
        (await storedSets(tester, env.r, env.nov)).first.reps,
        8,
        reason: 'discarded',
      );
    });

    testWidgets('saving untouched weights keeps kg exact in the other unit '
        '(UNIT-6)', (tester) async {
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      final id = (await tester.runAsync(() async {
        await r.settings.setWeightUnit(WeightUnit.lb);
        final ex = await r.exercises.create(name: 'Row');
        return finished(r, ex, at(2026, 10, 1, 8), const [
          SetData(reps: 8, weightKg: 40),
        ]);
      }))!;
      await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        location: Routes.editEntry(id),
      );
      await settle(tester);
      expect(
        tester
            .widget<EditableText>(field(Strings.weightForSet(1)))
            .controller
            .text,
        '88.18',
      );
      await tester.enterText(field(Strings.repsForSet(1)), '9');
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      final s = (await storedSets(tester, r, id)).single;
      expect((s.reps, s.weightKg), (9, 40));
    });

    testWidgets('reps-only sessions have no weight column', (tester) async {
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      final id = (await tester.runAsync(() async {
        final ex = await r.exercises.create(
          name: 'Pull-up',
          type: ExerciseType.repsOnly,
        );
        return finished(r, ex, at(2026, 10, 1, 8), const [SetData(reps: 12)]);
      }))!;
      await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        location: Routes.editEntry(id),
      );
      await settle(tester);
      expect(field(Strings.repsForSet(1)), findsOneWidget);
      expect(field(Strings.weightForSet(1)), findsNothing);
      expect(find.text(Strings.columnWeight(WeightUnit.kg)), findsNothing);
    });
  });
}
