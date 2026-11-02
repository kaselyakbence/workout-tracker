import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/finish_celebration.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/finish_motion.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Phase W6: the finish celebrations (FIX-44, ANIM-1, ANIM-2, ANIM-10;
/// storyboards 97 and 98).
void main() {
  late List<String> haptics;

  setUp(() => haptics = []);

  void recordHaptics(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Finder painter() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is FinishPainter,
  );
  FinishFrame frame(WidgetTester tester) =>
      (tester.widget<CustomPaint>(painter()).painter! as FinishPainter).frame;

  Future<ProviderContainer> home(WidgetTester tester, {FakeAdsGateway? ads}) =>
      pumpApp(tester, location: Routes.home, ads: ads);

  void play(
    ProviderContainer c,
    FinishKind kind, {
    String? routineName = 'Push day',
  }) => c
      .read(finishCelebrationProvider.notifier)
      .play(kind, routineName: routineName);

  group('finish exercise (ANIM-1)', () {
    testWidgets('one 800 ms streak in the primary colour, a tick, then gone', (
      tester,
    ) async {
      recordHaptics(tester);
      final c = await home(tester);
      expect(painter(), findsNothing);
      play(c, FinishKind.exercise);
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      await tester.pump(const Duration(milliseconds: 350));
      final s = frame(tester).streak!;
      expect(s.width, 3);
      expect(s.tail, greaterThan(0));
      final p = tester.widget<CustomPaint>(painter()).painter! as FinishPainter;
      expect(p.color, AppTokens.cobaltDark.primary);
      expect(find.byKey(const ValueKey('finishCheck')), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      expect(painter(), findsNothing);
      expect(haptics, hasLength(1));
    });

    testWidgets('never blocks input: the menu opens mid-streak', (
      tester,
    ) async {
      final c = await home(tester);
      play(c, FinishKind.exercise);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pump(const Duration(milliseconds: 100));
      expect(painter(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(Strings.navSettings), findsOneWidget);
    });

    testWidgets('it stops above the ad strip (ADS: the slot is below)', (
      tester,
    ) async {
      final c = await home(
        tester,
        ads: FakeAdsGateway(
          banners: [
            const BannerReady(heightDp: 56, creative: AdCreative.first),
          ],
        ),
      );
      await settle(tester);
      final gap = tester.getTopLeft(
        find.byKey(const ValueKey('bannerSeparator')),
      );
      play(c, FinishKind.exercise);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getBottomLeft(painter()).dy, gap.dy);
      expect(tester.getTopLeft(painter()).dy, 0);
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion: a 200 ms outline flash, no streak', (
      tester,
    ) async {
      reduceMotion(tester);
      recordHaptics(tester);
      final c = await home(tester);
      play(c, FinishKind.exercise);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(frame(tester).streak, isNull);
      expect(frame(tester).outline, closeTo(1, 0.01));
      expect(haptics, hasLength(1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(painter(), findsNothing);
    });
  });

  group('finish routine (ANIM-2)', () {
    testWidgets('two laps, then the check and "Push day done"; double '
        'haptic', (tester) async {
      recordHaptics(tester);
      final c = await home(tester);
      play(c, FinishKind.routine);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(frame(tester).streak!.width, 5);
      expect(find.byKey(const ValueKey('finishCheck')), findsNothing);
      expect(haptics, [
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.byKey(const ValueKey('finishCheck')), findsOneWidget);
      expect(find.text(Strings.routineDone('Push day')), findsOneWidget);
      // Neither a tap target nor a semantics node.
      expect(find.bySemanticsLabel('Push day done'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.byKey(const ValueKey('finishCheck')), findsNothing);
    });

    testWidgets('a run whose routine is gone says "Workout done"', (
      tester,
    ) async {
      final c = await home(tester);
      play(c, FinishKind.routine, routineName: null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.text(Strings.workoutDone), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion: the check and the name fade in, no streak', (
      tester,
    ) async {
      reduceMotion(tester);
      final c = await home(tester);
      play(c, FinishKind.routine);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(frame(tester).streak, isNull);
      expect(frame(tester).edgeGlow, 0);
      expect(find.byKey(const ValueKey('finishCheck')), findsOneWidget);
      final fade = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('finishCheck')),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(fade.opacity, closeTo(0.5, 0.02));
      await tester.pumpAndSettle();
      expect(painter(), findsNothing);
    });
  });

  group('finishEntry picks the celebration (FIX-44)', () {
    Future<(TestRepos, ProviderContainer)> open(
      WidgetTester tester,
      String Function(Map<String, String> ids) route, {
      bool run = true,
    }) async {
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      final ids = (await tester.runAsync(() async {
        final bench = await r.exercises.create(name: 'Bench');
        final fly = await r.exercises.create(name: 'Fly');
        final push = await r.routines.create(
          name: 'Push day',
          exerciseIds: [bench.id, fly.id],
        );
        // Well before the clock's 17:00 in any zone.
        if (run) await r.runs.start(push.id, at: at(2026, 10, 12, 8));
        return {'Bench': bench.id, 'Fly': fly.id};
      }))!;
      final c = await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        location: route(ids),
      );
      await settle(tester);
      return (r, c);
    }

    Future<void> logAndFinish(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
    }

    testWidgets('an exercise outside a run: the exercise streak', (
      tester,
    ) async {
      final (_, c) = await open(
        tester,
        (ids) => Routes.exercise(ids['Bench']!),
        run: false,
      );
      await logAndFinish(tester);
      expect(c.read(finishCelebrationProvider)?.kind, FinishKind.exercise);
      c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('in a run: the exercise streak, then the routine one for '
        'the last exercise', (tester) async {
      final (_, c) = await open(
        tester,
        (ids) => Routes.exerciseInRun(ids['Bench']!),
      );
      await logAndFinish(tester);
      expect(c.read(finishCelebrationProvider)?.kind, FinishKind.exercise);
      // Finish opened Fly, the last one to do.
      await logAndFinish(tester);
      final last = c.read(finishCelebrationProvider)!;
      expect(last.kind, FinishKind.routine);
      expect(last.routineName, 'Push day');
      expect(last.seq, 2);
      c.read(restTimerProvider.notifier).reset();
    });
  });
}
