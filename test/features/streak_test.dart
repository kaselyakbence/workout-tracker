import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/features/streak/streak_pill.dart';
import 'package:workoutlog/shared/widgets/app_icon.dart';
import 'package:workoutlog/shared/widgets/flame_square.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s;

/// The sprint 4 streak profile (WIREFRAME_SAMPLE_DATA, appendix 1), today
/// Mon 12 Oct 2026 with Monday weeks: a 9-week run from 18 May to 13 Jul,
/// then the window 27 Jul to 12 Oct trained in 8 weeks, the last 4 in a
/// row, and this week still open.
Future<Exercise> seedStreak(TestRepos r) async {
  final squat = await r.exercises.create(name: 'Squat');
  final days = [
    for (var i = 0; i < 9; i++) LocalDate(2026, 5, 19).addDays(7 * i),
    for (final (m, d) in const [
      (7, 28),
      (8, 11),
      (8, 18),
      (9, 1),
      (9, 15),
      (9, 22),
      (9, 29),
      (10, 6),
    ])
      LocalDate(2026, m, d),
  ];
  for (final d in days) {
    await finished(r, squat, at(d.year, d.month, d.day, 8), [s(5, 100)]);
  }
  return squat;
}

Future<TestRepos> open(
  WidgetTester tester,
  String location, [
  Future<void> Function(TestRepos r)? seed,
]) async {
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async => seed?.call(r));
  await pumpApp(tester, db: r.db, clock: clock, location: location);
  await settle(tester);
  return r;
}

final pill = find.bySemanticsLabel(Strings.streakPillSemantics(4));

/// The sheet's 12 week dots, oldest first, as `filled`, `missed` or `ring`
/// (STREAK-12, STREAK-13).
List<String> dots(WidgetTester tester) {
  final circles = find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
        w.constraints ==
            BoxConstraints.tight(const Size.square(AppSize.streakDot)),
  );
  final t = tester.element(circles.first).tokens;
  return [
    for (final c in tester.widgetList<Container>(circles))
      switch (c.decoration! as BoxDecoration) {
        BoxDecoration(color: final c?, border: null) when c == t.primaryText =>
          'filled',
        BoxDecoration(color: final c?, border: null) when c == t.border =>
          'missed',
        BoxDecoration(color: null, border: Border(top: final b))
            when b.color == t.primaryText =>
          'ring',
        _ => 'other',
      },
  ];
}

/// A finished workout on the Monday of each of the 12 weeks up to today
/// (Mon 12 Oct 2026): the perfect streak (FIX-39a).
Future<void> seedPerfect(TestRepos r) async {
  final squat = await r.exercises.create(name: 'Squat');
  for (var i = 11; i >= 0; i--) {
    final d = LocalDate(2026, 10, 12).addDays(-7 * i);
    await finished(r, squat, at(d.year, d.month, d.day, 8), [s(5, 100)]);
  }
}

/// The scale the flame block is drawn at (the pulse, FIX-39c).
double flameScale(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.byType(FlameSquare),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getMaxScaleOnAxis();

/// Each sparkle's twinkle scale and drift (ANIM-4), in tree order: the
/// icon sits in a scale inside a translation.
List<(double, Offset)> sparkles(WidgetTester tester) => [
  for (final e in find.byWidgetPredicate(isMark(AppIcons.sparkle)).evaluate())
    () {
      final transforms = <Matrix4>[];
      e.visitAncestorElements((a) {
        if (a.widget case Transform(:final transform)) {
          transforms.add(transform);
        }
        return transforms.length < 2;
      });
      final [scale, move] = transforms;
      return (scale.storage[0], Offset(move.storage[12], move.storage[13]));
    }(),
];

/// Taps the scrim and lets the sheet close.
Future<void> closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(195, 120));
  await settle(tester);
}

bool Function(Widget) isMark(AppIconData icon) =>
    (w) => w is AppIcon && w.icon == icon;

