import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/services/timer_notifications.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/hold.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';
import 'package:workoutlog/features/hold/stopwatch_screen.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_alert_sound.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_screen_awake.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

typedef Env = ({
  TestRepos r,
  FakeClock clock,
  FakeAlertSound sound,
  FakeTimerNotifier notifier,
  FakeScreenAwake awake,
  ProviderContainer container,
  Exercise exercise,
});

/// The stopwatch (TIME-5 to TIME-13 (sprint 8), boards 135, 138 to 144).
void main() {
  Future<Env> open(
    WidgetTester tester, {
    int goal = 60,
    bool weighted = false,
    bool autoStart = true,
    String? stored,
    String? location,
    FakeAdsGateway? ads,
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final sound = FakeAlertSound();
    final notifier = FakeTimerNotifier(allowed: true);
    final awake = FakeScreenAwake();
    final exercise = (await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.settings.setAutoStartRestTimer(autoStart);
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      final e = await r.exercises.create(
        name: weighted ? 'Weighted Plank' : 'Plank',
        type: ExerciseType.timed,
        useWeight: weighted,
        timeGoalSeconds: goal,
      );
      if (stored != null) {
        await r.install.setRunningHold(stored.replaceAll('ID', e.id));
      }
      return e;
    }))!;
    final container = await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      sound: sound,
      notifier: notifier,
      screenAwake: awake,
      ads: ads,
      location: location ?? Routes.exercise(exercise.id),
    );
    await settle(tester);
    return (
      r: r,
      clock: clock,
      sound: sound,
      notifier: notifier,
      awake: awake,
      container: container,
      exercise: exercise,
    );
  }

  /// Moves the clock and fake time on together, one second at a time.
  Future<void> wait(WidgetTester tester, FakeClock clock, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Ends what the test started, so no timer is left pending.
  void tidy(Env env) {
    env.container.read(holdProvider.notifier).discard();
    env.container.read(restTimerProvider.notifier).reset();
  }

  Finder play() => find.bySemanticsLabel(Strings.startStopwatch);

  /// Taps play and lets the stopwatch's route come in.
  Future<void> startHold(WidgetTester tester) async {
    await tester.tap(play());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// [finder] on the stopwatch only (the Log stays below it).
  Finder onWatch(Finder finder) =>
      find.descendant(of: find.byType(StopwatchScreen), matching: finder);

  testWidgets('play opens the stopwatch: ring, "of 1:00", Stop, no ad, '
      'awake (TIME-5, TIME-6, board 139)', (tester) async {
    final env = await open(
      tester,
      ads: FakeAdsGateway(
        banners: [const BannerReady(heightDp: 56, creative: AdCreative.first)],
      ),
    );
    expect(find.byKey(const ValueKey('fakeBanner')), findsOneWidget);
    await startHold(tester);
    expect(onWatch(find.text('Plank')), findsOneWidget);
    expect(onWatch(find.text(Strings.holdSet(1))), findsOneWidget);
    expect(onWatch(find.text('0:00')), findsOneWidget);
    expect(onWatch(find.text(Strings.holdOf('1:00'))), findsOneWidget);
    expect(find.text(Strings.stop), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.minimize), findsOneWidget);
    expect(find.byKey(const ValueKey('fakeBanner')), findsNothing);
    expect(env.awake.on, isTrue);

    await wait(tester, env.clock, 32);
    expect(onWatch(find.text('0:32')), findsOneWidget);
    // TIME-12: the ongoing notification with the chronometer and Stop.
    expect(env.notifier.hold?.title, 'Plank');
    expect(env.notifier.hold?.body, Strings.holdOf('1:00'));
    expect(
      env.notifier.hold?.startedAt,
      DateTime(2026, 10, 12, 17).millisecondsSinceEpoch,
    );
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
    expect(env.notifier.hold, isNull);
  });

  testWidgets('three beeps, then the goal sound at once; overtime reads '
      '"+0:02" and "Goal reached" (TIME-7, board 140)', (tester) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 56);
    expect(env.sound.beeps, 0);
    await wait(tester, env.clock, 3);
    expect(env.sound.beeps, 3);
    expect(env.sound.plays, 0);
    await wait(tester, env.clock, 1);
    expect(env.sound.plays, 1, reason: 'the goal sound, no grace period');
    await wait(tester, env.clock, 2);
    expect(onWatch(find.text('1:02')), findsOneWidget);
    expect(find.text('+0:02'), findsOneWidget);
    expect(find.text(Strings.goalReached), findsOneWidget);
    expect(env.sound.plays, 1);
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Stop just past the goal: Add 1:00 is suggested, Add saves '
      'exactly it and starts the rest timer (TIME-8, TIME-10, board 141)', (
    tester,
  ) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 62);
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    expect(find.text(Strings.youHeld), findsOneWidget);
    expect(find.text(Strings.holdGoalOver('1:00', '0:02')), findsOneWidget);
    final goal = find.bySemanticsLabel(
      '${Strings.addHold('1:00')}, '
      '${Strings.yourGoal}',
    );
    final held = find.bySemanticsLabel(
      '${Strings.addHold('1:02')}, '
      '${Strings.whatYouHeld}',
    );
    expect(goal, findsOneWidget);
    expect(held, findsOneWidget);
    // The suggestion is the filled one, on top.
    expect(tester.getTopLeft(goal).dy, lessThan(tester.getTopLeft(held).dy));
    expect(env.notifier.hold, isNull, reason: 'Stop removes it');

    await tester.tap(goal);
    await settle(tester);
    expect(find.text(Strings.youHeld), findsNothing);
    expect(find.text(Strings.fieldTime), findsOneWidget, reason: 'the Log');
    final draft = (await db<EntryDetail?>(
      tester,
      () => env.r.entries.draftFor(env.exercise.id),
    ))!;
    expect(draft.setData, const [SetData.timed(durationSeconds: 60)]);
    expect(
      env.container
          .read(restTimerProvider)
          .isTicking(env.clock.now().millisecondsSinceEpoch),
      isTrue,
    );
    expect(env.container.read(holdProvider), isNull);
    expect(env.awake.on, isFalse);
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('well past the goal the held time is filled (board 142)', (
    tester,
  ) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 67);
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    final held = find.bySemanticsLabel(
      '${Strings.addHold('1:07')}, '
      '${Strings.whatYouHeld}',
    );
    final goal = find.bySemanticsLabel(
      '${Strings.addHold('1:00')}, '
      '${Strings.yourGoal}',
    );
    expect(tester.getTopLeft(held).dy, lessThan(tester.getTopLeft(goal).dy));
    await tester.tap(held);
    await settle(tester);
    final draft = (await db<EntryDetail?>(
      tester,
      () => env.r.entries.draftFor(env.exercise.id),
    ))!;
    expect(draft.setData, const [SetData.timed(durationSeconds: 67)]);
    tidy(env);
  });

  testWidgets('stopped early: only "Add 0:28"; Discard saves nothing '
      '(board 143)', (tester) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 28);
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    expect(find.text(Strings.holdGoalShort('1:00', '0:32')), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '${Strings.addHold('0:28')}, '
        '${Strings.whatYouHeld}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('^Add 1:00')), findsNothing);
    await tester.tap(find.bySemanticsLabel(Strings.discard));
    await settle(tester);
    expect(find.text(Strings.youHeld), findsNothing);
    expect(
      await db<EntryDetail?>(
        tester,
        () => env.r.entries.draftFor(env.exercise.id),
      ),
      isNull,
    );
    expect(env.container.read(holdProvider), isNull);
    tidy(env);
  });

  testWidgets('no goal: "No target", the one-minute ring, no sound, only '
      'what was held (TIME-9, board 144)', (tester) async {
    final env = await open(tester, goal: 0);
    await startHold(tester);
    expect(onWatch(find.text(Strings.noTarget)), findsOneWidget);
    expect(find.text(Strings.ringIsOneMinute), findsOneWidget);
    await wait(tester, env.clock, 70);
    expect(env.sound.beeps + env.sound.plays, 0);
    expect(env.notifier.hold?.body, Strings.noTarget);
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        '${Strings.addHold('1:10')}, '
        '${Strings.whatYouHeld}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(Strings.yourGoal)), findsNothing);
    tidy(env);
  });

  testWidgets('at 1.3x the note under the ring is not cut (Y8)', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final env = await open(tester, goal: 0);
    await startHold(tester);
    final finder = onWatch(find.text(Strings.ringIsOneMinute));
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
      textScaler: paragraph.textScaler,
    )..layout(maxWidth: paragraph.size.width);
    expect(paragraph.size.height, greaterThanOrEqualTo(painter.height));
    painter.dispose();
    tidy(env);
    await settle(tester);
  });

  testWidgets('starting a hold cancels a running rest timer (TIME-11)', (
    tester,
  ) async {
    final env = await open(tester);
    final timer = env.container.read(restTimerProvider.notifier)
      ..toggle(restSeconds: 90);
    expect(
      env.container
          .read(restTimerProvider)
          .isTicking(env.clock.now().millisecondsSinceEpoch),
      isTrue,
    );
    await startHold(tester);
    expect(
      env.container
          .read(restTimerProvider)
          .isTicking(env.clock.now().millisecondsSinceEpoch),
      isFalse,
    );
    timer.reset();
    tidy(env);
  });

  testWidgets('minimize returns to the Log: the card counts, Add set is off, '
      'its stop shows the result (TIME-5, board 135)', (tester) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 12);
    await tester.tap(find.bySemanticsLabel(Strings.minimize));
    await settle(tester);
    expect(find.byType(StopwatchScreen), findsNothing);
    expect(find.text(Strings.addSet), findsOneWidget);
    expect(
      tester.getSemantics(find.text(Strings.addSet)),
      isSemantics(isEnabled: false),
    );
    expect(find.text('0:12'), findsOneWidget);
    expect(find.text(Strings.holdOf('1:00')), findsOneWidget);
    // The rest timer's play is off while the hold runs.
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.startRestTimer)),
      isSemantics(isEnabled: false),
    );
    await wait(tester, env.clock, 3);
    expect(find.text('0:15'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(Strings.stopStopwatch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(Strings.youHeld), findsOneWidget);
    expect(onWatch(find.text('0:15')), findsOneWidget);
    tidy(env);
    await settle(tester);
  });

  testWidgets('weighted: "Set 1 · 4 kg", and Add saves the weight', (
    tester,
  ) async {
    final env = await open(tester, weighted: true);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
    }
    await startHold(tester);
    expect(
      onWatch(find.text(Strings.holdSetWeight(1, '4 kg'))),
      findsOneWidget,
    );
    await wait(tester, env.clock, 30);
    await tester.tap(find.bySemanticsLabel(Strings.stop));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(RegExp('^Add 0:30')));
    await settle(tester);
    final draft = (await db<EntryDetail?>(
      tester,
      () => env.r.entries.draftFor(env.exercise.id),
    ))!;
    expect(draft.setData, const [
      SetData.timed(durationSeconds: 30, weightKg: 4),
    ]);
    tidy(env);
  });

  testWidgets('in the background the goal alert is scheduled at the goal; '
      'back in front it is cancelled (TIME-7, TIME-12)', (tester) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 10);
    final start = DateTime(2026, 10, 12, 17).millisecondsSinceEpoch;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    expect(env.notifier.holdGoal?.at, start + 60000);
    expect(
      env.notifier.holdGoal?.title,
      Strings.holdGoalTitle('Plank', '1:00'),
    );
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    expect(env.notifier.holdGoal, isNull);
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("the notification's Stop stops the hold and shows the result "
      '(TIME-12, A96)', (tester) async {
    final env = await open(tester);
    await startHold(tester);
    await wait(tester, env.clock, 20);
    await tester.tap(find.bySemanticsLabel(Strings.minimize));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    env.notifier.taps.add(HoldTap.stop);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(env.container.read(holdProvider)?.isRunning, isFalse);
    expect(find.text(Strings.youHeld), findsOneWidget);
    expect(env.notifier.hold, isNull);
    tidy(env);
    await settle(tester);
  });

  testWidgets('a hold stored before the app was killed shows the stopwatch '
      'again at the right time (TIME-13, A97)', (tester) async {
    final start = DateTime(2026, 10, 12, 16, 59, 15).millisecondsSinceEpoch;
    final stored = Hold(
      exerciseId: 'ID',
      startedAtMillis: start,
      goalSeconds: 60,
      setNumber: 1,
    ).encode();
    final env = await open(tester, stored: stored, location: Routes.home);
    await tester.pump(const Duration(milliseconds: 400));
    expect(onWatch(find.text('0:45')), findsOneWidget);
    expect(onWatch(find.text(Strings.stop)), findsOneWidget);
    // Minimize lands on the exercise's Log.
    await tester.tap(find.bySemanticsLabel(Strings.minimize));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(Strings.fieldTime), findsOneWidget);
    tidy(env);
    await settle(tester);
  });

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      testWidgets('accessibility: the play and stop buttons, Stop, the Add '
          'buttons and Discard (44 dp, labelled, contrast; $look)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        Future<void> check() async {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(activatableButtonGuideline));
        }

        final env = await open(tester, theme: theme, mode: mode);
        expect(play(), findsOneWidget);
        await check();
        await startHold(tester);
        await wait(tester, env.clock, 62);
        await check();
        await tester.tap(find.bySemanticsLabel(Strings.minimize));
        await settle(tester);
        expect(find.bySemanticsLabel(Strings.stopStopwatch), findsOneWidget);
        await check();
        await tester.tap(find.bySemanticsLabel(Strings.stopStopwatch));
        await settle(tester);
        await check();
        tidy(env);
        await settle(tester);
        handle.dispose();
      });
    }
  }
}
