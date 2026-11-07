import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/fake_alert_sound.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'home_test.dart' show seedDraft;
import 'timer_alerts_test.dart' show background, foreground;

typedef Env = ({
  TestRepos r,
  FakeClock clock,
  FakeAlertSound sound,
  FakeTimerNotifier notifier,
  ProviderContainer container,
  String squat,
  String bench,
});

/// Squat's Log screen (steppers at 5 reps); Bench Press exists too.
Future<Env> open(
  WidgetTester tester, {
  bool autoStart = true,
  bool benchDraft = false,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ids = (await tester.runAsync(() async {
    final squat = await r.exercises.create(name: 'Squat');
    final bench = benchDraft
        ? (await seedDraft(r, DateTime(2026, 10, 12, 16))).entry.exerciseId
        : (await r.exercises.create(name: 'Bench Press')).id;
    await r.settings.setAutoStartRestTimer(autoStart);
    return (squat: squat.id, bench: bench);
  }))!;
  final sound = FakeAlertSound();
  final notifier = FakeTimerNotifier();
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    sound: sound,
    notifier: notifier,
    location: Routes.exercise(ids.squat),
  );
  await settle(tester);
  for (var i = 0; i < 5; i++) {
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
  }
  await tester.pump();
  return (
    r: r,
    clock: clock,
    sound: sound,
    notifier: notifier,
    container: container,
    squat: ids.squat,
    bench: ids.bench,
  );
}

Future<void> addSet(WidgetTester tester) async {
  await tester.tap(find.text(Strings.addSet));
  await settle(tester);
}

Future<void> wait(WidgetTester tester, Env env, int seconds) async {
  env.clock.advance(Duration(seconds: seconds));
  await tester.pump(Duration(seconds: seconds));
}

Future<void> goTo(WidgetTester tester, Env env, String location) async {
  env.container.read(routerProvider).go(location);
  await settle(tester);
}

void stop(Env env) => env.container.read(restTimerProvider.notifier).reset();

int nowMs(Env env) => env.clock.now().millisecondsSinceEpoch;

