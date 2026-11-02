import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/shared/widgets/app_fab.dart';

import '../helpers/pump_app.dart';
import 'swipe_convention_test.dart'
    show hardRight, location, openAt, seedCardio, soft;

/// The static header, the page bar and the shared + of the five swipe
/// pages (NAV-19 to NAV-26, FIX-26, FIX-27, FIX-34; screen 54).

/// The page bar's segments, in order.
Finder segments() => find.byWidgetPredicate(
  (w) =>
      w is Container &&
      w.constraints?.minHeight == AppSize.pageBarSegment &&
      w.constraints?.maxHeight == AppSize.pageBarSegment,
);

Color segmentColor(WidgetTester tester, int i) =>
    (tester.widget<Container>(segments().at(i)).decoration! as BoxDecoration)
        .color!;

/// The pages in loop order with their + label (null: no +).
const loop = [
  (Routes.home, Strings.navHome, null),
  (Routes.exercises, Strings.navExercises, Strings.newExercise),
  (Routes.cardio, Strings.navCardio, Strings.newCardioActivity),
  (Routes.routines, Strings.navRoutines, Strings.newRoutine),
  (Routes.tools, Strings.navTools, null),
];

double fabOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: find.byType(AppFab), matching: find.byType(Opacity)),
    )
    .opacity;

