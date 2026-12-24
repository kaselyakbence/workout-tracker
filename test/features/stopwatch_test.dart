import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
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
    FakeTimerNotifier? notifier,
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final sound = FakeAlertSound();
    notifier ??= FakeTimerNotifier(allowed: true);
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

  /// Taps play and lets the stopwatch's route come in: at "3" (TIME-15).
  Future<void> tapPlay(WidgetTester tester) async {
    await tester.tap(play());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// [tapPlay], then the 3 second lead-in: the hold is at 0:00.
  Future<void> startHold(WidgetTester tester, FakeClock clock) async {
    await tapPlay(tester);
    await wait(tester, clock, 3);
  }

  Future<void> background(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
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
    await startHold(tester, env.clock);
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
      DateTime(2026, 10, 12, 17, 0, 3).millisecondsSinceEpoch,
      reason: 'the end of the countdown (TIME-20)',
    );
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
    expect(env.notifier.hold, isNull);
  });

  testWidgets('three beeps, then the goal sound at once; overtime reads '
      '"+0:02" and "Goal reached" (TIME-7, board 140)', (tester) async {
    final env = await open(tester);
    await startHold(tester, env.clock);
    env.sound.beeps = 0; // 3, 2, 1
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
    await startHold(tester, env.clock);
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
    await startHold(tester, env.clock);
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
    await startHold(tester, env.clock);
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

  testWidgets('no goal: "No target", the one-minute ring, no goal sound, only '
      'what was held (TIME-9, board 144)', (tester) async {
    final env = await open(tester, goal: 0);
    await startHold(tester, env.clock);
    expect(onWatch(find.text(Strings.noTarget)), findsOneWidget);
    expect(find.text(Strings.ringIsOneMinute), findsOneWidget);
    env.sound.beeps = 0; // 3, 2, 1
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
    await startHold(tester, env.clock);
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
    await startHold(tester, env.clock);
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
    await startHold(tester, env.clock);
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
    await startHold(tester, env.clock);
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

  group('editing an earlier set while the hold is on (FIX-33)', () {
    /// Set 1 at 4 kg, then a hold for set 2 with set 1 in the cards at 6.
    Future<Env> editing(WidgetTester tester) async {
      final env = await open(tester, weighted: true, autoStart: false);
      await db(
        tester,
        () => env.r.entries.addDraftSet(
          exerciseId: env.exercise.id,
          set: const SetData.timed(durationSeconds: 60, weightKg: 4),
          performedAt: at(2026, 10, 12, 16),
        ),
      );
      await settle(tester);
      // The hold is at 1 kg.
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await startHold(tester, env.clock);
      await wait(tester, env.clock, 30);
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel(Strings.editSet(1)));
      await tester.pump();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
        await tester.pump();
      }
      return env;
    }

    Finder card(String kg) =>
        find.bySemanticsLabel(RegExp('^Weight .*\\b$kg\\.'));

    Future<void> add(WidgetTester tester, Env env) async {
      env.notifier.taps.add(HoldTap.stop);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Add 0:30')));
      await settle(tester);
    }

    Future<List<double?>> weights(WidgetTester tester, Env env) async => [
      for (final s in (await db(
        tester,
        () => env.r.entries.draftFor(env.exercise.id),
      ))!.setData)
        s.weightKg,
    ];

    testWidgets('leaves the weight of the hold alone; Cancel shows it again', (
      tester,
    ) async {
      final env = await editing(tester);
      expect(card('6'), findsOneWidget);
      expect(env.container.read(holdProvider)?.weightKg, 1);
      await tester.tap(find.text(Strings.cancel));
      await tester.pump();
      expect(card('1'), findsOneWidget);
      await add(tester, env);
      expect(await weights(tester, env), [4, 1]);
      tidy(env);
    });

    testWidgets('keeps its values when the hold is added', (tester) async {
      final env = await editing(tester);
      await add(tester, env);
      expect(card('6'), findsOneWidget);
      await tester.tap(find.text(Strings.saveSet(1)));
      await settle(tester);
      expect(await weights(tester, env), [6, 1]);
      tidy(env);
    });
  });

  testWidgets('in the background the goal alert is scheduled at the goal; '
      'back in front it is cancelled (TIME-7, TIME-12)', (tester) async {
    final env = await open(tester);
    await startHold(tester, env.clock);
    await wait(tester, env.clock, 10);
    final start = DateTime(2026, 10, 12, 17, 0, 3).millisecondsSinceEpoch;
    await background(tester);
    expect(env.notifier.holdGoal?.at, start + 60000);
    expect(
      env.notifier.holdGoal?.title,
      Strings.holdGoalTitle('Plank', '1:00'),
    );
    await foreground(tester);
    expect(env.notifier.holdGoal, isNull);
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("the notification's Stop stops the hold and shows the result "
      '(TIME-12, A96)', (tester) async {
    final env = await open(tester);
    await startHold(tester, env.clock);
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

  group('the lead-in (TIME-15 to TIME-20 (sprint 9))', () {
    final realStart = DateTime(2026, 10, 12, 17, 0, 3).millisecondsSinceEpoch;

    testWidgets('3, 2, 1 with "Get ready", then 0:00: a beep each and a '
        'longer one, no ad, awake (boards 181, 182)', (tester) async {
      final env = await open(
        tester,
        ads: FakeAdsGateway(
          banners: [
            const BannerReady(heightDp: 56, creative: AdCreative.first),
          ],
        ),
      );
      await tapPlay(tester);
      expect(onWatch(find.text('3')), findsOneWidget);
      expect(find.text(Strings.getReady), findsOneWidget);
      expect(onWatch(find.text(Strings.holdOf('1:00'))), findsOneWidget);
      expect(find.text(Strings.startNow), findsOneWidget);
      expect(onWatch(find.text(Strings.cancel)), findsOneWidget);
      expect(find.text(Strings.stop), findsNothing);
      expect(find.byKey(const ValueKey('fakeBanner')), findsNothing);
      expect(env.awake.on, isTrue);
      expect(env.sound.beeps, 1);
      await wait(tester, env.clock, 1);
      expect(onWatch(find.text('2')), findsOneWidget);
      expect(env.sound.beeps, 2);
      await wait(tester, env.clock, 1);
      expect(onWatch(find.text('1')), findsOneWidget);
      expect((env.sound.beeps, env.sound.startBeeps), (3, 0));
      expect(env.notifier.hold, isNull, reason: 'not before the start');
      await wait(tester, env.clock, 1);
      expect(onWatch(find.text('0:00')), findsOneWidget);
      expect(find.text(Strings.getReady), findsNothing);
      expect(find.text(Strings.startNow), findsNothing);
      expect(find.text(Strings.stop), findsOneWidget);
      expect((env.sound.beeps, env.sound.startBeeps), (3, 1));
      expect(env.notifier.hold?.startedAt, realStart);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('no goal reads "No target"; it beeps all the same', (
      tester,
    ) async {
      final env = await open(tester, goal: 0);
      await tapPlay(tester);
      expect(onWatch(find.text(Strings.noTarget)), findsOneWidget);
      expect(find.text(Strings.ringIsOneMinute), findsNothing);
      await wait(tester, env.clock, 3);
      expect((env.sound.beeps, env.sound.startBeeps), (3, 1));
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('Start now starts at once, and everything counts from it', (
      tester,
    ) async {
      final env = await open(tester, weighted: true);
      await tapPlay(tester);
      await wait(tester, env.clock, 1);
      await tester.tap(find.text(Strings.startNow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(onWatch(find.text('0:00')), findsOneWidget);
      expect((env.sound.beeps, env.sound.startBeeps), (2, 1));
      expect(env.notifier.hold?.startedAt, realStart - 2000);
      await wait(tester, env.clock, 5);
      expect(onWatch(find.text('0:05')), findsOneWidget);
      expect((env.sound.beeps, env.sound.startBeeps), (2, 1));
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('Cancel closes the stopwatch: nothing saved, no result, and '
        'the rest timer stays off (TIME-18)', (tester) async {
      final env = await open(tester);
      env.container.read(restTimerProvider.notifier).toggle(restSeconds: 90);
      await tapPlay(tester);
      await wait(tester, env.clock, 1);
      await tester.tap(onWatch(find.text(Strings.cancel)));
      await settle(tester);
      expect(find.byType(StopwatchScreen), findsNothing);
      expect(find.text(Strings.youHeld), findsNothing);
      expect(env.container.read(holdProvider), isNull);
      expect(env.awake.on, isFalse);
      expect(
        env.container
            .read(restTimerProvider)
            .isTicking(env.clock.now().millisecondsSinceEpoch),
        isFalse,
      );
      await wait(tester, env.clock, 5);
      expect((env.sound.beeps, env.sound.startBeeps), (2, 0));
      expect(env.notifier.hold, isNull);
      expect(
        await db<EntryDetail?>(
          tester,
          () => env.r.entries.draftFor(env.exercise.id),
        ),
        isNull,
      );
      expect(play(), findsOneWidget, reason: 'ready for another try');
    });

    testWidgets('system Back minimizes: the card counts down with a cancel '
        'cross, then up with the stop square (TIME-19, board 183)', (
      tester,
    ) async {
      final env = await open(tester);
      await tapPlay(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(StopwatchScreen), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(
        find.text(Strings.startingInOf(3, Strings.holdOf('1:00'))),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(Strings.cancelStart), findsOneWidget);
      expect(
        tester.getSemantics(find.text(Strings.addSet)),
        isSemantics(isEnabled: false),
      );
      await wait(tester, env.clock, 1);
      expect(
        find.text(Strings.startingInOf(2, Strings.holdOf('1:00'))),
        findsOneWidget,
      );
      await wait(tester, env.clock, 2);
      expect(find.text('0:00'), findsOneWidget);
      expect(find.text(Strings.holdOf('1:00')), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.stopStopwatch), findsOneWidget);
      tidy(env);
      await settle(tester);
    });

    testWidgets("the card's cross cancels: no stopwatch, no result (A156)", (
      tester,
    ) async {
      final env = await open(tester, goal: 0);
      await tapPlay(tester);
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await settle(tester);
      expect(
        find.text(Strings.startingInOf(3, Strings.noTarget)),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel(Strings.cancelStart));
      await settle(tester);
      expect(env.container.read(holdProvider), isNull);
      expect(find.byType(StopwatchScreen), findsNothing);
      expect(
        tester.getSemantics(find.text(Strings.addSet)),
        isSemantics(isEnabled: true),
      );
    });

    testWidgets('left during the countdown: the goal alert is scheduled from '
        'the real start, and the hold is running on return (TIME-20)', (
      tester,
    ) async {
      final env = await open(tester);
      await tapPlay(tester);
      await wait(tester, env.clock, 1);
      await background(tester);
      expect(env.notifier.holdGoal?.at, realStart + 60000);
      expect(env.notifier.hold, isNull);
      final beeps = env.sound.beeps;
      // The app's timer shows the notification at the real start (Q104);
      // no beeps play in the background, as before the goal.
      await wait(tester, env.clock, 2);
      expect(env.notifier.hold?.startedAt, realStart);
      expect((env.sound.beeps, env.sound.startBeeps), (beeps, 0));
      await wait(tester, env.clock, 8);
      await foreground(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(onWatch(find.text('0:08')), findsOneWidget);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('killed during the countdown: it goes on after the restart', (
      tester,
    ) async {
      final stored = Hold(
        exerciseId: 'ID',
        startedAtMillis: DateTime(
          2026,
          10,
          12,
          17,
          0,
          2,
        ).millisecondsSinceEpoch,
        goalSeconds: 60,
        setNumber: 1,
      ).encode();
      final env = await open(tester, stored: stored, location: Routes.home);
      await tester.pump(const Duration(milliseconds: 400));
      expect(onWatch(find.text('2')), findsOneWidget);
      await wait(tester, env.clock, 2);
      expect(onWatch(find.text('0:00')), findsOneWidget);
      tidy(env);
      await settle(tester);
    });

    testWidgets('the very first hold asks for notifications first; the 3 '
        'seconds start after the answer (A155)', (tester) async {
      final answer = Completer<void>();
      final env = await open(tester, notifier: _AskingNotifier(answer.future));
      await tester.tap(play());
      await tester.pump();
      expect(env.container.read(holdProvider), isNull);
      expect(find.byType(StopwatchScreen), findsNothing);
      expect(env.sound.beeps, 0);
      // The question lies over the app, and the answer arrives before the
      // app counts as in front again: the first beep sounds all the same.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await wait(tester, env.clock, 10);
      answer.complete();
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(onWatch(find.text('3')), findsOneWidget);
      expect(
        env.container.read(holdProvider)?.startedAtMillis,
        realStart + 10000,
      );
      expect(env.sound.beeps, 1);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('with reduced motion the ring steps once a second', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final env = await open(tester);
      await tapPlay(tester);
      double ring() => tester
          .widget<TweenAnimationBuilder<double>>(
            onWatch(find.byType(TweenAnimationBuilder<double>)),
          )
          .tween
          .end!;
      expect(ring(), -3);
      await tester.pump(const Duration(milliseconds: 500));
      expect(ring(), -3);
      await wait(tester, env.clock, 1);
      expect(ring(), -2);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });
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
        await tapPlay(tester);
        await check(); // the lead-in: Start now and Cancel
        await tester.tap(find.bySemanticsLabel(Strings.minimize));
        await settle(tester);
        expect(find.bySemanticsLabel(Strings.cancelStart), findsOneWidget);
        await check();
        await tester.tap(find.text('3'));
        await settle(tester);
        await wait(tester, env.clock, 65);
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

  testWidgets('after the phone slept the beeps and the goal sound are on time', (
    tester,
  ) async {
    // in stopwatch_test.dart, with its open/startHold/wait/background/foreground/tidy helpers
    final env = await open(tester, goal: 120);
    await startHold(tester, env.clock);
    await wait(tester, env.clock, 20);
    await background(tester);
    env.clock.advance(
      const Duration(seconds: 60),
    ); // deep sleep: no pump, Dart timers stand still
    await foreground(tester);
    env.sound.beeps = 0;
    await wait(tester, env.clock, 41);
    // Today: beeps 0, plays 0 (and one stray beep about a minute later).
    expect(env.sound.beeps, 3);
    expect(env.sound.plays, 1);
    tidy(env);
    await tester.pump(const Duration(seconds: 1));
  });

  group('Finish exercise while its stopwatch is on (A189)', () {
    Future<Env> withSet(WidgetTester tester) async {
      final env = await open(tester, autoStart: false);
      await db(
        tester,
        () => env.r.entries.addDraftSet(
          exerciseId: env.exercise.id,
          set: const SetData.timed(durationSeconds: 60),
          performedAt: at(2026, 10, 12, 16),
        ),
      );
      await settle(tester);
      return env;
    }

    Future<EntryDetail?> draft(WidgetTester tester, Env env) =>
        db(tester, () => env.r.entries.draftFor(env.exercise.id));

    testWidgets('in the lead-in it is cancelled: no beep, no hold after', (
      tester,
    ) async {
      final env = await withSet(tester);
      await tapPlay(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
      await wait(tester, env.clock, 4);
      expect(await draft(tester, env), isNull);
      expect(env.container.read(holdProvider), isNull);
      expect(env.sound.startBeeps, 0);
    });

    testWidgets('with time on it the stopwatch opens and nothing is '
        'finished', (tester) async {
      final env = await withSet(tester);
      await startHold(tester, env.clock);
      await wait(tester, env.clock, 20);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(StopwatchScreen), findsNothing);
      await tester.tap(find.text(Strings.finishExercise));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(StopwatchScreen), findsOneWidget);
      expect(onWatch(find.text('0:20')), findsOneWidget);
      expect(await draft(tester, env), isNotNull);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('Save as finished on Home does the same', (tester) async {
      final env = await withSet(tester);
      await startHold(tester, env.clock);
      await wait(tester, env.clock, 20);
      env.container.read(routerProvider).go(Routes.home);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester);
      await tester.tap(find.text('Unfinished: Plank'));
      await settle(tester);
      await tester.tap(find.text(Strings.saveAsFinished));
      await settle(tester);
      expect(find.byType(StopwatchScreen), findsOneWidget);
      expect(await draft(tester, env), isNotNull);
      tidy(env);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}

/// A phone that has not been asked yet: the question stays open until
/// [answer].
class _AskingNotifier extends FakeTimerNotifier {
  _AskingNotifier(this.answer);

  final Future<void> answer;

  @override
  Future<bool> requestNotifications() async {
    await answer;
    return super.requestNotifications();
  }
}
