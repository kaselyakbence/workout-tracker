import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

// Running items on top of Exercises, Cardio and Routines (sprint 9, Z4:
// LIVE-1 to LIVE-6).

typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  FakeClock clock,
  Map<String, String> ids,
});

const names = ['Bench', 'Curl', 'Fly', 'Plank', 'Squat'];

/// Bench (Chest) finished on Fri 9 Oct, Fly (Chest) on Thu 8, Squat on Wed
/// 7; Curl and Plank (Time) never. Cardio: Rowing never, Treadmill on Fri
/// 9 Oct (40:00). Routines Push, Pull, Legs. Now: Mon 12 Oct, 17:00 UTC.
Future<Env> open(
  WidgetTester tester, {
  String location = Routes.exercises,
  Future<void> Function(Env e)? setup,
}) async {
  useTallView(tester);
  final now = DateTime.utc(2026, 10, 12, 17);
  final clock = FakeClock(now);
  final r = TestRepos.over(openTestDb(), clock);
  final ids = <String, String>{};
  await tester.runAsync(() async {
    await r.settings.setAutoStartRestTimer(false);
    final chest = (await r.categories.create('Chest')).id;
    for (final n in names) {
      ids[n] = (await r.exercises.create(
        name: n,
        type: n == 'Plank' ? ExerciseType.timed : ExerciseType.repsWeight,
        categoryId: n == 'Bench' || n == 'Fly' ? chest : null,
      )).id;
    }
    for (final n in ['Rowing', 'Treadmill']) {
      ids[n] = (await r.exercises.create(
        name: n,
        type: ExerciseType.cardio,
      )).id;
    }
    for (final (n, day) in [('Squat', 7), ('Fly', 8), ('Bench', 9)]) {
      clock.set(DateTime.utc(2026, 10, day, 18));
      await _set(r, ids[n]!, 60);
      await _finish(r, ids[n]!);
    }
    await _cardio(r, ids['Treadmill']!, 2400);
    await _finish(r, ids['Treadmill']!);
    clock.set(now);
    for (final (n, e) in [
      ('Push', 'Bench'),
      ('Pull', 'Curl'),
      ('Legs', 'Squat'),
    ]) {
      ids[n] = (await r.routines.create(name: n, exerciseIds: [ids[e]!])).id;
    }
  });
  final data = (r: r, clock: clock, ids: ids);
  // Set-up steps get the environment without its container.
  final container = ProviderContainer();
  addTearDown(container.dispose);
  if (setup != null) {
    await tester.runAsync(
      () => setup((
        r: data.r,
        container: container,
        clock: data.clock,
        ids: data.ids,
      )),
    );
  }
  clock.set(now);
  final app = await pumpApp(tester, db: r.db, clock: clock, location: location);
  await settle(tester);
  return (r: r, container: app, clock: clock, ids: ids);
}

Future<void> _set(TestRepos r, String id, double kg) => r.entries.addDraftSet(
  exerciseId: id,
  set: SetData(reps: 8, weightKg: kg),
  performedAt: at(2026, 10, 9, 18),
);

Future<void> _cardio(TestRepos r, String id, int seconds) =>
    r.entries.saveCardioDraft(
      exerciseId: id,
      data: CardioData(durationSeconds: seconds),
      performedAt: at(2026, 10, 9, 18),
    );

Future<void> _finish(TestRepos r, String id) async =>
    r.entries.finishDraft((await r.entries.draftFor(id))!.entry.id);

/// [of] from top to bottom, those on screen.
List<String> shown(WidgetTester tester, List<String> of) {
  final at = {
    for (final n in of)
      if (find.text(n).evaluate().isNotEmpty)
        n: tester.getTopLeft(find.text(n)).dy,
  };
  return at.keys.toList()..sort((a, b) => at[a]!.compareTo(at[b]!));
}