void main() {
  group('TIMER-9, TIMER-10: idle after zero shows the rest time', () {
    testWidgets('the bar never stays at 00:00 (N2)', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      expect(find.text('01:45'), findsOneWidget);
      await wait(tester, env, 50);
      expect(find.text('00:55'), findsOneWidget);
      await wait(tester, env, 56);
      expect(env.sound.plays, 1);
      expect(find.text('00:00'), findsNothing);
      expect(find.text('01:45'), findsOneWidget);
      final state = env.container.read(restTimerProvider);
      expect(state.isIdle(nowMs(env)), isTrue);
    });

    testWidgets('another exercise opens at its rest time, not 00:00 (N11)', (
      tester,
    ) async {
      final env = await open(tester);
      await addSet(tester);
      await wait(tester, env, 106);
      await goTo(tester, env, Routes.exercise(env.bench));
      expect(find.text('00:00'), findsNothing);
      expect(find.text('01:45'), findsOneWidget);
    });

    testWidgets('a running timer shows on every exercise (one global timer)', (
      tester,
    ) async {
      final env = await open(tester);
      await addSet(tester);
      await wait(tester, env, 45);
      await goTo(tester, env, Routes.exercise(env.bench));
      expect(find.text('01:00'), findsOneWidget);
      stop(env);
    });
  });

  group('TIMER-3\': minus and plus', () {
    testWidgets('idle: saved as this exercise\'s rest time (EX-14)', (
      tester,
    ) async {
      final env = await open(tester);
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await tester.pump();
      expect(find.text('02:00'), findsOneWidget);
      // The next run uses it.
      await addSet(tester);
      expect(
        env.container.read(restTimerProvider).endsAtMillis,
        nowMs(env) + 120000,
      );
      stop(env);
      await tester.pump();
      // Other exercises keep the Settings default.
      await goTo(tester, env, Routes.exercise(env.bench));
      expect(find.text('01:45'), findsOneWidget);
      await goTo(tester, env, Routes.exercise(env.squat));
      expect(find.text('02:00'), findsOneWidget);
    });

    testWidgets('running: one-off, the rest time is unchanged', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await tester.pump();
      expect(find.text('02:00'), findsOneWidget);
      await wait(tester, env, 121);
      // Back to idle at the exercise's rest time, which never changed.
      expect(find.text('01:45'), findsOneWidget);
    });
  });

  group('review (after S3)', () {
    testWidgets("reset returns to the exercise's own rest time, not the "
        "Settings default (TIMER-4')", (tester) async {
      final env = await open(tester);
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await tester.pump();
      await addSet(tester); // running 02:00
      await wait(tester, env, 30);
      expect(find.text('01:30'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.resetRestTimer));
      await tester.pump();
      expect(find.text('02:00'), findsOneWidget);
      expect(env.container.read(restTimerProvider).isIdle(nowMs(env)), isTrue);
    });

    testWidgets('a run that ended while the app slept reads as idle '
        '(TIMER-9)', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      // The clock passes the end, but the completion Timer has not fired
      // (as when Android paused the app); only the bar repaints.
      env.clock.advance(const Duration(seconds: 200));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('00:00'), findsNothing);
      expect(find.text('01:45'), findsOneWidget);
      stop(env);
    });

    testWidgets('a new Settings default reaches exercises without their own '
        'rest time (EX-14)', (tester) async {
      final env = await open(tester);
      // Squat gets its own 02:00; Bench Press follows the default.
      await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
      await tester.pump();
      await db(tester, () => env.r.settings.setRestSeconds(150));
      await settle(tester);
      expect(find.text('02:00'), findsOneWidget); // Squat keeps its own
      await goTo(tester, env, Routes.exercise(env.bench));
      expect(find.text('02:30'), findsOneWidget); // the new default
    });
  });

  testWidgets('auto-start off: Add set leaves the timer alone (TIMER-1\', '
      'N10)', (tester) async {
    final env = await open(tester, autoStart: false);
    await addSet(tester);
    expect(find.text(Strings.setCount(1)), findsOneWidget);
    expect(env.container.read(restTimerProvider).isIdle(nowMs(env)), isTrue);
    // Play still starts it.
    await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
    await tester.pump();
    expect(env.container.read(restTimerProvider).isTicking(nowMs(env)), isTrue);
    stop(env);
  });

  // N52: a second set never restarts the clock.
  group('TIMER-1 (sprint 7), FIX-52: a new set and the timer', () {
    testWidgets('running: the next set leaves it alone', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      await wait(tester, env, 40);
      expect(find.text('01:05'), findsOneWidget);
      await addSet(tester);
      expect(find.text(Strings.setCount(2)), findsOneWidget);
      expect(find.text('01:05'), findsOneWidget);
      expect(
        env.container.read(restTimerProvider).endsAtMillis,
        nowMs(env) + 65 * 1000,
      );
      stop(env);
    });

    testWidgets('paused: the next set keeps it paused with its time', (
      tester,
    ) async {
      final env = await open(tester);
      await addSet(tester);
      await wait(tester, env, 30);
      await tester.tap(find.bySemanticsLabel(Strings.pauseRestTimer));
      await tester.pump();
      await wait(tester, env, 20);
      await addSet(tester);
      final state = env.container.read(restTimerProvider);
      expect(state.status, RestTimerStatus.paused);
      expect(state.pausedRemainingMs, 75 * 1000);
      expect(find.text('01:15'), findsOneWidget);
      stop(env);
    });

    testWidgets('at zero: the next set starts it again', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      await wait(tester, env, 106);
      expect(env.container.read(restTimerProvider).isIdle(nowMs(env)), true);
      await addSet(tester);
      expect(find.text('01:45'), findsOneWidget);
      expect(
        env.container.read(restTimerProvider).isTicking(nowMs(env)),
        isTrue,
      );
      stop(env);
    });

    testWidgets('idle (after Reset): the next set starts it', (tester) async {
      final env = await open(tester);
      await addSet(tester);
      stop(env);
      await tester.pump();
      await addSet(tester);
      expect(
        env.container.read(restTimerProvider).isTicking(nowMs(env)),
        isTrue,
      );
      stop(env);
    });
  });

  testWidgets('Finish exercise stops the timer (TIMER-11, N13)', (
    tester,
  ) async {
    final env = await open(tester);
    await addSet(tester);
    expect(env.container.read(restTimerProvider).isTicking(nowMs(env)), isTrue);
    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
    final state = env.container.read(restTimerProvider);
    expect(state.isIdle(nowMs(env)), isTrue);
    expect(state.completed, isFalse);
  });

  testWidgets('Save as finished from the Unfinished sheet leaves the timer '
      'running (TIMER-11)', (tester) async {
    final env = await open(tester, benchDraft: true);
    await addSet(tester);
    await goTo(tester, env, Routes.home);
    await tester.tap(find.text(Strings.draftBannerTitle('Bench Press')));
    await settle(tester);
    await tester.tap(find.text(Strings.saveAsFinished));
    await settle(tester);
    expect(env.container.read(restTimerProvider).isTicking(nowMs(env)), isTrue);
    stop(env);
  });

  testWidgets('reaching zero in the background keeps the due alert, and '
      'coming back clears it (TIMER-6, TIMER-9)', (tester) async {
    final env = await open(tester);
    await addSet(tester);
    await background(tester);
    expect(env.notifier.log.last, startsWith('schedule('));
    await wait(tester, env, 106);
    // The timer settled to idle in the background: no cancel raced the
    // due notification.
    expect(env.container.read(restTimerProvider).completed, isTrue);
    expect(env.notifier.log.last, startsWith('schedule('));
    await foreground(tester);
    expect(env.notifier.log.last, 'cancel');
    expect(find.text('01:45'), findsOneWidget);
  });

  group('Settings (SET-9, CARD-4)', () {
    testWidgets('"Start timer after each set" saves the setting', (
      tester,
    ) async {
      final env = await open(tester);
      await goTo(tester, env, Routes.settings);
      expect(find.text(Strings.settingsAutoStart), findsOneWidget);
      expect(find.text(Strings.settingsAutoStartHint), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.settingsAutoStart));
      await settle(tester);
      var saved = await db(tester, env.r.settings.load);
      expect(saved.autoStartRestTimer, isFalse);
      await tester.tap(find.bySemanticsLabel(Strings.settingsAutoStart));
      await settle(tester);
      saved = await db(tester, env.r.settings.load);
      expect(saved.autoStartRestTimer, isTrue);
    });

    testWidgets('"Distance and speed" is shown again with cardio '
        '(CARDIO-14, T8)', (tester) async {
      final env = await open(tester);
      await goTo(tester, env, Routes.settings);
      expect(find.text(Strings.settingsDistance), findsOneWidget);
      expect(find.text(Strings.settingsDistanceHint), findsOneWidget);
      expect(find.text(Strings.unitKm), findsOneWidget);
      expect(find.text(Strings.unitMi), findsOneWidget);
    });
  });
}