void main() {
  group('pill (STREAK-10)', () {
    testWidgets('hidden while the streak is 0', (tester) async {
      await open(tester, Routes.home);
      expect(find.byType(StreakPill), findsOneWidget);
      expect(find.textContaining('week streak'), findsNothing);
    });

    testWidgets('a streak with only an older best is still 0: hidden', (
      tester,
    ) async {
      await open(tester, Routes.home, (r) async {
        final e = await r.exercises.create(name: 'Squat');
        for (final d in [1, 8, 15]) {
          await finished(r, e, at(2026, 6, d, 8), [s(5, 100)]);
        }
      });
      expect(find.textContaining('week streak'), findsNothing);
    });

    for (final (name, route) in [
      ('Home', Routes.home),
      ('Exercises', Routes.exercises),
      ('Cardio', Routes.cardio),
      ('Routines', Routes.routines),
      ('Tools', Routes.tools),
    ]) {
      testWidgets('"4 week streak" at the right end of the header on $name', (
        tester,
      ) async {
        await open(tester, route, seedStreak);
        expect(find.text('4 week streak'), findsOneWidget);
        expect(pill, findsOneWidget);
        final menu = tester.getRect(
          find.bySemanticsLabel(Strings.a11yOpenMenu),
        );
        final target = tester.getRect(pill);
        // A 44 dp target, 12 dp from the right edge (the header padding),
        // centred on the menu button's row.
        expect(target.height, 44);
        expect(target.right, 390 - 12);
        expect(target.center.dy, menu.center.dy);
        final text = tester.getRect(find.text('4 week streak'));
        expect(target.right - text.right, 14 + 1);
        // The sheet's centred flame, at the chip icon size (FIX-38c).
        final flame = find.descendant(of: pill, matching: find.byType(AppIcon));
        expect(tester.widget<AppIcon>(flame).icon, AppIcons.flameCentred);
        expect(tester.getSize(flame), const Size.square(AppSize.chipIcon));
        expect(tester.getCenter(flame).dy, closeTo(text.center.dy, 0.5));
      });
    }

    testWidgets('a week missed while the app was away ends the streak on '
        'resume', (tester) async {
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() => seedStreak(r));
      await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
      await settle(tester);
      expect(find.text('4 week streak'), findsOneWidget);
      // Back on Mon 26 Oct: the week of 12 Oct had no workout.
      clock.advance(const Duration(days: 14));
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(tester);
      expect(find.textContaining('week streak'), findsNothing);
    });

    testWidgets('not on sub-screens (A61)', (tester) async {
      await open(tester, Routes.toolsStatistics, seedStreak);
      expect(find.textContaining('week streak'), findsNothing);
    });
  });

  group('sheet (STREAK-11 to STREAK-13)', () {
    testWidgets('the pill opens it: current, best, 8 of 12, captions', (
      tester,
    ) async {
      await open(tester, Routes.home, seedStreak);
      await tester.tap(pill);
      await settle(tester);
      expect(find.bySemanticsLabel(Strings.streakDetails), findsOneWidget);
      expect(find.text('4 weeks'), findsOneWidget);
      expect(
        find.text('Current streak · at least 1 workout a week'),
        findsOneWidget,
      );
      expect(find.text('Best'), findsOneWidget);
      expect(find.text('9 weeks'), findsOneWidget);
      expect(find.text('LAST 12 WEEKS'), findsOneWidget);
      expect(find.text('8 of 12'), findsOneWidget);
      expect(find.text('12 weeks ago'), findsOneWidget);
      expect(find.text('This week'), findsOneWidget);
      // The dots' label, word for word from wireframe 40.
      expect(
        find.bySemanticsLabel(
          'Trained in 8 of the last 11 finished weeks, and the last 4 in a '
          'row. This week is still open.',
        ),
        findsOneWidget,
      );
      // Current under the flame block's row, best on the right.
      final current = tester.getRect(find.text('4 weeks'));
      final best = tester.getRect(find.text('9 weeks'));
      expect(best.center.dx, greaterThan(current.center.dx));
      expect(
        best.top,
        greaterThanOrEqualTo(tester.getRect(find.text('Best')).bottom),
      );
      // The captions sit under the outermost dots.
      expect(
        tester.getRect(find.text('12 weeks ago')).left,
        lessThan(tester.getRect(find.text('This week')).left),
      );
      // The scrim closes it.
      await tester.tapAt(const Offset(195, 120));
      await settle(tester);
      expect(find.text('8 of 12'), findsNothing);
    });

    testWidgets('a workout this week fills the open dot and counts', (
      tester,
    ) async {
      late Exercise squat;
      final r = await open(tester, Routes.home, (r) async {
        squat = await seedStreak(r);
      });
      await tester.tap(pill);
      await settle(tester);
      expect(find.text('8 of 12'), findsOneWidget);
      var drawn = dots(tester);
      expect(drawn, hasLength(12));
      expect(drawn.last, 'ring');
      expect(drawn.where((d) => d == 'filled'), hasLength(8));
      expect(drawn.where((d) => d == 'missed'), hasLength(3));
      await db(
        tester,
        () => finished(r, squat, at(2026, 10, 12, 9), [s(5, 100)]),
      );
      await settle(tester);
      expect(find.text('9 of 12'), findsOneWidget);
      expect(find.text('5 weeks'), findsOneWidget);
      drawn = dots(tester);
      expect(drawn.last, 'filled');
      expect(drawn.where((d) => d == 'filled'), hasLength(9));
      expect(drawn, isNot(contains('ring')));
      expect(
        find.bySemanticsLabel(
          'Trained in 9 of the last 12 weeks, and the last 5 in a row.',
        ),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(195, 120));
      await settle(tester);
      expect(find.text('5 week streak'), findsOneWidget);
    });

    testWidgets('the flame block is 52 dp, radius 16, flame centred (FIX-38)', (
      tester,
    ) async {
      await open(tester, Routes.home, seedStreak);
      await tester.tap(pill);
      await settle(tester);
      final block = find.byType(FlameSquare);
      expect(tester.getSize(block), const Size.square(52));
      final deco =
          tester
                  .widget<Container>(
                    find.descendant(
                      of: block,
                      matching: find.byType(Container),
                    ),
                  )
                  .decoration!
              as BoxDecoration;
      expect(deco.borderRadius, BorderRadius.circular(16));
      expect(deco.boxShadow, isNull); // no ring outside the perfect state
      final flame = find.descendant(of: block, matching: find.byType(AppIcon));
      expect(tester.widget<AppIcon>(flame).icon, AppIcons.flameCentred);
      expect(tester.getCenter(flame), tester.getCenter(block));
      // No perfect marks with this week open.
      expect(find.byWidgetPredicate(isMark(AppIcons.sparkle)), findsNothing);
      expect(find.byWidgetPredicate(isMark(AppIcons.star)), findsNothing);
    });
  });

  group('perfect streak (FIX-39)', () {
    testWidgets('12 of 12: ring, sparkles, star, accent counter, all filled; '
        'the dots fill in order once per opening', (tester) async {
      await open(tester, Routes.home, seedPerfect);
      await tester.tap(find.bySemanticsLabel(Strings.streakPillSemantics(12)));
      // The ticker counts from its first frame: 300 ms after it, dots 0
      // to 4 are filled and the last one not yet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 300));
      final early = dots(tester);
      expect(early.first, 'filled');
      expect(early.last, isNot('filled'));
      expect(flameScale(tester), 1);
      // The pulse: 560 to 860 ms, at its peak half-way.
      await tester.pump(const Duration(milliseconds: 410));
      expect(flameScale(tester), closeTo(1.06, 0.001));
      // The sparkles loop while the sheet is open, so it never settles:
      // pump past the pulse instead (ANIM-4).
      await tester.pump(const Duration(milliseconds: 600));
      expect(flameScale(tester), 1);
      final t = tester.element(find.byType(FlameSquare)).tokens;
      expect(dots(tester), List.filled(12, 'filled'));
      expect(find.text('12 of 12'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('12 of 12')).style!.color,
        t.primaryText,
      );
      expect(find.byWidgetPredicate(isMark(AppIcons.star)), findsOneWidget);
      expect(
        find.byWidgetPredicate(isMark(AppIcons.sparkle)),
        findsNWidgets(7),
      );
      final shadows =
          (tester
                      .widget<Container>(
                        find.descendant(
                          of: find.byType(FlameSquare),
                          matching: find.byType(Container),
                        ),
                      )
                      .decoration!
                  as BoxDecoration)
              .boxShadow!;
      expect(
        [for (final s in shadows) (s.color, s.spreadRadius)],
        [(t.primaryText, 6.0), (t.surface, 4.0)],
      );
      expect(
        find.bySemanticsLabel(Strings.perfectStreakDotsSemantics),
        findsOneWidget,
      );
      // Closed and opened again: it plays again from the start.
      await tester.tapAt(const Offset(195, 120));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.streakPillSemantics(12)));
      // The ticker counts from its first frame: 300 ms after it, dots 0
      // to 4 are filled and the last one not yet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 300));
      expect(dots(tester).last, isNot('filled'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(dots(tester), List.filled(12, 'filled'));
      await closeSheet(tester);
    });

    testWidgets('the sparkles twinkle and drift while the sheet is open, '
        'and stop when it closes (ANIM-4, FIX-42)', (tester) async {
      await open(tester, Routes.home, seedPerfect);
      await tester.tap(find.bySemanticsLabel(Strings.streakPillSemantics(12)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // Through the opening: every sparkle is still at rest.
      await tester.pump(const Duration(milliseconds: 900));
      expect(sparkles(tester), everyElement((1.0, Offset.zero)));
      // 1.2 s into the loop the sparkles differ in size and have moved.
      await tester.pump(const Duration(milliseconds: 1200));
      final moving = sparkles(tester);
      expect({for (final (scale, _) in moving) scale}.length, 7);
      expect(moving.where((m) => m.$2 != Offset.zero), hasLength(7));
      for (final (scale, offset) in moving) {
        expect(scale, inInclusiveRange(0.6, 1));
        expect(offset.distance, lessThanOrEqualTo(6.01));
      }
      expect(tester.binding.hasScheduledFrame, isTrue);
      // Closed: nothing is left ticking, so it settles.
      await closeSheet(tester);
      expect(find.byWidgetPredicate(isMark(AppIcons.sparkle)), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('reduced motion shows the end state at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester, Routes.home, seedPerfect);
      await tester.tap(find.bySemanticsLabel(Strings.streakPillSemantics(12)));
      await tester.pump();
      expect(dots(tester), List.filled(12, 'filled'));
      // No pulse: the block is drawn at scale 1 throughout.
      for (final ms in const [100, 300, 300, 300]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(dots(tester), List.filled(12, 'filled'));
        expect(flameScale(tester), 1);
      }
      // No loop either: the sparkles stay still and nothing ticks.
      await tester.pump(const Duration(seconds: 2));
      expect(sparkles(tester), everyElement((1.0, Offset.zero)));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('a 13-week streak with this week open is not perfect', (
      tester,
    ) async {
      await open(tester, Routes.home, (r) async {
        final squat = await r.exercises.create(name: 'Squat');
        for (var i = 13; i >= 1; i--) {
          final d = LocalDate(2026, 10, 12).addDays(-7 * i);
          await finished(r, squat, at(d.year, d.month, d.day, 8), [s(5, 100)]);
        }
      });
      await tester.tap(find.bySemanticsLabel(Strings.streakPillSemantics(13)));
      await settle(tester);
      expect(find.text('11 of 12'), findsOneWidget);
      expect(dots(tester).last, 'ring');
      expect(find.byWidgetPredicate(isMark(AppIcons.sparkle)), findsNothing);
    });
  });

  group('week start (STREAK-14, STREAK-15)', () {
    testWidgets('Settings offers Mon and Sun only; Sun moves the weeks', (
      tester,
    ) async {
      // Sun 4 Oct and Sat 10 Oct. Monday weeks: 28 Sep and 5 Oct, a
      // 2-week streak. Sunday weeks: both in the week of 4 Oct, and this
      // week (11 Oct) is open: 1 (Q31 cut Saturday).
      final r = await open(tester, Routes.settings, (r) async {
        final e = await r.exercises.create(name: 'Squat');
        await finished(r, e, at(2026, 10, 4, 8), [s(5, 100)]);
        await finished(r, e, at(2026, 10, 10, 8), [s(5, 100)]);
      });
      await reveal(tester, find.text('Sun'));
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Sat'), findsNothing);
      await tester.ensureVisible(find.text('Sun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sun'));
      await settle(tester);
      expect((await db(tester, r.settings.load)).weekStart, WeekStart.sun);
      ProviderScope.containerOf(
        tester.element(find.text('Sun')),
      ).read(routerProvider).go(Routes.home);
      await settle(tester);
      expect(find.text('1 week streak'), findsOneWidget);
      await db(tester, () => r.settings.setWeekStart(WeekStart.mon));
      await settle(tester);
      expect(find.text('2 week streak'), findsOneWidget);
    });
  });
}