void main() {
  group('Exercises', () {
    const usual = ['Bench', 'Fly', 'Squat', 'Curl', 'Plank'];

    testWidgets('a draft moves up when it starts and back when it is '
        'discarded or finished, live', (tester) async {
      final env = await open(tester);
      expect(shown(tester, names), usual);
      await db(tester, () => _set(env.r, env.ids['Squat']!, 80));
      await settle(tester);
      expect(shown(tester, names), ['Squat', 'Bench', 'Fly', 'Curl', 'Plank']);
      expect(find.text(Strings.inProgressSets(1)), findsOneWidget);
      // LIVE-4: the top set of the last finished session stays.
      expect(find.textContaining('80'), findsNothing);
      expect(find.text(Strings.topSet), findsNWidgets(3));

      env.clock.advance(const Duration(minutes: 1));
      await db(tester, () => _set(env.r, env.ids['Curl']!, 20));
      await settle(tester);
      expect(shown(tester, names).take(2), ['Curl', 'Squat']);

      await db(tester, () async {
        final d = await env.r.entries.draftFor(env.ids['Curl']!);
        await env.r.entries.discardDraft(d!.entry.id);
      });
      await settle(tester);
      expect(shown(tester, names).take(2), ['Squat', 'Bench']);

      await db(tester, () => _finish(env.r, env.ids['Squat']!));
      await settle(tester);
      expect(find.textContaining(Strings.inProgress), findsNothing);
    });

    testWidgets('opening an exercise is not enough (LIVE-1)', (tester) async {
      final env = await open(tester);
      env.container
          .read(routerProvider)
          .push(Routes.exercise(env.ids['Squat']!))
          .ignore();
      await settle(tester);
      env.container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      expect(shown(tester, names), usual);
    });

    testWidgets('started yesterday: the day follows (LIVE-3)', (tester) async {
      await open(
        tester,
        setup: (e) async {
          e.clock.set(DateTime.utc(2026, 10, 11, 18));
          await _set(e.r, e.ids['Curl']!, 20);
          await _set(e.r, e.ids['Curl']!, 20);
        },
      );
      expect(shown(tester, names).first, 'Curl');
      expect(
        find.text(
          Strings.inProgressSince(Strings.inProgressSets(2), 'yesterday'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('started today and left open: "yesterday" the next day, back '
        'in its place once it expires (A154)', (tester) async {
      final env = await open(tester);
      await db(tester, () => _set(env.r, env.ids['Curl']!, 20));
      await settle(tester);
      expect(find.text(Strings.inProgressSets(1)), findsOneWidget);
      env.clock.advance(const Duration(days: 1));
      env.container.read(resumeCountProvider.notifier).bump();
      await settle(tester);
      expect(
        find.text(
          Strings.inProgressSince(Strings.inProgressSets(1), 'yesterday'),
        ),
        findsOneWidget,
      );
      env.clock.advance(const Duration(days: 2));
      env.container.read(resumeCountProvider.notifier).bump();
      await settle(tester);
      expect(shown(tester, names), usual);
    });

    testWidgets('an expired draft does not count', (tester) async {
      final env = await open(tester);
      await db(tester, () async {
        env.clock.set(DateTime.utc(2026, 10, 9, 10));
        await _set(env.r, env.ids['Curl']!, 20);
        env.clock.set(DateTime.utc(2026, 10, 12, 17));
      });
      await settle(tester);
      expect(shown(tester, names), usual);
    });

    testWidgets('a stopwatch before its first set: "In progress" until it is '
        'discarded', (tester) async {
      final env = await open(tester);
      unawaited(
        env.container
            .read(holdProvider.notifier)
            .start(exerciseId: env.ids['Plank']!, goalSeconds: 0, setNumber: 1),
      );
      await settle(tester);
      expect(shown(tester, names).first, 'Plank');
      expect(find.text(Strings.inProgress), findsOneWidget);
      env.container.read(holdProvider.notifier).discard();
      await settle(tester);
      expect(shown(tester, names), usual);
    });

    testWidgets('search and the category filter still apply (LIVE-5)', (
      tester,
    ) async {
      await open(
        tester,
        setup: (e) async {
          await _set(e.r, e.ids['Squat']!, 80);
          await _set(e.r, e.ids['Fly']!, 20);
        },
      );
      expect(shown(tester, names).take(2).toSet(), {'Squat', 'Fly'});
      await tester.enterText(find.byType(TextField), 'b');
      await settle(tester);
      expect(shown(tester, names), ['Bench']);
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      await tester.tap(find.text(Strings.categoryFilterAll));
      await settle(tester);
      await tester.tap(find.text('Chest').last);
      await settle(tester);
      expect(shown(tester, names), ['Fly', 'Bench']);
    });

    testWidgets('a hidden exercise in progress stays hidden (EX-5)', (
      tester,
    ) async {
      await open(
        tester,
        setup: (e) async {
          await _set(e.r, e.ids['Curl']!, 20);
          await e.r.exercises.setHidden(e.ids['Curl']!, hidden: true);
        },
      );
      expect(shown(tester, names), ['Bench', 'Fly', 'Squat', 'Plank']);
    });

    testWidgets('the add-to-routine picker keeps its order (LIVE-6)', (
      tester,
    ) async {
      final env = await open(
        tester,
        location: Routes.newRoutine,
        setup: (e) => _set(e.r, e.ids['Squat']!, 80),
      );
      expect(env.ids, isNotEmpty);
      await tester.tap(find.text(Strings.addExercises));
      await settle(tester);
      expect(shown(tester, ['Bench', 'Fly', 'Squat']), [
        'Bench',
        'Fly',
        'Squat',
      ]);
      expect(find.textContaining(Strings.inProgress), findsNothing);
    });
  });

  testWidgets('Cardio: the unfinished session on top with its time so far; '
      'the last duration stays', (tester) async {
    final env = await open(tester, location: Routes.cardio);
    expect(shown(tester, ['Treadmill', 'Rowing']), ['Treadmill', 'Rowing']);
    await db(tester, () => _cardio(env.r, env.ids['Rowing']!, 750));
    await settle(tester);
    expect(shown(tester, ['Treadmill', 'Rowing']), ['Rowing', 'Treadmill']);
    expect(find.text(Strings.inProgressDuration('12:30')), findsOneWidget);
    await db(tester, () => _cardio(env.r, env.ids['Treadmill']!, 60));
    await settle(tester);
    expect(find.text(Strings.inProgressDuration('01:00')), findsOneWidget);
    expect(find.text('40:00'), findsOneWidget);
    await db(tester, () => _finish(env.r, env.ids['Rowing']!));
    await settle(tester);
    expect(find.text(Strings.inProgressDuration('12:30')), findsNothing);
  });

  testWidgets('Routines: the active one first, back after the workout', (
    tester,
  ) async {
    final env = await open(tester, location: Routes.routines);
    const all = ['Push', 'Pull', 'Legs'];
    expect(shown(tester, all), all);
    await db(
      tester,
      () => env.r.runs.start(env.ids['Pull']!, at: at(2026, 10, 12, 16)),
    );
    await settle(tester);
    expect(shown(tester, all), ['Pull', 'Push', 'Legs']);
    expect(find.text(Strings.routineInProgress(0, 1)), findsOneWidget);
    await db(tester, env.r.runs.discard);
    await settle(tester);
    expect(shown(tester, all), all);
  });
}
