import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/fake_alert_sound.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

typedef Env = ({
  FakeClock clock,
  FakeTimerNotifier notifier,
  FakeAlertSound sound,
  ProviderContainer container,
});

/// The Log screen of a fresh "Squat" with steppers at 5 reps.
Future<Env> openLog(WidgetTester tester, FakeTimerNotifier notifier) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ex = await db(tester, () => r.exercises.create(name: 'Squat'));
  final sound = FakeAlertSound();
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    sound: sound,
    notifier: notifier,
    location: Routes.exercise(ex.id),
  );
  await settle(tester);
  for (var i = 0; i < 5; i++) {
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
  }
  await tester.pump();
  return (clock: clock, notifier: notifier, sound: sound, container: container);
}

Future<void> addSet(WidgetTester tester) async {
  await tester.tap(find.text(Strings.addSet));
  await settle(tester);
}

/// Leaves the app (resumed → inactive → hidden → paused).
Future<void> background(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(tester);
}

/// Comes back (paused → hidden → inactive → resumed).
Future<void> foreground(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(tester);
}

/// Stops the app-global timer so no Timer is left pending.
void stop(Env env) => env.container.read(restTimerProvider.notifier).reset();

int endsAt(Env env) => env.container.read(restTimerProvider).endsAtMillis!;

void main() {
  testWidgets('asks for notifications once, on the first timer start', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    expect(env.notifier.requests, 0, reason: 'not before a timer runs');
    await addSet(tester);
    expect(env.notifier.requests, 1);
    await addSet(tester);
    expect(env.notifier.requests, 1);
    stop(env);
  });

  testWidgets('scheduled only while in the background (TIMER-6)', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    expect(env.notifier.pending, isNull, reason: 'foreground: in-app sound');
    await background(tester);
    expect(env.notifier.pending, (at: endsAt(env), exact: true));
    await foreground(tester);
    expect(env.notifier.pending, isNull);
    expect(env.notifier.log.last, 'cancel');
    stop(env);
  });

  testWidgets('a paused timer is not scheduled', (tester) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    await tester.tap(find.bySemanticsLabel(Strings.pauseRestTimer));
    await settle(tester);
    await background(tester);
    expect(env.notifier.pending, isNull);
    await foreground(tester);
    stop(env);
  });

  testWidgets('no precise alarms: best-effort alert and a tappable hint', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier(exact: false));
    await addSet(tester);
    expect(find.text(Strings.alertsLateHint), findsOneWidget);
    await tester.tap(find.text(Strings.alertsLateHint));
    await tester.pump();
    expect(env.notifier.exactRequests, 1);
    await background(tester);
    expect(env.notifier.pending, (at: endsAt(env), exact: false));
    await foreground(tester);
    stop(env);
    await tester.pump();
    expect(find.text(Strings.alertsLateHint), findsNothing, reason: 'idle');
  });

  testWidgets('notifications denied: the timer still works, a hint says so', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      FakeTimerNotifier(grantNotifications: false),
    );
    await addSet(tester);
    expect(find.text(Strings.alertsOffHint), findsOneWidget);
    expect(find.text('01:45'), findsOneWidget);
    await background(tester);
    expect(env.notifier.pending, isNull);
    await foreground(tester);
    stop(env);
  });

  testWidgets('no hint before the first timer, nor with full permission', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    expect(find.text(Strings.alertsOffHint), findsNothing);
    await addSet(tester);
    expect(find.text(Strings.alertsLateHint), findsNothing);
    expect(find.text(Strings.alertsOffHint), findsNothing);
    stop(env);
  });

  testWidgets('in the background the notification sounds, not the app', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    await background(tester);
    env.clock.advance(const Duration(seconds: 106));
    await tester.pump(const Duration(seconds: 106));
    expect(env.sound.plays, 0);
    await foreground(tester);
    // In the foreground the app plays it.
    await addSet(tester);
    env.clock.advance(const Duration(seconds: 106));
    await tester.pump(const Duration(seconds: 106));
    expect(env.sound.plays, 1);
    stop(env);
  });

  group('after the phone slept (Dart timers stand still)', () {
    testWidgets('the end sounds on time', (tester) async {
      final env = await openLog(tester, FakeTimerNotifier());
      await addSet(tester); // 1:45
      await background(tester);
      env.clock.advance(const Duration(seconds: 100)); // no pump: asleep
      await foreground(tester);
      expect(env.sound.plays, 0);
      env.clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(env.sound.plays, 1);
      expect(env.container.read(restTimerProvider).endsAtMillis, isNull);
    });

    testWidgets('an end that passed meanwhile is not sounded late', (
      tester,
    ) async {
      final env = await openLog(tester, FakeTimerNotifier());
      await addSet(tester);
      await background(tester);
      env.clock.advance(const Duration(seconds: 200));
      await foreground(tester);
      expect(env.container.read(restTimerProvider).endsAtMillis, isNull);
      await tester.pump(const Duration(seconds: 110));
      expect(env.sound.plays, 0);
    });
  });
}
