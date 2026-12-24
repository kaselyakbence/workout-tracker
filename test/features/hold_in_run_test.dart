import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/services/timer_notifications.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/hold.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/exercises/exercise_detail_screen.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';
import 'package:workoutlog/features/hold/stopwatch_screen.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/routines/rate_routine_screen.dart';
import 'package:workoutlog/features/routines/run_screen.dart';
import 'package:workoutlog/features/routines/superset_log_screen.dart';

import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// A stopwatch started inside a routine run stays part of it: reopened
/// after a kill or from its notification (ROUT-18, TIME-13), and when the
/// run or a superset is finished meanwhile (A189).
typedef Env = ({
  TestRepos r,
  FakeClock clock,
  FakeTimerNotifier notifier,
  ProviderContainer c,
  Map<String, String> ids,
});

void main() {
  /// "Legs" = Plank (Time), Bench, Fly, running since 16:00; 17:00 now,
  /// with Plank's hold running since 16:59:15.
  Future<Env> open(
    WidgetTester tester, {
    String Function(Map<String, String> ids)? location,
    bool linked = false,
    List<String> done = const [],
    List<String> drafts = const [],
    int heldSeconds = 45,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime.utc(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final notifier = FakeTimerNotifier(allowed: true);
    final ids = (await tester.runAsync(() async {
      await r.seeAllHints();
      await r.settings.setAutoStartRestTimer(false);
      final ids = {
        'Plank': (await r.exercises.create(
          name: 'Plank',
          type: ExerciseType.timed,
          timeGoalSeconds: 60,
        )).id,
        for (final n in ['Bench', 'Fly', 'Squat'])
          n: (await r.exercises.create(name: n)).id,
      };
      final legs = await r.routines.create(
        name: 'Legs',
        exerciseIds: [ids['Plank']!, ids['Bench']!, ids['Fly']!],
        linkedNext: {if (linked) ids['Plank']!},
      );
      await r.routines.create(name: 'Other day', exerciseIds: [ids['Squat']!]);
      await r.runs.start(legs.id, at: at(2026, 10, 12, 16));
      for (final n in [...done, ...drafts]) {
        final d = await r.entries.addDraftSet(
          exerciseId: ids[n]!,
          set: const SetData(reps: 8, weightKg: 60),
          performedAt: at(2026, 10, 12, 16, 10),
        );
        if (done.contains(n)) await r.entries.finishDraft(d.entry.id);
      }
      await r.install.setRunningHold(
        Hold(
          exerciseId: ids['Plank']!,
          startedAtMillis:
              clock.now().millisecondsSinceEpoch - heldSeconds * 1000,
          goalSeconds: 60,
          setNumber: 1,
        ).encode(),
      );
      return ids;
    }))!;
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      notifier: notifier,
      location: location?.call(ids) ?? Routes.home,
    );
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    return (r: r, clock: clock, notifier: notifier, c: c, ids: ids);
  }

  Future<void> routeIn(WidgetTester tester) async {
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
  }

  final watch = find.byType(StopwatchScreen);

  /// Stop, then Add (0:45 of 1:00: one button).
  Future<void> stopAndAdd(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    await tester.tap(find.text(Strings.addHold('0:45')));
    await routeIn(tester);
    expect(watch, findsNothing);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).hitTestable());
    await routeIn(tester);
  }

  /// To another page with the hold minimized, then the notification.
  Future<void> tapNotification(
    WidgetTester tester,
    Env env,
    String route,
  ) async {
    env.c.read(routerProvider).go(route);
    await routeIn(tester);
    expect(watch, findsNothing);
    env.notifier.taps.add(HoldTap.open);
    await routeIn(tester);
    expect(watch, findsOneWidget);
  }

  void tidy(Env env) {
    env.c.read(holdProvider.notifier).discard();
    env.c.read(restTimerProvider.notifier).reset();
  }

  /// Bench's Log, opened from the run.
  void expectNextUpIsBench() {
    expect(find.text('Bench').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.backToRoutine), findsOneWidget);
    expect(find.text(Strings.addSet).hitTestable(), findsOneWidget);
  }

  group('reopened, its Log is the one of the run', () {
    testWidgets('after the app was killed: Finish opens NEXT UP, back leads '
        'to the routine', (tester) async {
      final env = await open(tester);
      expect(watch, findsOneWidget);
      await stopAndAdd(tester);
      expect(
        find.textContaining(Strings.runPosition('Legs', 1, 3)),
        findsOneWidget,
      );
      await tapText(tester, Strings.finishExercise);
      expectNextUpIsBench();
      await tester.binding.handlePopRoute();
      await routeIn(tester);
      expect(find.byType(RunScreen), findsOneWidget);
      tidy(env);
    });

    testWidgets('from its notification on the routine page', (tester) async {
      final env = await open(tester);
      await tapNotification(tester, env, Routes.routineRun);
      await stopAndAdd(tester);
      await tapText(tester, Strings.finishExercise);
      expectNextUpIsBench();
      tidy(env);
    });

    testWidgets('a superset member: its combined Log, once', (tester) async {
      final env = await open(tester, linked: true);
      // Killed: the combined Log is under the stopwatch.
      expect(
        find.byType(SupersetLogScreen, skipOffstage: false),
        findsOneWidget,
      );
      await tapNotification(
        tester,
        env,
        Routes.supersetLog([env.ids['Plank']!, env.ids['Bench']!]),
      );
      expect(
        find.byType(SupersetLogScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byType(ExerciseDetailScreen, skipOffstage: false),
        findsNothing,
      );
      tidy(env);
      await routeIn(tester);
    });

    testWidgets('an exercise outside the run opens its plain Log', (
      tester,
    ) async {
      final env = await open(tester, done: ['Bench']);
      await db(tester, () => env.r.runs.finish(at: at(2026, 10, 12, 17)));
      await tapNotification(tester, env, Routes.tools);
      await stopAndAdd(tester);
      expect(find.bySemanticsLabel(Strings.backToRoutine), findsNothing);
      await tapText(tester, Strings.finishExercise);
      expect(env.c.read(routerProvider).state.uri.path, Routes.home);
      tidy(env);
    });
  });

  group('the run is not ended over it (A189)', () {
    Future<Env> onRun(WidgetTester tester, {List<String> done = const []}) =>
        open(tester, done: done).then((env) async {
          env.c.read(routerProvider).go(Routes.routineRun);
          await routeIn(tester);
          expect(watch, findsNothing);
          return env;
        });

    testWidgets('Finish workout opens the stopwatch; the added time is part '
        'of the routine', (tester) async {
      final env = await onRun(tester, done: ['Bench']);
      await tapText(tester, Strings.finishWorkout);
      expect(watch, findsOneWidget);
      expect(find.text(Strings.finishWorkoutTitle), findsNothing);
      expect(await db(tester, env.r.runs.active), isNotNull);
      await stopAndAdd(tester);
      // Back on the routine page, where Finish workout works again.
      await tapText(tester, Strings.finishWorkout);
      await tapText(tester, Strings.finishKeep);
      expect(find.byType(RateRoutineScreen), findsOneWidget);
      final plank = await db(
        tester,
        () => env.r.entries.draftFor(env.ids['Plank']!),
      );
      await db(tester, () => env.r.entries.finishDraft(plank!.entry.id));
      await settle(tester);
      final latest = await db(
        tester,
        () => env.r.entries.watchLatestWorkout().first,
      );
      expect(latest.loose, isEmpty);
      expect(latest.runs.single.sessions, hasLength(2));
      tidy(env);
    });

    testWidgets('Discard workout too', (tester) async {
      final env = await onRun(tester);
      await tapText(tester, Strings.discardWorkout);
      expect(watch, findsOneWidget);
      expect(find.text(Strings.discardWorkoutTitle), findsNothing);
      expect(await db(tester, env.r.runs.active), isNotNull);
      tidy(env);
      await routeIn(tester);
    });

    testWidgets('"Finish it and start" too', (tester) async {
      final env = await open(tester, done: ['Bench']);
      env.c.read(routerProvider).go(Routes.routines);
      await routeIn(tester);
      await tester.tap(
        find.bySemanticsLabel(Strings.startRoutineNamed('Other day')),
      );
      await routeIn(tester);
      await tapText(tester, Strings.finishAndStart);
      expect(watch, findsOneWidget);
      final active = await db(tester, env.r.runs.active);
      expect(active?.routineName, 'Legs');
      tidy(env);
      await routeIn(tester);
    });

    for (final (what, held) in [('in the lead-in', -2), ('with time', 20)]) {
      testWidgets('Finish superset $what', (tester) async {
        final env = await open(
          tester,
          linked: true,
          drafts: ['Bench'],
          heldSeconds: held,
        );
        await tester.tap(find.bySemanticsLabel(Strings.minimize));
        await routeIn(tester);
        await tapText(tester, Strings.finishSuperset);
        final bench = await db(
          tester,
          () => env.r.entries.draftFor(env.ids['Bench']!),
        );
        final hold = env.c.read(holdProvider);
        if (held < 0) {
          expect(watch, findsNothing);
          expect(hold, isNull, reason: 'nothing was held: a Cancel');
          expect(bench, isNull, reason: 'finished');
        } else {
          expect(watch, findsOneWidget);
          expect(hold, isNotNull);
          expect(bench, isNotNull, reason: 'nothing is finished yet');
        }
        tidy(env);
        await routeIn(tester);
      });
    }
  });
}