void main() {
  testWidgets('each page lights its own segment and labels its + '
      '(NAV-23, NAV-24)', (tester) async {
    final env = await openAt(tester, (_) => Routes.home, seed: seedCardio);
    const tokens = AppTokens.dark;
    Rect? fabRect;
    for (final (i, (route, title, add)) in loop.indexed) {
      expect(location(env.c), route);
      expect(find.text(title), findsOneWidget, reason: route);
      expect(find.bySemanticsLabel('Page ${i + 1} of 5'), findsOneWidget);
      expect(segments(), findsNWidgets(5));
      for (var s = 0; s < 5; s++) {
        expect(
          segmentColor(tester, s),
          s == i ? tokens.primaryText : tokens.border,
          reason: '$route segment $s',
        );
      }
      if (add == null) {
        expect(find.byType(AppFab).hitTestable(), findsNothing, reason: route);
        expect(fabOpacity(tester), 0, reason: route);
      } else {
        // The FAB's tooltip is its TalkBack label.
        expect(find.byTooltip(add).hitTestable(), findsOneWidget);
        expect(fabOpacity(tester), 1, reason: route);
        // One + in one place on all three pages.
        final rect = tester.getRect(find.byType(AppFab));
        fabRect ??= rect;
        expect(rect, fabRect, reason: route);
        expect(rect.right, 390 - 20);
        expect(rect.width, 60);
      }
      await soft(tester, -260);
    }
  });

  testWidgets('the page bar sits under the 64 dp header: 5 segments, 4 high, '
      '20 in, 4 apart (NAV-21, NAV-23)', (tester) async {
    await openAt(tester, (_) => Routes.cardio, seed: seedCardio);
    final rects = [
      for (var i = 0; i < 5; i++) tester.getRect(segments().at(i)),
    ];
    for (final r in rects) {
      expect(r.top, AppSize.appBarHeight);
      expect(r.height, 4);
      expect(r.width, closeTo((350 - 4 * 4) / 5, 0.01));
    }
    expect(rects.first.left, 20);
    expect(rects.last.right, 390 - 20);
    for (var i = 1; i < 5; i++) {
      expect(rects[i].left - rects[i - 1].right, closeTo(4, 0.01));
    }
    // Title 24/700 after the 44 dp menu button: 12 + 44 + 8 in.
    expect(tester.getTopLeft(find.text(Strings.navCardio)).dx, 64);
    // The body starts under the bar's 10 dp row: the search row (4 above,
    // 48 high, 6 below, FIX-35) and the list's 6 dp padding.
    final card = find.ancestor(
      of: find.text('Stairmaster'),
      matching: find.byType(Material),
    );
    expect(tester.getRect(card.first).top, 64 + 10 + 4 + 48 + 6 + 6);
  });

  testWidgets('during a swipe only the body slides: header and + stay, the '
      'title cross-fades, one segment is lit (NAV-21 to NAV-23, FIX-37)', (
    tester,
  ) async {
    await openAt(tester, (_) => Routes.exercises, seed: seedCardio);
    final menu = find.bySemanticsLabel(Strings.a11yOpenMenu);
    final menuRect = tester.getRect(menu);
    final fabRect = tester.getRect(find.byType(AppFab));
    final titleRect = tester.getRect(find.text(Strings.navExercises));
    final search = find.text(Strings.searchExercises);
    final searchLeft = tester.getTopLeft(search).dx;

    // A third of the way to Cardio, finger still down.
    final g = await tester.startGesture(const Offset(330, 500));
    await g.moveBy(const Offset(-20, 0)); // past the drag slop
    await tester.pump();
    await g.moveBy(const Offset(-130, 0));
    await tester.pump();

    expect(tester.getRect(menu), menuRect);
    expect(tester.getRect(find.byType(AppFab)), fabRect);
    expect(fabOpacity(tester), 1, reason: 'both pages have a +');
    expect(tester.getTopLeft(search).dx, lessThan(searchLeft - 100));
    double opacityOf(String title) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(title),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    // Before the halfway point the old title stays, in place and whole.
    expect(tester.getRect(find.text(Strings.navExercises)), titleRect);
    expect(opacityOf(Strings.navExercises), 1);
    expect(find.text(Strings.navCardio), findsNothing);
    // Only the page most on screen is lit, never half (FIX-37a).
    void litOnly(int page) {
      for (var i = 0; i < 5; i++) {
        expect(
          segmentColor(tester, i),
          i == page ? AppTokens.dark.primaryText : AppTokens.dark.border,
          reason: 'segment $i',
        );
      }
    }

    litOnly(1);
    expect(find.bySemanticsLabel('Page 2 of 5'), findsOneWidget);

    // Two thirds: past the halfway point the two titles truly cross-fade
    // in the same place over 220 ms (ANIM-8).
    await g.moveBy(const Offset(-130, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getTopLeft(find.text(Strings.navCardio)), titleRect.topLeft);
    expect(
      tester.getTopLeft(find.text(Strings.navExercises)),
      titleRect.topLeft,
    );
    expect(opacityOf(Strings.navCardio), inExclusiveRange(0.2, 0.95));
    expect(opacityOf(Strings.navExercises), inExclusiveRange(0.05, 0.8));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text(Strings.navExercises), findsNothing);
    expect(opacityOf(Strings.navCardio), 1);
    litOnly(2);
    expect(find.bySemanticsLabel('Page 3 of 5'), findsOneWidget);
    await g.up();
    await settle(tester);
    expect(find.text(Strings.navCardio), findsOneWidget);
    expect(find.text(Strings.navExercises), findsNothing);
    expect(segmentColor(tester, 2), AppTokens.dark.primaryText);
  });

  testWidgets('one segment is lit at every swipe offset, both ways, and it '
      'switches at the halfway point (FIX-37a)', (tester) async {
    await openAt(tester, (_) => Routes.exercises, seed: seedCardio);
    final controller = tester
        .widget<PageView>(find.byType(PageView).first)
        .controller!;
    void check(String where) {
      final page = controller.page!;
      final lit = [
        for (var i = 0; i < 5; i++)
          if (segmentColor(tester, i) == AppTokens.dark.primaryText) i,
      ];
      final others = [
        for (var i = 0; i < 5; i++)
          if (!lit.contains(i)) segmentColor(tester, i),
      ];
      expect(lit, [page.floor() + (page % 1 >= 0.5 ? 1 : 0)], reason: where);
      expect(others, everyElement(AppTokens.dark.border), reason: where);
      expect(
        find.bySemanticsLabel('Page ${lit.single + 1} of 5'),
        findsOneWidget,
        reason: where,
      );
    }

    // Towards Cardio and back, finger down, in 10 dp steps.
    // The right sweep starts past the 24 dp menu edge (hard right).
    for (final (start, dir) in const [(380.0, -1.0), (28.0, 1.0)]) {
      final g = await tester.startGesture(Offset(start, 500));
      await g.moveBy(Offset(20 * dir, 0)); // past the drag slop
      await tester.pump();
      final from = controller.page!;
      var crossed = false;
      for (var dx = 10; dx <= 340; dx += 10) {
        await g.moveBy(Offset(10 * dir, 0));
        await tester.pump();
        check('${dir < 0 ? 'left' : 'right'} $dx dp, page ${controller.page}');
        if ((controller.page! - from).abs() >= 0.5) crossed = true;
      }
      expect(crossed, isTrue, reason: 'the sweep passes the halfway point');
      await g.moveBy(Offset(-340 * dir, 0)); // back where it started
      await g.up();
      await settle(tester);
      check('settled');
      if (dir < 0) {
        // Leave from Cardio for the sweep back towards Exercises.
        await soft(tester, -260);
        expect(controller.page, 2);
      }
    }
  });

  testWidgets('the + fades towards Home and Tools', (tester) async {
    await openAt(tester, (_) => Routes.exercises, seed: seedCardio);
    final g = await tester.startGesture(const Offset(60, 500));
    await g.moveBy(const Offset(20, 0));
    await tester.pump();
    await g.moveBy(const Offset(170, 0));
    await tester.pump();
    expect(fabOpacity(tester), inExclusiveRange(0.2, 0.8));
    await g.moveBy(const Offset(60, 0)); // past half way
    await g.up();
    await settle(tester);
    expect(fabOpacity(tester), 0);
    expect(find.byType(AppFab).hitTestable(), findsNothing);
  });

  testWidgets('the + does what the page it sits on does', (tester) async {
    final env = await openAt(tester, (_) => Routes.cardio, seed: seedCardio);
    await tester.tap(find.byTooltip(Strings.newCardioActivity));
    await settle(tester);
    expect(find.text(Strings.fieldsToLog), findsOneWidget, reason: 'sheet');
    await tester.tap(find.text(Strings.cancel));
    await settle(tester);

    await soft(tester, -260);
    expect(location(env.c), Routes.routines);
    await tester.tap(find.byTooltip(Strings.newRoutine));
    await settle(tester);
    expect(location(env.c), Routes.newRoutine);
  });

  testWidgets('the first-run empty pages show the page bar and no + '
      '(NAV-25)', (tester) async {
    final env = await openAt(tester, (_) => Routes.home);
    for (final (i, (route, _, _)) in loop.indexed) {
      expect(location(env.c), route);
      expect(find.bySemanticsLabel('Page ${i + 1} of 5'), findsOneWidget);
      expect(find.byType(AppFab).hitTestable(), findsNothing, reason: route);
      await soft(tester, -260);
    }
  });

  testWidgets('Settings opens from the menu over the page, with a back arrow '
      'and no page bar, and closes back to it (NAV-20, NAV-26, FIX-26)', (
    tester,
  ) async {
    final env = await openAt(tester, (_) => Routes.routines);
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppDrawer),
        matching: find.text(Strings.navSettings),
      ),
    );
    await settle(tester);
    expect(location(env.c), Routes.settings);
    expect(find.bySemanticsLabel(Strings.a11yOpenMenu), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Page \d of 5$')), findsNothing);
    expect(find.byType(AppFab), findsNothing);

    // A soft swipe does nothing; the back arrow returns to Routines.
    await soft(tester, 260);
    expect(location(env.c), Routes.settings);
    await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
    await settle(tester);
    expect(location(env.c), Routes.routines);

    // The hard right goes back too, like every sub-screen (NAV-12).
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppDrawer),
        matching: find.text(Strings.navSettings),
      ),
    );
    await settle(tester);
    await hardRight(tester);
    expect(location(env.c), Routes.routines);
  });
}
