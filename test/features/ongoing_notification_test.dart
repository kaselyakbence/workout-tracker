import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import 'timer_alerts_test.dart'
    show addSet, background, endsAt, foreground, openLog, stop;

/// Phase S6: the ongoing countdown in the shade (TIMER-12, TEST_NOTES 7),
/// against a fake notification service. The default rest is 01:45.
void main() {
  const title = 'Rest · Squat';

  testWidgets('Add set shows the countdown, titled with the exercise', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    expect(env.notifier.ongoing, isNull);
    await addSet(tester);
    expect(env.notifier.ongoing, (endsAt: endsAt(env), title: title));
    stop(env);
    await settle(tester);
  });

  testWidgets('it stays while the app is in the background and back', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    final shown = env.notifier.ongoingLog.length;
    await background(tester);
    expect(env.notifier.ongoing, (endsAt: endsAt(env), title: title));
    // Leaving the exercise screen keeps the title.
    env.container.read(routerProvider).go(Routes.home);
    await settle(tester);
    await foreground(tester);
    expect(env.notifier.ongoing, (endsAt: endsAt(env), title: title));
    expect(
      env.notifier.ongoingLog.length,
      shown,
      reason: 'not posted again while nothing changed',
    );
    stop(env);
    await settle(tester);
  });

  testWidgets('minus/plus while running: updated to the new end', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    final first = endsAt(env);
    await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
    await settle(tester);
    expect(env.notifier.ongoing?.endsAt, first + 15000);
    await tester.tap(find.bySemanticsLabel(Strings.decreaseRestTime));
    await tester.tap(find.bySemanticsLabel(Strings.decreaseRestTime));
    await settle(tester);
    expect(env.notifier.ongoing?.endsAt, first - 15000);
    stop(env);
    await settle(tester);
  });

  testWidgets('pause removes it; play shows it again', (tester) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    await tester.tap(find.bySemanticsLabel(Strings.pauseRestTimer));
    await settle(tester);
    expect(env.notifier.ongoing, isNull);
    expect(env.notifier.ongoingLog.last, 'hide');
    env.clock.advance(const Duration(seconds: 10));
    await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
    await settle(tester);
    expect(env.notifier.ongoing, (endsAt: endsAt(env), title: title));
    stop(env);
    await settle(tester);
  });

  testWidgets('reset removes it', (tester) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    await tester.tap(find.bySemanticsLabel(Strings.resetRestTimer));
    await settle(tester);
    expect(env.notifier.ongoing, isNull);
  });

  testWidgets('Finish exercise removes it (TIMER-11)', (tester) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    expect(env.notifier.ongoing, isNotNull);
    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
    expect(env.notifier.ongoing, isNull);
  });

  testWidgets('reaching zero removes it; the sound still plays', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    env.clock.advance(const Duration(seconds: 106));
    await tester.pump(const Duration(seconds: 106));
    await settle(tester);
    expect(env.notifier.ongoing, isNull);
    expect(env.sound.plays, 1);
  });

  testWidgets('zero in the background: the alert is kept, the countdown is '
      'gone on return', (tester) async {
    final env = await openLog(tester, FakeTimerNotifier());
    await addSet(tester);
    await background(tester);
    final alert = env.notifier.pending;
    expect(alert, isNotNull);
    env.clock.advance(const Duration(seconds: 106));
    await tester.pump(const Duration(seconds: 106));
    await settle(tester);
    expect(env.notifier.ongoing, isNull);
    expect(env.notifier.pending, alert, reason: 'the "rest is over" alert');
    await foreground(tester);
    expect(env.notifier.ongoing, isNull);
  });

  testWidgets('notifications denied: never shown (TIMER-7)', (tester) async {
    final env = await openLog(
      tester,
      FakeTimerNotifier(grantNotifications: false),
    );
    await addSet(tester);
    await background(tester);
    expect(env.notifier.ongoing, isNull);
    expect(env.notifier.ongoingLog.where((c) => c != 'hide'), isEmpty);
    await foreground(tester);
    stop(env);
    await settle(tester);
  });

  testWidgets('allowed later in system settings: shown on return', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      FakeTimerNotifier(grantNotifications: false),
    );
    await addSet(tester);
    await background(tester);
    env.notifier.grantNotifications = true;
    await env.notifier.requestNotifications(); // the user turned them on
    await foreground(tester);
    expect(env.notifier.ongoing, (endsAt: endsAt(env), title: title));
    stop(env);
    await settle(tester);
  });

  testWidgets('on launch a countdown left by a killed app is cleared', (
    tester,
  ) async {
    final env = await openLog(tester, FakeTimerNotifier());
    expect(env.notifier.ongoingLog.first, 'hide');
    expect(env.container.read(restTimerProvider).endsAtMillis, isNull);
  });
}
