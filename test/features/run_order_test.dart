import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

// The order in a running routine (sprint 9, Z4: FIX-61, ROUT-18 to
// ROUT-22), on "Legs + Core" of the sample data (section 7).

const ab = 'Ab Machine';
const press = 'Horizontal Seated Leg Press';
const landmine = 'Landmine 180';
const booty = 'Booty Booster';
const extension = 'Leg Extension';
const curl = 'Leg Curl';
const calf = 'Standing Calf Raise';
const legsCore = [ab, press, landmine, booty, extension, curl, calf];

typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  FakeClock clock,
  Map<String, String> ids,
  Routine routine,
});

final _start = DateTime(2026, 10, 12, 17);

/// Every exercise has an earlier session of 10 reps, so Add set works at
/// once; the run started at 14:00 UTC, before [_start]. No timer runs.
Future<Env> open(
  WidgetTester tester, {
  Set<String> linked = const {},
  List<String> routine = legsCore,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 9, 19));
  final r = TestRepos.over(openTestDb(), clock);
  final data = (await tester.runAsync(() async {
    await r.settings.setAutoStartRestTimer(false);
    final ids = <String, String>{};
    for (final n in [...legsCore, 'Plank Row']) {
      ids[n] = (await r.exercises.create(name: n)).id;
      final d = await r.entries.addDraftSet(
        exerciseId: ids[n]!,
        set: const SetData(reps: 10, weightKg: 40),
        performedAt: at(2026, 10, 9, 18),
      );
      await r.entries.finishDraft(d.entry.id);
    }
    clock.set(_start);
    final created = await r.routines.create(
      name: 'Legs + Core',
      exerciseIds: [for (final n in routine) ids[n]!],
      linkedNext: {for (final n in linked) ids[n]!},
    );
    await r.runs.start(created.id, at: at(2026, 10, 12, 14));
    return (ids: ids, routine: created);
  }))!;
  final container = await pumpApp(tester, db: r.db, clock: clock);
  container.read(routerProvider).go(Routes.routineRun);
  await settle(tester);
  return (
    r: r,
    container: container,
    clock: clock,
    ids: data.ids,
    routine: data.routine,
  );
}

/// The page's exercises from top to bottom.
List<String> shown(WidgetTester tester, [List<String> names = legsCore]) {
  final at = {
    for (final n in names)
      if (find.text(n).evaluate().isNotEmpty)
        n: tester.getTopLeft(find.text(n)).dy,
  };
  return at.keys.toList()..sort((a, b) => at[a]!.compareTo(at[b]!));
}

