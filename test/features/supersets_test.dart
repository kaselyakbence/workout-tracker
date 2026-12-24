import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/routines/superset_log_screen.dart';
import 'package:workoutlog/features/routines/superset_widgets.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Phase Y7: supersets in routines (SSET-1 to SSET-9).
typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  FakeClock clock,
  Map<String, String> ids,
  Routine routine,
});

final _now = DateTime(2026, 10, 12, 17);

/// Bench (rest 1:30), Pull (rest 2:00), Press, Raise, Squat, Treadmill
/// (cardio) and Plank (Time, goal 1:00); routine "Upper" = Bench, Pull, Press with [linked].
Future<Env> open(
  WidgetTester tester, {
  required String Function(Env e) route,
  Set<String> linked = const {'Bench'},
  List<String> routine = const ['Bench', 'Pull', 'Press'],
  bool startRun = false,
  bool autoStart = true,
}) async {
  useTallView(tester);
  final clock = FakeClock(_now);
  final r = TestRepos.over(openTestDb(), clock);
  final data = (await tester.runAsync(() async {
    await r.settings.setAutoStartRestTimer(autoStart);
    final ids = <String, String>{};
    for (final n in ['Bench', 'Pull', 'Press', 'Raise', 'Squat']) {
      ids[n] = (await r.exercises.create(
        name: n,
        type: n == 'Pull' ? ExerciseType.repsOnly : ExerciseType.repsWeight,
      )).id;
    }
    ids['Treadmill'] = (await r.exercises.create(
      name: 'Treadmill',
      type: ExerciseType.cardio,
    )).id;
    ids['Plank'] = (await r.exercises.create(
      name: 'Plank',
      type: ExerciseType.timed,
      timeGoalSeconds: 60,
    )).id;
    // An earlier session each, so the steppers open on 8 reps.
    clock.set(DateTime(2026, 10, 9, 19));
    for (final (n, set) in [
      ('Bench', const SetData(reps: 8, weightKg: 60)),
      ('Pull', const SetData(reps: 8)),
    ]) {
      final d = await r.entries.addDraftSet(
        exerciseId: ids[n]!,
        set: set,
        performedAt: at(2026, 10, 9, 18),
      );
      await r.entries.finishDraft(d.entry.id);
    }
    clock.set(_now);
    await r.exercises.setRestSeconds(ids['Bench']!, 90);
    await r.exercises.setRestSeconds(ids['Pull']!, 120);
    final upper = await r.routines.create(
      name: 'Upper',
      exerciseIds: [for (final n in routine) ids[n]!],
      linkedNext: {for (final n in linked) ids[n]!},
    );
    if (startRun) {
      await r.runs.start(upper.id, at: at(2026, 10, 12, 14));
    }
    return (ids: ids, routine: upper);
  }))!;
  final container = await pumpApp(tester, db: r.db, clock: clock);
  final env = (
    r: r,
    container: container,
    clock: clock,
    ids: data.ids,
    routine: data.routine,
  );
  container.read(routerProvider).go(route(env));
  await settle(tester);
  return env;
}

Finder link(String a, String b, {required bool linked}) =>
    find.bySemanticsLabel(Strings.linkBetween(a, b, linked: linked));

