import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/animated_rows.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';
import 'package:workoutlog/shared/widgets/segmented_tabs.dart';

import '../../features/log_test.dart' show openLog, stopTimer;
import '../../helpers/pump_app.dart';
import '../../helpers/test_db.dart';

/// Phase W7: switches, segments and buttons (ANIM-7), a new set (ANIM-6)
/// and a deleted row (ANIM-9), all on the shared durations (ANIM-10).
void main() {
  Future<void> host(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  group('switch (ANIM-7)', () {
    double knobX(WidgetTester tester) =>
        tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).alignment
            is Alignment
        ? tester
              .getCenter(
                find.descendant(
                  of: find.byType(AnimatedAlign),
                  matching: find.byType(AnimatedContainer),
                ),
              )
              .dx
        : 0;

    Widget toggle() {
      var on = false;
      return StatefulBuilder(
        builder: (context, setState) => AppSwitch(
          value: on,
          semanticLabel: 'x',
          onChanged: (v) => setState(() => on = v),
        ),
      );
    }

    testWidgets('the knob slides over 150 ms', (tester) async {
      await host(tester, toggle());
      final off = knobX(tester);
      await tester.tap(find.byType(AppSwitch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      final mid = knobX(tester);
      expect(mid, greaterThan(off + 2));
      await tester.pump(const Duration(milliseconds: 80));
      final on = knobX(tester);
      expect(on, greaterThan(mid + 2));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('reduced motion: it jumps', (tester) async {
      reduceMotion(tester);
      await host(tester, toggle());
      final off = knobX(tester);
      await tester.tap(find.byType(AppSwitch));
      await tester.pump();
      final on = knobX(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect(knobX(tester), on);
      expect(on, greaterThan(off));
    });
  });

  group('segments (ANIM-7)', () {
    Widget segments() {
      var picked = 0;
      return SizedBox(
        width: 300,
        child: StatefulBuilder(
          builder: (context, setState) => SegmentedTabs<int>(
            segments: const [
              (value: 0, label: 'A'),
              (value: 1, label: 'B'),
              (value: 2, label: 'C'),
            ],
            selected: picked,
            onChanged: (v) => setState(() => picked = v),
          ),
        ),
      );
    }

    Rect highlight(WidgetTester tester) => tester.getRect(
      find.descendant(
        of: find.byType(AnimatedPositioned),
        matching: find.byType(DecoratedBox),
      ),
    );

    testWidgets('the highlight sits under the selected segment and slides '
        'to the next one over 150 ms', (tester) async {
      await host(tester, segments());
      final a = tester.getRect(find.text('A'));
      expect(highlight(tester).center.dx, moreOrLessEquals(a.center.dx));
      await tester.tap(find.text('C'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      final c = tester.getRect(find.text('C'));
      final mid = highlight(tester).center.dx;
      expect(mid, inExclusiveRange(a.center.dx + 5, c.center.dx - 5));
      await tester.pump(const Duration(milliseconds: 80));
      expect(highlight(tester).center.dx, moreOrLessEquals(c.center.dx));
      // Equal segments: the highlight is one segment wide.
      expect(highlight(tester).width, moreOrLessEquals((300 - 8 - 8) / 3));
    });
  });

  group('buttons (ANIM-7)', () {
    double scaleOf(WidgetTester tester) =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    testWidgets('press in to 0.97 while down, back out on release', (
      tester,
    ) async {
      var taps = 0;
      await host(
        tester,
        AppButton.primary(label: 'Go', onPressed: () => taps++),
      );
      final g = await tester.startGesture(tester.getCenter(find.text('Go')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(scaleOf(tester), 0.97);
      await g.up();
      await tester.pumpAndSettle();
      expect(scaleOf(tester), 1);
      expect(taps, 1);
    });

    testWidgets('a disabled button and reduced motion stay still', (
      tester,
    ) async {
      await host(tester, const AppButton.primary(label: 'Go', onPressed: null));
      var g = await tester.startGesture(tester.getCenter(find.text('Go')));
      await tester.pump();
      expect(scaleOf(tester), 1);
      await g.up();
      reduceMotion(tester);
      await host(tester, AppButton.primary(label: 'On', onPressed: () {}));
      g = await tester.startGesture(tester.getCenter(find.text('On')));
      await tester.pump();
      expect(scaleOf(tester), 1);
      await g.up();
    });
  });

  group('Log rows (ANIM-6, ANIM-9)', () {
    // Only the rows' own slides, not the route transitions around them.
    Finder slideOf(String text) => find.ancestor(
      of: find.text(text),
      matching: find.descendant(
        of: find.byWidgetPredicate((w) => w is AnimatedRows),
        matching: find.byType(SlideTransition),
      ),
    );

    /// How far the row holding [text] is still off to the right (1 = a whole
    /// row width), from its outermost slide.
    double offsetOf(WidgetTester tester, String text) => tester
        .widgetList<SlideTransition>(slideOf(text))
        .last
        .position
        .value
        .dx;

    testWidgets('a new set slides in from the right in 220 ms and its '
        'numbers tick in; one that is removed collapses in 220 ms', (
      tester,
    ) async {
      final env = await openLog(
        tester,
        setUp: (r) async {
          final e = await r.exercises.create(name: 'Bench Press');
          return e;
        },
      );
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.pump();
      await tester.tap(find.text(Strings.addSet));
      // The write is async; the row appears on a later frame.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      const row = '1 rep';
      expect(find.textContaining(row), findsOneWidget);
      final text = tester.widget<Text>(find.textContaining(row)).data!;
      expect(offsetOf(tester, text), greaterThan(0.5));
      await tester.pump(const Duration(milliseconds: 110));
      final mid = offsetOf(tester, text);
      expect(mid, inExclusiveRange(0, 0.5));
      // The numbers roll up into place over the slide's last 150 ms.
      expect(
        tester
            .widgetList<SlideTransition>(slideOf(text))
            .first
            .position
            .value
            .dy,
        greaterThan(0),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(offsetOf(tester, text), 0);

      // Removed, the only set: the list gives way to "No sets yet" at once;
      // with two, the removed row collapses (next test).
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(1)));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(find.text(Strings.noSetsTitle), findsOneWidget);
      stopTimer(env.container);
      await settle(tester);
    });

    testWidgets('of two sets, the deleted one collapses and the other moves '
        'up; sets there on opening do not slide', (tester) async {
      final env = await openLog(
        tester,
        setUp: (r) async {
          final e = await r.exercises.create(name: 'Bench Press');
          await twoSets(r, e);
          return e;
        },
      );
      final five = find.textContaining('5 reps');
      final six = find.textContaining('6 reps');
      expect(slideOf(tester.widget<Text>(five).data!), findsNothing);
      final sixTop = tester.getTopLeft(six).dy;
      final fiveTop = tester.getTopLeft(five).dy;
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(1)));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      // Half-way: still drawn, shrinking, the next row on its way up.
      expect(five, findsOneWidget);
      final halfway = tester.getTopLeft(six).dy;
      expect(halfway, inExclusiveRange(fiveTop + 2, sixTop - 2));
      // It no longer takes taps or reads out.
      expect(find.bySemanticsLabel(RegExp('5 reps')), findsNothing);
      await tester.pump(const Duration(milliseconds: 120));
      expect(five, findsNothing);
      expect(tester.getTopLeft(six).dy, moreOrLessEquals(fiveTop));
      stopTimer(env.container);
      await settle(tester);
    });

    testWidgets('reduced motion: sets appear and go at once', (tester) async {
      reduceMotion(tester);
      final env = await openLog(
        tester,
        setUp: (r) async {
          final e = await r.exercises.create(name: 'Bench Press');
          await twoSets(r, e);
          return e;
        },
      );
      await tester.tap(find.text(Strings.addSet));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is AnimatedRows),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(1)));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(find.textContaining('5 reps'), findsNothing);
      stopTimer(env.container);
      await settle(tester);
    });
  });
}

Future<void> twoSets(TestRepos r, Exercise e) async {
  final at = ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16));
  for (final reps in [5, 6]) {
    await r.entries.addDraftSet(
      exerciseId: e.id,
      set: SetData(reps: reps, weightKg: 40),
      performedAt: at,
    );
  }
}