/// The exercise under NEXT UP.
String nextUp(WidgetTester tester, [List<String> names = legsCore]) {
  final label = tester
      .getBottomLeft(find.text(Strings.nextUp.toUpperCase()))
      .dy;
  return shown(
    tester,
    names,
  ).firstWhere((n) => tester.getTopLeft(find.text(n)).dy >= label);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Adds a set on the open Log and finishes the exercise, a minute later.
Future<void> logAndFinish(WidgetTester tester, Env env) async {
  env.clock.advance(const Duration(minutes: 1));
  await tapText(tester, Strings.addSet);
  await tapText(tester, Strings.finishExercise);
}

Future<void> backToRun(WidgetTester tester, Env env) async {
  env.container.read(routerProvider).go(Routes.routineRun);
  await settle(tester);
}

void main() {
  testWidgets('the second exercise first: Finish opens the first one, and '
      'the page has the done one on top (FIX-61, board 194)', (tester) async {
    final env = await open(tester);
    await tapText(tester, press);
    expect(find.text(Strings.runPosition('Legs + Core', 2, 7)), findsOneWidget);
    await logAndFinish(tester, env);
    // Ab Machine is open: second on the page, after the done one.
    expect(find.text(ab), findsOneWidget);
    expect(find.text(Strings.runPosition('Legs + Core', 2, 7)), findsOneWidget);
    await backToRun(tester, env);
    expect(shown(tester), [
      press, ab, landmine, booty, extension, curl, calf, //
    ]);
    expect(nextUp(tester), ab);
  });

  testWidgets('board 195: finish order, one skipped at the end, Undo puts '
      'it back in its place', (tester) async {
    final env = await open(tester);
    await tapText(tester, press);
    await logAndFinish(tester, env);
    await logAndFinish(tester, env); // Ab Machine opened by itself
    expect(find.text(landmine), findsOneWidget);
    await backToRun(tester, env);
    await tapText(tester, extension);
    await logAndFinish(tester, env);
    expect(find.text(landmine), findsOneWidget, reason: 'not Leg Curl');
    await backToRun(tester, env);
    await tester.tap(find.bySemanticsLabel(Strings.skipNamed(booty)));
    await settle(tester);
    expect(shown(tester), [
      press, ab, extension, landmine, curl, calf, booty, //
    ]);
    expect(nextUp(tester), landmine);
    await tester.tap(find.bySemanticsLabel(Strings.undoSkipNamed(booty)));
    await settle(tester);
    expect(shown(tester), [
      press, ab, extension, landmine, booty, curl, calf, //
    ]);
  });

  testWidgets('the pencil puts it back among those to do; finished again it '
      'is the last of the done ones (ROUT-20)', (tester) async {
    final env = await open(tester);
    await tapText(tester, press);
    await logAndFinish(tester, env);
    await logAndFinish(tester, env);
    await backToRun(tester, env);
    expect(shown(tester).take(3), [press, ab, landmine]);
    await tester.tap(find.bySemanticsLabel(Strings.reopenNamed(press)));
    await settle(tester);
    await backToRun(tester, env);
    expect(shown(tester).take(3), [ab, press, landmine]);
    expect(nextUp(tester), press);
    await tapText(tester, press);
    env.clock.advance(const Duration(minutes: 1));
    await tapText(tester, Strings.finishExercise);
    expect(find.text(landmine), findsOneWidget);
    await backToRun(tester, env);
    expect(shown(tester).take(3), [ab, press, landmine]);
    expect(nextUp(tester), landmine);
  });

  testWidgets('a draft still to do is what Finish opens (ROUT-18)', (
    tester,
  ) async {
    final env = await open(tester);
    await tapText(tester, ab);
    await tapText(tester, Strings.addSet);
    await backToRun(tester, env);
    await tapText(tester, landmine);
    await logAndFinish(tester, env);
    expect(find.text(ab), findsOneWidget);
    await backToRun(tester, env);
    expect(shown(tester).take(3), [landmine, ab, press]);
    expect(find.text(Strings.inProgressSets(1)), findsOneWidget);
  });

  testWidgets('a swapped exercise has the place of the original; one added '
      'for today is last of those to do', (tester) async {
    final env = await open(tester);
    // One write at a time: the open page reads again after each.
    final items = (await db(tester, env.r.runs.active))!.run.items;
    await db(tester, () => env.r.runs.add(env.ids['Plank Row']!));
    await settle(tester);
    await db(tester, () => env.r.runs.setSkipped(items[5].id, skipped: true));
    await settle(tester);
    const names = [...legsCore, 'Plank Row'];
    expect(shown(tester, names).skip(5), [calf, 'Plank Row', curl]);

    final other = (await db(
      tester,
      () => env.r.exercises.create(name: 'Crunch'),
    )).id;
    await settle(tester);
    await db(tester, () => env.r.runs.swap(items[0].id, other));
    await settle(tester);
    expect(shown(tester, [...names, 'Crunch']).first, 'Crunch');
  });

  group('supersets (ROUT-22)', () {
    testWidgets('a member left unlogged keeps the block among those to do and '
        'opens next (A138)', (tester) async {
      final env = await open(tester, linked: {extension});
      await tapText(tester, press);
      await logAndFinish(tester, env);
      await backToRun(tester, env);
      await tapText(tester, curl); // opens the combined Log on Leg Curl
      env.clock.advance(const Duration(minutes: 1));
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      await tapText(tester, Strings.finishSuperset);
      expect(find.text(ab), findsOneWidget, reason: 'the first to do');
      await backToRun(tester, env);
      expect(shown(tester), [
        press, ab, landmine, booty, extension, curl, calf, //
      ]);

      // One member done and the other skipped: the block is done.
      await tester.tap(find.bySemanticsLabel(Strings.skipNamed(extension)));
      await settle(tester);
      expect(shown(tester), [
        press, extension, curl, ab, landmine, booty, calf, //
      ]);
    });

    testWidgets('Finish superset with nothing before it opens the member '
        'left out', (tester) async {
      final env = await open(
        tester,
        linked: {extension},
        routine: [extension, curl, calf],
      );
      await tapText(tester, curl);
      env.clock.advance(const Duration(minutes: 1));
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      await tapText(tester, Strings.finishSuperset);
      expect(find.text(extension), findsOneWidget);
      expect(find.text(Strings.finishExercise), findsOneWidget);
    });
  });

  group('the saved routine keeps its order (ROUT-21)', () {
    Future<List<String>> stored(WidgetTester tester, Env env) async =>
        (await db(
          tester,
          () => env.r.routines.byId(env.routine.id),
        ))!.exerciseIds;
    List<String> idsOf(Env env, List<String> names) => [
      for (final n in names) env.ids[n]!,
    ];

    testWidgets('a different order alone opens no dialog', (tester) async {
      final env = await open(tester, routine: [ab, press]);
      await tapText(tester, press);
      await logAndFinish(tester, env);
      await logAndFinish(tester, env);
      expect(shown(tester), [press, ab]);
      await tapText(tester, Strings.finishWorkout);
      expect(find.text(Strings.finishAndUpdate), findsNothing);
      expect(find.text(Strings.skip), findsOneWidget, reason: 'the rating');
      expect(await stored(tester, env), idsOf(env, [ab, press]));
    });

    for (final (label, kept) in [
      (Strings.finishAndUpdate, [ab, press]),
      (Strings.finishKeep, [ab, press, landmine]),
    ]) {
      testWidgets('"$label"', (tester) async {
        final env = await open(tester, routine: [ab, press, landmine]);
        await tapText(tester, press);
        await logAndFinish(tester, env);
        await logAndFinish(tester, env);
        await backToRun(tester, env);
        expect(shown(tester), [press, ab, landmine]);
        await tapText(tester, Strings.finishWorkout);
        await tapText(tester, label);
        expect(await stored(tester, env), idsOf(env, kept));
      });
    }
  });

  testWidgets(
    'skipped, logged anyway, reopened: back among the ones to do (ROUT-20)',
    (tester) async {
      useTallView(tester);
      const set = SetData(reps: 8, weightKg: 60);
      final clock = FakeClock(DateTime(2026, 10, 9, 19));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() async {
        await r.seeAllHints();
        await r.settings.setAutoStartRestTimer(false);
        final ids = <String>[];
        for (final n in ['Bench', 'Fly', 'Row']) {
          ids.add((await r.exercises.create(name: n)).id);
          final d = await r.entries.addDraftSet(
            exerciseId: ids.last,
            set: set,
            performedAt: at(2026, 10, 9, 18),
          );
          await r.entries.finishDraft(d.entry.id);
        }
        clock.set(DateTime(2026, 10, 12, 17));
        final routine = await r.routines.create(name: 'Push', exerciseIds: ids);
        await r.runs.start(routine.id, at: at(2026, 10, 12, 14));
      });
      final c = await pumpApp(tester, db: r.db, clock: clock);
      Future<void> run() async {
        c.read(routerProvider).go(Routes.routineRun);
        await settle(tester);
      }

      Future<void> tapF(Finder f) async {
        await tester.tap(f);
        await settle(tester);
      }

      await run();
      await tapF(find.bySemanticsLabel(RegExp('^Skip.*Fly')));
      await tapF(find.text('Fly'));
      await tapF(find.text(Strings.addSet));
      await tapF(find.text(Strings.finishExercise));
      await run();
      await tapF(find.bySemanticsLabel(Strings.reopenNamed('Fly')));
      await run();
      expect(find.bySemanticsLabel(Strings.undoSkipNamed('Fly')), findsNothing);
      expect(
        tester.getTopLeft(find.text('Fly')).dy,
        lessThan(tester.getTopLeft(find.text('Row')).dy),
      );
    },
  );
  testWidgets('a draft logged after a skip is to do again', (tester) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 9, 19));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await r.settings.setAutoStartRestTimer(false);
      final ids = <String>[];
      for (final n in ['Bench', 'Fly']) {
        final e = await r.exercises.create(name: n);
        ids.add(e.id);
        final d = await r.entries.addDraftSet(
          exerciseId: e.id,
          set: const SetData(reps: 10, weightKg: 40),
          performedAt: at(2026, 10, 9, 18),
        );
        await r.entries.finishDraft(d.entry.id);
      }
      clock.set(DateTime(2026, 10, 12, 17));
      final created = await r.routines.create(name: 'Push', exerciseIds: ids);
      await r.runs.start(created.id, at: at(2026, 10, 12, 14));
    });
    final c = await pumpApp(tester, db: r.db, clock: clock);
    Future<void> run() async {
      c.read(routerProvider).go(Routes.routineRun);
      await settle(tester);
    }

    await run();
    await tester.tap(find.bySemanticsLabel(Strings.skipNamed('Bench')));
    await settle(tester);
    await tester.tap(find.text('Bench'));
    await settle(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
    }
    await run();
    expect(
      find.text(Strings.skippedState),
      findsNothing,
    ); // actual: 1, and no 'In progress · 2 sets'
    expect(find.text(Strings.inProgressSets(2)), findsOneWidget);
  });
}