void main() {
  group('Edit routine links (SSET-1, SSET-2)', () {
    testWidgets('link and unlink neighbours, then save', (tester) async {
      final env = await open(
        tester,
        linked: const {},
        route: (e) => Routes.editRoutine(e.routine.id),
      );
      expect(link('Bench', 'Pull', linked: false), findsOneWidget);
      expect(find.text(Strings.supersetLabel.toUpperCase()), findsNothing);
      await tester.tap(link('Pull', 'Press', linked: false));
      await settle(tester);
      expect(link('Pull', 'Press', linked: true), findsOneWidget);
      expect(find.text(Strings.supersetLabel.toUpperCase()), findsOneWidget);
      await tester.tap(link('Bench', 'Pull', linked: false));
      await tester.tap(link('Pull', 'Press', linked: true));
      await settle(tester);
      expect(link('Bench', 'Pull', linked: true), findsOneWidget);
      expect(link('Pull', 'Press', linked: false), findsOneWidget);
      await tester.tap(find.text(Strings.saveRoutine));
      await settle(tester);
      final saved = await db(tester, () => env.r.routines.byId(env.routine.id));
      expect(saved!.linkedNext, {env.ids['Bench']});
    });

    testWidgets('a fifth member is disabled; cardio has no link', (
      tester,
    ) async {
      final env = await open(
        tester,
        routine: const [
          'Bench',
          'Pull',
          'Press',
          'Raise',
          'Squat',
          'Treadmill',
        ],
        linked: const {'Bench', 'Pull', 'Press'},
        route: (e) => Routes.editRoutine(e.routine.id),
      );
      final fifth = link('Raise', 'Squat', linked: false);
      expect(fifth, findsOneWidget);
      expect(
        tester.getSemantics(fifth),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(fifth, warnIfMissed: false);
      await settle(tester);
      expect(link('Raise', 'Squat', linked: true), findsNothing);
      expect(link('Squat', 'Treadmill', linked: false), findsNothing);
      expect(env.ids, isNotEmpty);
    });
  });

  group('Run and combined Log (SSET-3 to SSET-7)', () {
    testWidgets('the group is one block; a tap opens the combined Log', (
      tester,
    ) async {
      await open(tester, startRun: true, route: (_) => Routes.routineRun);
      expect(find.text(Strings.supersetNextUp.toUpperCase()), findsOneWidget);
      // Each member keeps its own Swap and Skip.
      expect(find.bySemanticsLabel(Strings.skipNamed('Bench')), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.skipNamed('Pull')), findsOneWidget);
      await tester.tap(find.text('Pull'));
      await settle(tester);
      expect(find.byType(SupersetLogScreen), findsOneWidget);
      expect(find.text(Strings.supersetRound(1)), findsOneWidget);
      expect(find.text(Strings.restStartsAfter('Pull')), findsOneWidget);
    });

    testWidgets('Add set moves on; the rest starts after the last member '
        'with the longest rest; Finish superset finishes both', (tester) async {
      final env = await open(
        tester,
        startRun: true,
        route: (e) => Routes.supersetLog([e.ids['Bench']!, e.ids['Pull']!]),
      );
      RestTimerState timer() => env.container.read(restTimerProvider);
      final now = _now.millisecondsSinceEpoch;
      // Bench first (the first to do); Add set moves to Pull, no rest.
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      expect(timer().isTicking(now), isFalse);
      expect(find.text(Strings.restStartsAfter('Pull')), findsOneWidget);
      // Pull is selected: its card is Reps only (no Weight card on it).
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      expect(timer().isTicking(now), isTrue);
      expect(timer().endsAtMillis! - now, 120 * 1000);
      expect(find.text(Strings.supersetRound(2)), findsOneWidget);
      env.container.read(restTimerProvider.notifier).reset();

      await tester.tap(find.text(Strings.finishSuperset));
      await settle(tester);
      final bench = await db(
        tester,
        () => env.r.entries.finishedForExercise(env.ids['Bench']!),
      );
      final pull = await db(
        tester,
        () => env.r.entries.finishedForExercise(env.ids['Pull']!),
      );
      // Newest first: today's sessions share one key; the 9 Oct ones none.
      expect(bench.first.entry.supersetKey, isNotNull);
      expect(bench.first.entry.supersetKey, pull.first.entry.supersetKey);
      expect(bench.last.entry.supersetKey, isNull);
      // On to the next to do: Press, on its own Log.
      expect(find.byType(SupersetLogScreen), findsNothing);
      expect(find.text('Press'), findsWidgets);
      env.container.read(restTimerProvider.notifier).reset();
    });

    testWidgets('auto-start off: no rest after the round', (tester) async {
      final env = await open(
        tester,
        startRun: true,
        autoStart: false,
        route: (e) => Routes.supersetLog([e.ids['Bench']!, e.ids['Pull']!]),
      );
      final now = _now.millisecondsSinceEpoch;
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      expect(env.container.read(restTimerProvider).isTicking(now), isFalse);
    });

    testWidgets('the pencil on a done member reopens the whole group and '
        'opens the combined Log (SSET-9, PROPOSED)', (tester) async {
      final env = await open(
        tester,
        startRun: true,
        route: (e) => Routes.supersetLog([e.ids['Bench']!, e.ids['Pull']!]),
      );
      final timer = env.container.read(restTimerProvider.notifier);
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      timer.reset();
      await tester.tap(find.text(Strings.finishSuperset));
      await settle(tester);
      timer.reset();
      env.container.read(routerProvider).go(Routes.routineRun);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.reopenNamed('Pull')));
      await settle(tester);
      expect(find.byType(SupersetLogScreen), findsOneWidget);
      for (final n in ['Bench', 'Pull']) {
        final d = await db(tester, () => env.r.entries.draftFor(env.ids[n]!));
        expect(d?.sets, hasLength(1), reason: n);
      }
    });

    testWidgets('a timed member: the finished hold is its set and the Log '
        'moves on to the next member (SSET-7)', (tester) async {
      final env = await open(
        tester,
        startRun: true,
        routine: const ['Plank', 'Bench'],
        linked: const {'Plank'},
        route: (e) => Routes.supersetLog([
          e.ids['Plank']!,
          e.ids['Bench']!,
        ], at: e.ids['Plank']),
      );
      expect(find.text(Strings.fieldTime).hitTestable(), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.startStopwatch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // TIME-15: 3 seconds to get ready, then 30 held.
      expect(find.text(Strings.getReady), findsOneWidget);
      for (var i = 0; i < 33; i++) {
        env.clock.advance(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.bySemanticsLabel(Strings.stop));
      await tester.pump();
      await tester.tap(find.text(Strings.addHold('0:30')));
      await settle(tester);
      final plank = await db(
        tester,
        () => env.r.entries.draftFor(env.ids['Plank']!),
      );
      expect(plank?.setData.single.durationSeconds, 30);
      // On to Bench: its Log is the one shown now.
      expect(find.text(Strings.fieldTime).hitTestable(), findsNothing);
      expect(find.text(Strings.addSet).hitTestable(), findsOneWidget);
      env.container.read(holdProvider.notifier).discard();
      env.container.read(restTimerProvider.notifier).reset();
    });

    testWidgets('a cancelled lead-in adds nothing and stays on the member '
        '(TIME-18)', (tester) async {
      final env = await open(
        tester,
        startRun: true,
        routine: const ['Plank', 'Bench'],
        linked: const {'Plank'},
        route: (e) => Routes.supersetLog([
          e.ids['Plank']!,
          e.ids['Bench']!,
        ], at: e.ids['Plank']),
      );
      await tester.tap(find.bySemanticsLabel(Strings.startStopwatch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      expect(env.container.read(holdProvider), isNull);
      expect(find.text(Strings.fieldTime).hitTestable(), findsOneWidget);
      expect(
        await db(tester, () => env.r.entries.draftFor(env.ids['Plank']!)),
        isNull,
      );
    });

    testWidgets('the pencil on another member switches to it', (tester) async {
      await open(
        tester,
        startRun: true,
        route: (e) => Routes.supersetLog([
          e.ids['Bench']!,
          e.ids['Pull']!,
        ], at: e.ids['Pull']),
      );
      // Pull selected; add Bench's set from Bench first.
      await tester.tap(find.text('Bench').first);
      await settle(tester);
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      // Now on Pull: the pencil on Bench's set goes back to Bench.
      expect(find.text(Strings.restStartsAfter('Pull')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.editSetOf('Bench', 1)));
      await settle(tester);
      expect(find.text(Strings.saveSet(1)).hitTestable(), findsOneWidget);
    });
  });

  testWidgets('History shows "Superset with Pull" (SSET-8)', (tester) async {
    useTallView(tester);
    final clock = FakeClock(_now);
    final r = TestRepos.over(openTestDb(), clock);
    final ids = (await tester.runAsync(() async {
      final bench = await r.exercises.create(name: 'Bench');
      final pull = await r.exercises.create(
        name: 'Pull',
        type: ExerciseType.repsOnly,
      );
      final b = await r.entries.addDraftSet(
        exerciseId: bench.id,
        set: const SetData(reps: 8, weightKg: 60),
        performedAt: at(2026, 10, 12, 15),
      );
      final p = await r.entries.addDraftSet(
        exerciseId: pull.id,
        set: const SetData(reps: 8),
        performedAt: at(2026, 10, 12, 15, 2),
      );
      await r.entries.finishSupersetDrafts([b.entry.id, p.entry.id]);
      return (bench: bench.id, pull: pull.id);
    }))!;
    final container = await pumpApp(tester, db: r.db, clock: clock);
    container.read(routerProvider).go(Routes.exercise(ids.bench));
    await settle(tester);
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
    expect(find.byType(SupersetTag), findsOneWidget);
    expect(find.text(Strings.supersetWith(['Pull'])), findsOneWidget);
  });

  testWidgets('a skipped member logged later: its pencil reopens it', (
    tester,
  ) async {
    final env = await open(
      tester,
      startRun: true,
      autoStart: false,
      route: (_) => Routes.routineRun,
    );
    await tester.tap(find.bySemanticsLabel(Strings.skipNamed('Pull')));
    await settle(tester);
    for (final n in ['Bench', 'Pull']) {
      await tester.tap(find.text(n));
      await settle(tester);
      expect(find.byType(SupersetLogScreen), findsNothing);
      await tester.tap(find.text(Strings.addSet).hitTestable());
      await settle(tester);
      await tester.tap(find.text(Strings.finishExercise).hitTestable());
      await settle(tester);
      env.container.read(routerProvider).go(Routes.routineRun);
      await settle(tester);
    }
    await tester.tap(find.bySemanticsLabel(Strings.reopenNamed('Pull')));
    await settle(tester);
    final d = await db(tester, () => env.r.entries.draftFor(env.ids['Pull']!));
    expect(d?.sets, hasLength(1)); // fails: null
  });
  testWidgets(
    'Add set on another member starts no rest during a hold (TIME-11)',
    (tester) async {
      final env = await open(
        tester,
        startRun: true,
        routine: const ['Plank', 'Bench'],
        linked: const {'Plank'},
        route: (e) => Routes.supersetLog([
          e.ids['Plank']!,
          e.ids['Bench']!,
        ], at: e.ids['Plank']),
      );
      await tester.tap(find.bySemanticsLabel(Strings.startStopwatch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // For the running hold instead of the lead-in: advance env.clock and pump 5 x 1 s here.
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Bench').first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(Strings.addSet).hitTestable());
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      final now = env.clock.now().millisecondsSinceEpoch;
      final hold = env.container.read(holdProvider);
      final ticking = env.container.read(restTimerProvider).isTicking(now);
      env.container.read(holdProvider.notifier).discard();
      env.container.read(restTimerProvider.notifier).reset();
      await tester.pump(const Duration(seconds: 1));
      expect(hold?.isRunning, isTrue);
      expect(ticking, isFalse); // fails: true
    },
  );
}
