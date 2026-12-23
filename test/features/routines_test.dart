import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/finish_celebration.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/routine_line.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

/// Phase S8: routines and runs end to end (ROUT-1 to ROUT-15).
typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  Map<String, String> ids,
  Routine push,
});

const _set = SetData(reps: 8, weightKg: 40);

/// Exercises Bench, Incline, Fly (Chest), Pushdown (Triceps), Curl
/// (Biceps); routine "Push day" = Bench, Incline, Fly. Auto-start is off,
/// so no rest timer runs.
Future<Env> open(
  WidgetTester tester, {
  String Function(Env e)? route,
  Future<void> Function(TestRepos r, Map<String, String> ids, Routine push)?
  setup,
  DateTime? now,
}) async {
  useTallView(tester);
  final clock = FakeClock(now ?? DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final data = (await tester.runAsync(() async {
    await r.settings.setAutoStartRestTimer(false);
    final chest = await r.categories.create('Chest');
    final triceps = await r.categories.create('Triceps');
    final biceps = await r.categories.create('Biceps');
    final ids = <String, String>{};
    for (final (n, c) in [
      ('Bench', chest),
      ('Incline', chest),
      ('Fly', chest),
      ('Pushdown', triceps),
      ('Curl', biceps),
    ]) {
      ids[n] = (await r.exercises.create(name: n, categoryId: c.id)).id;
    }
    final push = await r.routines.create(
      name: 'Push day',
      exerciseIds: [ids['Bench']!, ids['Incline']!, ids['Fly']!],
    );
    await setup?.call(r, ids, push);
    return (ids: ids, push: push);
  }))!;
  final container = await pumpApp(tester, db: r.db, clock: clock);
  final env = (r: r, container: container, ids: data.ids, push: data.push);
  container.read(routerProvider).go(route?.call(env) ?? Routes.routines);
  await settle(tester);
  return env;
}

Future<void> go(WidgetTester tester, Env env, String location) async {
  env.container.read(routerProvider).go(location);
  await settle(tester);
}

Future<ActiveRun?> active(WidgetTester tester, Env env) =>
    db(tester, env.r.runs.active);

Future<void> startPush(WidgetTester tester) async {
  await tester.tap(
    find.bySemanticsLabel(Strings.startRoutineNamed('Push day')),
  );
  await settle(tester);
}

/// Adds one set on the open Log screen and finishes the exercise.
Future<void> logAndFinish(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
  await tester.tap(find.text(Strings.addSet));
  await settle(tester);
  await tester.tap(find.text(Strings.finishExercise));
  await settle(tester);
}

void main() {
  group('Routines list and editor (31 to 33)', () {
    testWidgets('empty state, then a new routine from the picker', (
      tester,
    ) async {
      final env = await open(
        tester,
        setup: (r, _, push) => r.routines.delete(push.id),
      );
      expect(find.text(Strings.routinesEmptyTitle), findsOneWidget);
      await tester.tap(find.text(Strings.newRoutine));
      await settle(tester);
      await tester.enterText(find.byType(EditableText).first, 'Arms');
      await tester.tap(find.text(Strings.addExercises));
      await settle(tester);
      await tester.tap(find.text('Curl'));
      await tester.tap(find.text('Pushdown'));
      await tester.pump();
      await tester.tap(find.text(Strings.pickCount(2)));
      await settle(tester);
      expect(find.text(Strings.inOrder(2)), findsOneWidget);
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      expect(find.text('Arms'), findsOneWidget);
      expect(find.text(Strings.exerciseCount(2)), findsOneWidget);
      expect(find.text('Curl, Pushdown'), findsOneWidget);
      final all = await db(tester, () => env.r.routines.watchAll().first);
      expect(all.single.exerciseIds, [env.ids['Curl'], env.ids['Pushdown']]);
    });

    testWidgets('the picker leaves out exercises already in the routine', (
      tester,
    ) async {
      await open(tester, route: (e) => Routes.editRoutine(e.push.id));
      await tester.tap(find.text(Strings.addExercises));
      await settle(tester);
      expect(find.text('Curl'), findsOneWidget);
      // Bench is in the list behind the sheet, not in the sheet.
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Bench'),
        ),
        findsNothing,
      );
    });

    testWidgets('a routine needs an exercise and a unique name', (
      tester,
    ) async {
      await open(tester, route: (_) => Routes.newRoutine);
      await tester.enterText(find.byType(EditableText).first, 'Push day');
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      expect(find.text(Strings.routineNeedsExercise), findsOneWidget);
      await tester.tap(find.text(Strings.addExercises));
      await settle(tester);
      await tester.tap(find.text('Curl'));
      await tester.pump();
      await tester.tap(find.text(Strings.pickCount(1)));
      await settle(tester);
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      expect(find.text(Strings.duplicateName(hidden: false)), findsOneWidget);
    });

    testWidgets('remove an exercise and save; delete asks first and keeps '
        'history', (tester) async {
      final env = await open(
        tester,
        route: (e) => Routes.editRoutine(e.push.id),
        setup: (r, ids, _) async {
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 10, 10),
            [_set],
          );
        },
      );
      await tester.tap(find.bySemanticsLabel(Strings.removeNamed('Fly')));
      await tester.pump();
      expect(find.text(Strings.inOrder(2)), findsOneWidget);
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      var push = await db<Routine?>(
        tester,
        () => env.r.routines.byId(env.push.id),
      );
      expect(push!.exerciseIds, [env.ids['Bench'], env.ids['Incline']]);

      await go(tester, env, Routes.editRoutine(env.push.id));
      await tester.tap(find.text(Strings.deleteRoutine));
      await settle(tester);
      expect(find.text(Strings.deleteRoutineTitle('Push day')), findsOneWidget);
      await tester.tap(find.text(Strings.delete));
      await settle(tester);
      push = await db<Routine?>(tester, () => env.r.routines.byId(env.push.id));
      expect(push, isNull);
      expect(find.text(Strings.routinesEmptyTitle), findsOneWidget);
      expect(
        await db(
          tester,
          () => env.r.entries.lastFinishedSets(env.ids['Bench']!),
        ),
        [_set],
      );
    });

    testWidgets('reorder by dragging the handle', (tester) async {
      final env = await open(
        tester,
        route: (e) => Routes.editRoutine(e.push.id),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel(Strings.reorderNamed('Fly'))),
      );
      for (var k = 0; k < 9; k++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      final push = await db<Routine?>(
        tester,
        () => env.r.routines.byId(env.push.id),
      );
      expect(push!.exerciseIds, [
        env.ids['Bench'],
        env.ids['Fly'],
        env.ids['Incline'],
      ]);
    });
  });

  group('Running a routine (34 to 38)', () {
    testWidgets('Start opens the run; Home and the list show it (ROUT-11)', (
      tester,
    ) async {
      final env = await open(tester);
      await startPush(tester);
      expect(find.text(Strings.runProgress(0, 3, 0)), findsOneWidget);
      expect(find.text(Strings.nextUp.toUpperCase()), findsOneWidget);
      await go(tester, env, Routes.home);
      expect(find.text(Strings.routineInProgressTitle), findsOneWidget);
      expect(
        find.text(Strings.routineProgressLine('Push day', 0, 3)),
        findsOneWidget,
      );
      await go(tester, env, Routes.routines);
      expect(find.text(Strings.routineInProgress(0, 3)), findsOneWidget);
      expect(
        find.bySemanticsLabel(Strings.resumeRoutineNamed('Push day')),
        findsOneWidget,
      );
    });

    testWidgets('skip and undo (ROUT-6)', (tester) async {
      await open(tester);
      await startPush(tester);
      await tester.tap(find.bySemanticsLabel(Strings.skipNamed('Bench')));
      await settle(tester);
      expect(find.text(Strings.skippedState), findsOneWidget);
      expect(find.text(Strings.runProgress(0, 3, 1)), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.undoSkipNamed('Bench')));
      await settle(tester);
      expect(find.text(Strings.skippedState), findsNothing);
    });

    testWidgets('swap: same category first, "Instead of" after (ROUT-7)', (
      tester,
    ) async {
      final env = await open(tester);
      await startPush(tester);
      await tester.tap(find.bySemanticsLabel(Strings.swapNamed('Fly')));
      await settle(tester);
      expect(
        find.text(Strings.sameCategory('Chest').toUpperCase()),
        findsNothing,
        reason: 'Bench and Incline are in the run, so no other Chest',
      );
      expect(find.text(Strings.otherExercises.toUpperCase()), findsOneWidget);
      await tester.tap(find.text('Curl'));
      await tester.pump();
      await tester.tap(find.text(Strings.swap));
      await settle(tester);
      expect(find.text(Strings.insteadOf('Fly')), findsOneWidget);
      final run = (await active(tester, env))!.run;
      expect(run.items.last.exerciseId, env.ids['Curl']);
    });

    testWidgets('add an exercise for today (ROUT-8)', (tester) async {
      final env = await open(tester);
      await startPush(tester);
      await tester.tap(find.text(Strings.addForToday));
      await settle(tester);
      await tester.tap(find.text('Pushdown'));
      await tester.pump();
      await tester.tap(find.text(Strings.add));
      await settle(tester);
      expect(find.text('Pushdown'), findsOneWidget);
      expect(find.text(Strings.runProgress(0, 4, 0)), findsOneWidget);
      final run = (await active(tester, env))!.run;
      expect(run.items.last.source, RunItemSource.added);
    });

    testWidgets('Finish exercise goes to the next to do, then the run '
        'screen (D44); the header opens the run (LOG-2 (sprint 5))', (
      tester,
    ) async {
      final env = await open(tester);
      await startPush(tester);
      await tester.tap(find.text('Incline'));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 2, 3)), findsOneWidget);
      // The title block is one button; the name stays its own heading.
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(Strings.runTitleLabel('Push day', 2, 3)),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('Incline')),
        isSemantics(label: 'Incline', isHeader: true),
      );
      // The sprint 2 strip is gone.
      expect(find.textContaining('Next:'), findsNothing);
      // A tap opens the routine overview; nothing becomes done.
      await tester.tap(find.text(Strings.runPosition('Push day', 2, 3)));
      await settle(tester);
      expect(find.text(Strings.runProgress(0, 3, 0)), findsOneWidget);
      expect((await active(tester, env))!.done, isEmpty);
      await tester.tap(find.text('Bench'));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 1, 3)), findsOneWidget);

      await logAndFinish(tester); // Bench done → Incline (next after it)
      expect(find.text(Strings.runPosition('Push day', 2, 3)), findsOneWidget);
      await logAndFinish(tester); // Incline done → Fly
      expect(find.text(Strings.runPosition('Push day', 3, 3)), findsOneWidget);
      await logAndFinish(tester); // all done → the run screen
      expect(find.text(Strings.runProgress(3, 3, 0)), findsOneWidget);
      expect(find.text(Strings.finishWorkout), findsOneWidget);
    });

    testWidgets('the run shows each exercise in its own unit (UNIT-11)', (
      tester,
    ) async {
      await open(
        tester,
        setup: (r, ids, push) async {
          await r.settings.setWeightUnit(WeightUnit.lb);
          await r.exercises.setWeightUnit(ids['Bench']!, WeightUnit.kg);
          // Incline's last session, finished before the run (Done counts
          // entries finished since the start): 45.359237 kg = 100 lb.
          r.clock.set(DateTime.utc(2026, 10, 1, 10));
          await finished(
            r,
            (await r.exercises.byId(ids['Incline']!))!,
            at(2026, 10, 1, 10),
            [const SetData(reps: 5, weightKg: 45.359237)],
          );
          r.clock.set(DateTime(2026, 10, 12, 17));
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 5),
            [_set],
          );
        },
        route: (_) => Routes.routineRun,
      );
      expect(find.text(Strings.doneSummary(1, '8 × 40 kg')), findsOneWidget);
      expect(
        find.text('Chest · ${Strings.lastTop('5 × 100 lb')}'),
        findsOneWidget,
      );
    });

    testWidgets('Finish inside a run resets the timer; the next exercise '
        'opens idle at its own rest time (ROUT-5, TIMER-10, TIMER-11)', (
      tester,
    ) async {
      final env = await open(
        tester,
        setup: (r, ids, _) async {
          await r.settings.setAutoStartRestTimer(true);
          await r.exercises.setRestSeconds(ids['Incline']!, 150);
        },
      );
      await startPush(tester);
      await tester.tap(find.text('Bench'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      expect(find.bySemanticsLabel(Strings.pauseRestTimer), findsOneWidget);
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 2, 3)), findsOneWidget);
      expect(find.text('02:30'), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.startRestTimer), findsOneWidget);
      expect((await active(tester, env))!.done, {env.ids['Bench']});
    });

    testWidgets('outside a run, Finish exercise still goes Home (LOG-6)', (
      tester,
    ) async {
      final env = await open(tester);
      await startPush(tester);
      await go(tester, env, Routes.exercise(env.ids['Bench']!));
      expect(find.text(Strings.runPosition('Push day', 1, 3)), findsNothing);
      await logAndFinish(tester);
      expect(find.text(Strings.routineInProgressTitle), findsOneWidget);
    });

    testWidgets('the Routine screen: a card starts the run there '
        '(ROUT-14, A29)', (tester) async {
      final env = await open(tester, route: (e) => Routes.routine(e.push.id));
      expect(find.text(Strings.routineHint(3)), findsOneWidget);
      expect(find.text('Chest · never logged'), findsNWidgets(3));
      await tester.tap(find.text('Incline'));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 2, 3)), findsOneWidget);
      expect(await active(tester, env), isNotNull);
      // Back from Log lands on the run screen (nothing logged: Discard,
      // ROUT-17).
      await tester.tap(find.bySemanticsLabel(Strings.backToRoutine));
      await settle(tester);
      expect(find.text(Strings.discardWorkout), findsOneWidget);
    });
  });

  group('Reopen a done exercise (sprint 7, RUN-13 to RUN-17)', () {
    testWidgets('a done item shows the pencil, to do items keep Swap and '
        'Skip; the pencil reopens the session with its sets; finishing '
        'again plays the celebration again', (tester) async {
      final env = await open(tester);
      await startPush(tester);
      await tester.tap(find.text('Bench'));
      await settle(tester);
      await logAndFinish(tester); // Bench done → Incline
      final played = env.container.read(finishCelebrationProvider)!.seq;
      await tester.tap(find.text(Strings.runPosition('Push day', 2, 3)));
      await settle(tester);

      // RUN-13: the pencil on the done item, Swap and Skip on the others.
      expect(find.text(Strings.runProgress(1, 3, 0)), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.reopenNamed('Bench')), findsOne);
      expect(find.bySemanticsLabel(Strings.swapNamed('Bench')), findsNothing);
      expect(find.bySemanticsLabel(Strings.skipNamed('Bench')), findsNothing);
      for (final n in ['Incline', 'Fly']) {
        expect(find.bySemanticsLabel(Strings.reopenNamed(n)), findsNothing);
        expect(find.bySemanticsLabel(Strings.swapNamed(n)), findsOne);
        expect(find.bySemanticsLabel(Strings.skipNamed(n)), findsOne);
      }
      final finishedId = (await active(
        tester,
        env,
      ))!.doneEntryIds.values.single;

      // RUN-14: reopen opens the Log on the draft with its set.
      await tester.tap(find.bySemanticsLabel(Strings.reopenNamed('Bench')));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 1, 3)), findsOneWidget);
      expect(find.text(Strings.finishExercise), findsOneWidget);
      final a = (await active(tester, env))!;
      expect(a.done, isEmpty);
      expect(a.draftSets, {env.ids['Bench']: 1});
      final draft = (await db(
        tester,
        () => env.r.entries.draftFor(env.ids['Bench']!),
      ))!;
      expect(draft.entry.id, finishedId);

      // Back on the run screen: in progress, the progress dropped.
      await tester.tap(find.text(Strings.runPosition('Push day', 1, 3)));
      await settle(tester);
      expect(find.text(Strings.runProgress(0, 3, 0)), findsOneWidget);
      expect(find.text(Strings.inProgressSets(1)), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.reopenNamed('Bench')), findsNothing);
      expect(find.text(Strings.finishWorkout), findsOneWidget);

      // RUN-15: add a set, finish again: the animation plays again.
      await tester.tap(find.text('Bench'));
      await settle(tester);
      await logAndFinish(tester);
      expect(
        env.container.read(finishCelebrationProvider)!.seq,
        greaterThan(played),
      );
      final again = (await active(tester, env))!;
      expect(again.done, {env.ids['Bench']});
      expect(again.doneEntryIds[env.ids['Bench']], finishedId);
      expect(again.doneSets[env.ids['Bench']], hasLength(2));
    });

    testWidgets('with a new draft already, the pencil opens it and the '
        'finished session stays (Q78a)', (tester) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 5),
            [_set],
          );
          await r.entries.addDraftSet(
            exerciseId: ids['Bench']!,
            set: _set,
            performedAt: at(2026, 10, 12, 15, 20),
          );
        },
        route: (_) => Routes.routineRun,
      );
      final before = (await active(tester, env))!;
      expect(before.done, {env.ids['Bench']});
      await tester.tap(find.bySemanticsLabel(Strings.reopenNamed('Bench')));
      await settle(tester);
      expect(find.text(Strings.runPosition('Push day', 1, 3)), findsOneWidget);
      final after = (await active(tester, env))!;
      expect(after.done, {env.ids['Bench']});
      expect(after.doneEntryIds, before.doneEntryIds);
    });

    testWidgets('a done cardio activity reopens with its duration', (
      tester,
    ) async {
      late String rower;
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          rower = (await r.exercises.create(
            name: 'Rower',
            type: ExerciseType.cardio,
          )).id;
          final mixed = await r.routines.create(
            name: 'Mixed',
            exerciseIds: [ids['Bench']!, rower],
          );
          await r.runs.start(mixed.id, at: at(2026, 10, 12, 15));
          final d = await r.entries.saveCardioDraft(
            exerciseId: rower,
            data: const CardioData(durationSeconds: 1200),
            performedAt: at(2026, 10, 12, 15, 5),
          );
          await r.entries.finishDraft(d.entry.id);
        },
        route: (_) => Routes.routineRun,
      );
      expect((await active(tester, env))!.done, {rower});
      await tester.tap(find.bySemanticsLabel(Strings.reopenNamed('Rower')));
      await settle(tester);
      expect(find.text(Strings.runPosition('Mixed', 2, 2)), findsOneWidget);
      final a = (await active(tester, env))!;
      expect(a.done, isEmpty);
      expect(a.draftDurations, {rower: 1200});
    });

    testWidgets('after Finish workout there is no run and no pencil '
        '(RUN-17)', (tester) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 5),
            [_set],
          );
          await r.runs.finish(at: at(2026, 10, 12, 15, 30));
        },
        route: (_) => Routes.routineRun,
      );
      expect(await active(tester, env), isNull);
      expect(find.bySemanticsLabel(Strings.reopenNamed('Bench')), findsNothing);
    });
  });

  group('Finish workout (ROUT-9)', () {
    testWidgets('as planned: no dialog, the rating page, then Home', (
      tester,
    ) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          for (final n in ['Bench', 'Incline', 'Fly']) {
            await finished(
              r,
              (await r.exercises.byId(ids[n]!))!,
              at(2026, 10, 12, 15, 5),
              [_set],
            );
          }
        },
        route: (_) => Routes.routineRun,
      );
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      expect(find.text(Strings.finishWorkoutTitle), findsNothing);
      expect(await active(tester, env), isNull);
      await tester.tap(find.text(Strings.skip));
      await settle(tester);
      expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
      expect(find.text(Strings.routineInProgressTitle), findsNothing);
    });

    Future<Env> differing(WidgetTester tester) => open(
      tester,
      setup: (r, ids, push) async {
        final run = await r.runs.start(push.id, at: at(2026, 10, 12, 15));
        await finished(
          r,
          (await r.exercises.byId(ids['Bench']!))!,
          at(2026, 10, 12, 15, 5),
          [_set],
        );
        await r.runs.setSkipped(run.items[1].id, skipped: true);
        await r.runs.swap(run.items[2].id, ids['Curl']!);
        await finished(
          r,
          (await r.exercises.byId(ids['Curl']!))!,
          at(2026, 10, 12, 15, 10),
          [_set],
        );
      },
      route: (_) => Routes.routineRun,
    );

    testWidgets('differs: update replaces the routine', (tester) async {
      final env = await differing(tester);
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      expect(
        find.text(
          Strings.finishWorkoutMessage('Push day', [
            Strings.diffSkipped(1),
            Strings.diffSwapped(1),
          ]),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(Strings.finishAndUpdate));
      await settle(tester);
      final push = await db<Routine?>(
        tester,
        () => env.r.routines.byId(env.push.id),
      );
      expect(push!.exerciseIds, [env.ids['Bench'], env.ids['Curl']]);
      expect(await active(tester, env), isNull);
    });

    testWidgets('differs: keep leaves the routine; Keep training stays', (
      tester,
    ) async {
      final env = await differing(tester);
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      await tester.tap(find.text(Strings.keepTraining));
      await settle(tester);
      expect(await active(tester, env), isNotNull);
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      await tester.tap(find.text(Strings.finishKeep));
      await settle(tester);
      final push = await db<Routine?>(
        tester,
        () => env.r.routines.byId(env.push.id),
      );
      expect(push!.exerciseIds, env.push.exerciseIds);
      expect(await active(tester, env), isNull);
    });

    testWidgets("keep is the primary button, on top (ROUT-9', N18)", (
      tester,
    ) async {
      await differing(tester);
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      AppButton button(String label) => tester.widget<AppButton>(
        find.ancestor(of: find.text(label), matching: find.byType(AppButton)),
      );
      expect(button(Strings.finishKeep).kind, AppButtonKind.primary);
      expect(button(Strings.finishAndUpdate).kind, AppButtonKind.secondary);
      final keep = tester.getRect(find.text(Strings.finishKeep));
      final update = tester.getRect(find.text(Strings.finishAndUpdate));
      final training = tester.getRect(find.text(Strings.keepTraining));
      expect(keep.top, lessThan(update.top));
      expect(update.top, lessThan(training.top));
    });

    testWidgets('nothing done: no update offered', (tester) async {
      // A draft in progress, nothing done: Finish workout (ROUT-17).
      await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await r.entries.addDraftSet(
            exerciseId: ids['Bench']!,
            set: _set,
            performedAt: at(2026, 10, 12, 15),
          );
        },
        route: (_) => Routes.routineRun,
      );
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      expect(find.text(Strings.finishKeep), findsOneWidget);
      expect(find.text(Strings.finishAndUpdate), findsNothing);
      expect(
        tester
            .widget<AppButton>(
              find.ancestor(
                of: find.text(Strings.finishKeep),
                matching: find.byType(AppButton),
              ),
            )
            .kind,
        AppButtonKind.primary,
      );
    });
  });

  group('Discard workout (ROUT-17, wireframe 43)', () {
    Future<Env> fresh(WidgetTester tester) => open(
      tester,
      setup: (r, _, push) => r.runs.start(push.id, at: at(2026, 10, 12, 15)),
      route: (_) => Routes.routineRun,
    );

    testWidgets('a fresh run offers Discard; confirming deletes the run '
        'only and opens Routines', (tester) async {
      final env = await fresh(tester);
      expect(find.text(Strings.finishWorkout), findsNothing);
      expect(find.text(Strings.discardWorkoutNote), findsOneWidget);
      final button = tester.widget<AppButton>(
        find.ancestor(
          of: find.text(Strings.discardWorkout),
          matching: find.byType(AppButton),
        ),
      );
      expect(button.kind, AppButtonKind.dangerConfirm);
      await tester.tap(find.text(Strings.discardWorkout));
      await settle(tester);
      expect(find.text(Strings.discardWorkoutTitle), findsOneWidget);
      expect(find.text(Strings.discardWorkoutMessage), findsOneWidget);
      // Cancel keeps it.
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      expect(await active(tester, env), isNotNull);
      await tester.tap(find.text(Strings.discardWorkout));
      await settle(tester);
      await tester.tap(find.text(Strings.discard));
      await settle(tester);
      expect(await active(tester, env), isNull);
      final push = await db<Routine?>(
        tester,
        () => env.r.routines.byId(env.push.id),
      );
      expect(push!.exerciseIds, env.push.exerciseIds);
      final recorded = await db(
        tester,
        () => env.r.completionsBetween(
          LocalDate(2000, 1, 1),
          LocalDate(2100, 1, 1),
        ),
      );
      expect(recorded, isEmpty);
      // Back on the Routines list: Start again, no "In progress".
      expect(
        find.bySemanticsLabel(Strings.startRoutineNamed('Push day')),
        findsOneWidget,
      );
    });

    testWidgets('a draft in progress turns it into Finish workout', (
      tester,
    ) async {
      final env = await fresh(tester);
      expect(find.text(Strings.discardWorkout), findsOneWidget);
      // Log one set of Bench from the run: a draft in progress.
      await tester.tap(find.text('Bench'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      await go(tester, env, Routes.routineRun);
      expect(find.text(Strings.discardWorkout), findsNothing);
      expect(find.text(Strings.finishWorkout), findsOneWidget);
      // Discarding the draft brings Discard back (watched live).
      final draft = await db(
        tester,
        () => env.r.entries.draftFor(env.ids['Bench']!),
      );
      await db(tester, () => env.r.entries.discardDraft(draft!.entry.id));
      await settle(tester);
      expect(find.text(Strings.discardWorkout), findsOneWidget);
    });

    testWidgets('a cardio draft in progress turns it into Finish workout '
        '(CARDIO-12)', (tester) async {
      late String rower;
      final env = await open(
        tester,
        route: (_) => Routes.routineRun,
        setup: (r, ids, _) async {
          rower = (await r.exercises.create(
            name: 'Rower',
            type: ExerciseType.cardio,
          )).id;
          final mixed = await r.routines.create(
            name: 'Mixed',
            exerciseIds: [ids['Bench']!, rower],
          );
          await r.runs.start(mixed.id, at: at(2026, 10, 12, 15));
        },
      );
      expect(find.text(Strings.discardWorkout), findsOneWidget);
      // A cardio draft has no sets: its duration (at least 1 s) counts.
      await db(
        tester,
        () => env.r.entries.saveCardioDraft(
          exerciseId: rower,
          data: const CardioData(durationSeconds: 1),
          performedAt: at(2026, 10, 12, 16),
        ),
      );
      await settle(tester);
      expect(find.text(Strings.discardWorkout), findsNothing);
      expect(find.text(Strings.finishWorkout), findsOneWidget);
      final run = await active(tester, env);
      expect(run!.draftDurations, {rower: 1});
    });

    testWidgets('a finished exercise turns it into Finish workout', (
      tester,
    ) async {
      final env = await fresh(tester);
      await db(
        tester,
        () async => finished(
          env.r,
          (await env.r.exercises.byId(env.ids['Incline']!))!,
          at(2026, 10, 12, 15),
          [_set],
        ),
      );
      await settle(tester);
      expect(find.text(Strings.discardWorkout), findsNothing);
      expect(find.text(Strings.finishWorkout), findsOneWidget);
    });

    testWidgets('skipping is not progress', (tester) async {
      await fresh(tester);
      await tester.tap(find.bySemanticsLabel(Strings.skipNamed('Fly')));
      await settle(tester);
      expect(find.text(Strings.discardWorkout), findsOneWidget);
    });
  });

  group("Routine completions on Home and the Calendar (ROUT-16, HOME-2', "
      "CAL-4')", () {
    Finder line() => find.bySemanticsLabel(
      RegExp('^${Strings.routineLine}.*Push day\$', dotAll: true),
    );

    testWidgets('finish with a skip: the name as a text line on Home and '
        'the Calendar card; renaming the routine keeps it', (tester) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          final run = await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15),
            [_set],
          );
          await r.runs.setSkipped(run.items[1].id, skipped: true);
        },
        route: (_) => Routes.routineRun,
      );
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      await tester.tap(find.text(Strings.finishKeep));
      await settle(tester);
      // The rating page first (RATE-1); Skip goes Home.
      await tester.tap(find.text(Strings.skip));
      await settle(tester);
      // Home: the routine line, no "DETAILS" (HOME-13).
      expect(find.byType(RoutineLine), findsOneWidget);
      expect(line(), findsOneWidget);
      expect(find.text(Strings.details), findsNothing);
      await db(
        tester,
        () => env.r.routines.update(
          env.push.id,
          name: 'Chest day',
          exerciseIds: env.push.exerciseIds,
        ),
      );
      await go(tester, env, Routes.toolsCalendar);
      expect(line(), findsOneWidget);
      await go(tester, env, Routes.home);
      expect(line(), findsOneWidget);
    });

    testWidgets('a workout outside any routine shows "DETAILS"', (
      tester,
    ) async {
      final env = await open(
        tester,
        setup: (r, ids, _) async => finished(
          r,
          (await r.exercises.byId(ids['Curl']!))!,
          at(2026, 10, 12, 14),
          [_set],
        ),
      );
      await go(tester, env, Routes.home);
      expect(find.text(Strings.details), findsOneWidget);
      expect(find.byType(RoutineLine), findsNothing);
      // The Calendar's card of a day without a routine (CAL-8).
      await go(tester, env, Routes.toolsCalendar);
      expect(
        tester.widget<RoutineLine>(find.byType(RoutineLine)).name,
        Strings.dayExercises,
      );
    });

    testWidgets('the line appears on an open Home when the run finishes', (
      tester,
    ) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15),
            [_set],
          );
        },
        route: (_) => Routes.home,
      );
      expect(find.text(Strings.details), findsOneWidget);
      await db(tester, () => env.r.runs.finish(at: at(2026, 10, 12, 15, 30)));
      await settle(tester);
      expect(find.text(Strings.details), findsNothing);
      expect(line(), findsOneWidget);
    });
  });

  group('Starting with a run active (ROUT-4) and expiry (ROUT-10)', () {
    Future<Env> withArmsRunning(WidgetTester tester) => open(
      tester,
      setup: (r, ids, _) async {
        final arms = await r.routines.create(
          name: 'Arms',
          exerciseIds: [ids['Curl']!],
        );
        await r.runs.start(arms.id, at: at(2026, 10, 12, 15));
      },
    );

    testWidgets('Resume current opens the running one', (tester) async {
      final env = await withArmsRunning(tester);
      await startPush(tester);
      expect(find.text(Strings.runConflictTitle), findsOneWidget);
      await tester.tap(find.text(Strings.resumeCurrent));
      await settle(tester);
      expect(find.text('Curl'), findsOneWidget);
      final run = (await active(tester, env))!;
      expect(run.routineName, 'Arms');
    });

    testWidgets('Finish it and start replaces the run', (tester) async {
      final env = await withArmsRunning(tester);
      await startPush(tester);
      await tester.tap(find.text(Strings.finishAndStart));
      await settle(tester);
      final run = (await active(tester, env))!;
      expect(run.routineName, 'Push day');
      expect(find.text(Strings.runProgress(0, 3, 0)), findsOneWidget);
    });

    testWidgets('a hidden exercise: tagged in the routine, left out of the '
        'run (ROUT-3)', (tester) async {
      final env = await open(
        tester,
        setup: (r, ids, _) => r.exercises.setHidden(ids['Fly']!, hidden: true),
        route: (e) => Routes.routine(e.push.id),
      );
      expect(find.text(Strings.hiddenTag), findsOneWidget);
      await tester.tap(find.byTooltip(Strings.startRoutine));
      await settle(tester);
      expect(find.text(Strings.runProgress(0, 2, 0)), findsOneWidget);
      expect((await active(tester, env))!.run.items, hasLength(2));
    });

    testWidgets('a run idle for 12 hours is gone on launch', (tester) async {
      final env = await open(
        tester,
        now: DateTime.utc(2026, 10, 13, 4),
        setup: (r, _, push) => r.runs.start(push.id, at: at(2026, 10, 12, 15)),
        route: (_) => Routes.home,
      );
      expect(await active(tester, env), isNull);
      expect(find.text(Strings.routineInProgressTitle), findsNothing);
    });

    testWidgets('an expired run with a finished exercise shows its routine '
        'line on Home (RC-1)', (tester) async {
      final env = await open(
        tester,
        now: DateTime.utc(2026, 10, 13, 6),
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15, 0, 120));
          r.clock.set(DateTime.utc(2026, 10, 12, 15, 30));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 30, 120),
            [_set],
          );
          r.clock.set(DateTime.utc(2026, 10, 13, 6));
        },
        route: (_) => Routes.home,
      );
      expect(await active(tester, env), isNull);
      expect(find.text(Strings.routineInProgressTitle), findsNothing);
      final line = tester.widget<RoutineLine>(find.byType(RoutineLine));
      expect(line.name, 'Push day');
      // The Calendar: on the day of the finished exercise (RC-2), not
      // the expiry day.
      await go(tester, env, Routes.toolsCalendar);
      expect(find.byType(RoutineLine), findsNothing);
      await tester.tap(find.bySemanticsLabel('Mon, 12 Oct 2026, workout day'));
      await settle(tester);
      expect(
        tester.widget<RoutineLine>(find.byType(RoutineLine)).name,
        'Push day',
      );
    });
  });

  group("Routine completions, more cases (ROUT-16, HOME-13, CAL-4')", () {
    List<String> lineNames(WidgetTester tester) => [
      for (final w in tester.widgetList<RoutineLine>(find.byType(RoutineLine)))
        w.name,
    ];

    testWidgets('two routines the same day: the Calendar shows a card '
        'each, the earliest first (CAL-7)', (tester) async {
      await open(
        tester,
        setup: (r, ids, push) async {
          // Without a link the finish time decides (RATE-12).
          r.clock.set(DateTime.utc(2026, 10, 12, 8));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 8, 0, 120),
            [_set],
          );
          await r.completions.add(
            routineId: push.id,
            routineName: 'Push day',
            startedAtMillis: at(2026, 10, 12, 7, 30, 120).utcMillis,
            finishedAt: at(2026, 10, 12, 8, 10, 120),
          );
          r.clock.set(DateTime.utc(2026, 10, 12, 14));
          await finished(
            r,
            (await r.exercises.byId(ids['Curl']!))!,
            at(2026, 10, 12, 14, 0, 120),
            [_set],
          );
          await r.completions.add(
            routineId: null,
            routineName: 'Arms',
            startedAtMillis: at(2026, 10, 12, 13, 30, 120).utcMillis,
            finishedAt: at(2026, 10, 12, 14, 10, 120),
          );
        },
        route: (_) => Routes.toolsCalendar,
      );
      expect(find.byType(RoutineLine), findsNWidgets(2));
      expect(lineNames(tester), ['Push day', 'Arms']);
      expect(
        tester.getTopLeft(find.byType(RoutineLine).first).dy,
        lessThan(tester.getTopLeft(find.byType(RoutineLine).last).dy),
      );
    });

    // Sprint 8 (HOME-1 (sprint 8), Y2): the workout holds the run's linked
    // session, so it belongs to the routine whatever the latest finish
    // time; before, HOME-2' matched by time and showed "DETAILS".
    testWidgets('another exercise finished 30 min after the run (same Home '
        'workout): it stands under Other exercises (HOME-16)', (tester) async {
      await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15, 0, 120));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 0, 120),
            [_set],
          );
          expect(
            await r.runs.finish(at: at(2026, 10, 12, 15, 10, 120)),
            isNotNull,
          );
          r.clock.set(DateTime(2026, 10, 12, 17, 40));
          await finished(
            r,
            (await r.exercises.byId(ids['Curl']!))!,
            at(2026, 10, 12, 15, 40, 120),
            [_set],
          );
        },
        route: (_) => Routes.home,
      );
      expect(find.text(Strings.details), findsNothing);
      expect(lineNames(tester), ['Push day', Strings.otherExercises]);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final other = tester.getTopLeft(find.byType(RoutineLine).last).dy;
      expect(top('Bench'), lessThan(other));
      expect(top('Curl'), greaterThan(other));
    });

    testWidgets('routine deleted after finishing: Home keeps the stored '
        'name', (tester) async {
      final env = await open(
        tester,
        setup: (r, ids, push) async {
          await r.runs.start(push.id, at: at(2026, 10, 12, 15, 0, 120));
          await finished(
            r,
            (await r.exercises.byId(ids['Bench']!))!,
            at(2026, 10, 12, 15, 0, 120),
            [_set],
          );
          await r.runs.finish(at: at(2026, 10, 12, 15, 10, 120));
          await r.routines.delete(push.id);
        },
        route: (_) => Routes.home,
      );
      expect(await db(tester, () => env.r.routines.byId(env.push.id)), isNull);
      expect(lineNames(tester), ['Push day']);
      expect(find.text(Strings.details), findsNothing);
    });
  });
}
