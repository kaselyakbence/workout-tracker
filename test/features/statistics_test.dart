import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../app/swipe_convention_test.dart' show soft;
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s;

/// Today: Mon 12 Oct 2026 17:00; Monday weeks. Workouts in the weeks of
/// 21 Sep, 28 Sep and 5 Oct (two entries in one workout), and one in June.
/// The current week is empty, so the streak is 3 by the grace rule.
Future<void> seedWeeks(TestRepos r) async {
  final abs = await r.categories.create('Abs');
  final chest = await r.categories.create('Chest');
  final ab = await r.exercises.create(name: 'Ab Machine', categoryId: abs.id);
  final bench = await r.exercises.create(
    name: 'Bench Press',
    categoryId: chest.id,
  );
  final dips = await r.exercises.create(
    name: 'Dips',
    type: ExerciseType.repsOnly,
  );
  await finished(r, bench, at(2026, 6, 1, 8, 0, 120), [s(5, 100)]);
  await finished(r, ab, at(2026, 9, 21, 8, 0, 120), [s(12, 100), s(12, 100)]);
  await finished(r, bench, at(2026, 9, 28, 8, 0, 120), [s(8, 100)]);
  await finished(r, ab, at(2026, 10, 5, 8, 0, 120), [s(10, 50)]);
  await finished(r, dips, at(2026, 10, 5, 8, 30, 120), const [
    SetData(reps: 10),
    SetData(reps: 10),
  ]);
}

Future<TestRepos> open(
  WidgetTester tester,
  String location, [
  Future<void> Function(TestRepos r)? seed,
]) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await seed?.call(r);
  });
  await pumpApp(tester, db: r.db, clock: clock, location: location);
  await settle(tester);
  return r;
}

/// The value shown above a totals label.
void expectTotal(WidgetTester tester, String label, String value) {
  final tile = find.ancestor(
    of: find.text(label),
    matching: find.byType(MergeSemantics),
  );
  expect(
    find.descendant(of: tile.first, matching: find.text(value)),
    findsOneWidget,
    reason: label,
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  // The chips scroll horizontally; the test font is wide.
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Period labels as the app writes them (en_GB writes `Sept`).
final _dates = DateFormatter('en_GB');
String days(int m1, int d1, int m2, int d2) =>
    _dates.dayPeriod(LocalDate(2026, m1, d1), LocalDate(2026, m2, d2));

void main() {
  group('Statistics (39, STATS)', () {
    testWidgets('the Tools tile opens Statistics (STATS-1)', (tester) async {
      await open(tester, Routes.tools, seedWeeks);
      expect(find.text('Totals and trends'), findsOneWidget);
      await tapText(tester, 'Statistics');
      expect(find.text(Strings.mostTrained), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await settle(tester);
      expect(find.text('Totals and trends'), findsOneWidget);
    });

    testWidgets('nothing finished yet: the plain empty state (STATS-7)', (
      tester,
    ) async {
      await open(tester, Routes.toolsStatistics);
      expect(find.text(Strings.statsEmptyTitle), findsOneWidget);
      await tapText(tester, Strings.logAnExercise);
      expect(find.text(Strings.navExercises), findsWidgets);
    });

    testWidgets('3 months by default: streak, totals, chart, ranking', (
      tester,
    ) async {
      await open(tester, Routes.toolsStatistics, seedWeeks);
      expect(find.text(days(7, 20, 10, 18)), findsOneWidget);
      // Streak card (STREAK-2, STREAK-3), independent of the range.
      expect(find.text('3 weeks'), findsNWidgets(2));
      expect(find.text(Strings.currentStreakNote), findsOneWidget);
      // Totals (STATS-4): three workouts; sets and reps of strength and
      // reps-only entries; lifted in the Settings unit.
      expectTotal(tester, Strings.statsWorkouts, '3');
      expectTotal(tester, Strings.statsSets, '6');
      expectTotal(tester, Strings.statsReps, '62');
      expectTotal(tester, 'Lifted (lb)', '3,700');
      expect(find.text(Strings.workoutsPerWeek), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Workouts per week, ${days(7, 20, 10, 18)}: 3 workouts',
        ),
        findsOneWidget,
      );
      // Most trained (STATS-6): sessions, ties by name.
      expect(
        find.bySemanticsLabel('1. Ab Machine, 2 sessions'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('2. Bench Press, 1 session'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('3. Dips, 1 session'), findsOneWidget);
      // Categories leave out entries without one (Dips).
      await tester.tap(find.bySemanticsLabel(Strings.rankCategories));
      await settle(tester);
      expect(find.bySemanticsLabel('1. Abs, 2 sessions'), findsOneWidget);
      expect(find.bySemanticsLabel('2. Chest, 1 session'), findsOneWidget);
      expect(find.textContaining('Dips'), findsNothing);
    });

    testWidgets('range chips change the window (STATS-3, STATS-5)', (
      tester,
    ) async {
      await open(tester, Routes.toolsStatistics, seedWeeks);
      await tapText(tester, '4 weeks');
      expect(find.text(days(9, 21, 10, 18)), findsOneWidget);
      expectTotal(tester, Strings.statsWorkouts, '3');
      for (final l in ['21/09', '28/09', '05/10', '12/10']) {
        expect(find.text(l), findsNothing, reason: 'painted, not widgets');
      }
      await tapText(tester, '12 months');
      expect(find.text('Nov 2025 – Oct 2026'), findsOneWidget);
      expect(find.text(Strings.workoutsPerMonth), findsOneWidget);
      expectTotal(tester, Strings.statsWorkouts, '4');
      await tapText(tester, 'All time');
      expect(find.text('Jun 2026 – Oct 2026'), findsOneWidget);
      expect(find.text(Strings.workoutsPerYear), findsOneWidget);
      expectTotal(tester, Strings.statsSets, '7');
      expect(
        find.bySemanticsLabel('1. Ab Machine, 2 sessions'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('2. Bench Press, 2 sessions'),
        findsOneWidget,
      );
      // All time has nothing earlier or later (NAV-14).
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.earlierPeriod)),
        isSemantics(isEnabled: false, isButton: true),
      );
    });

    testWidgets('earlier and later buttons move by one window; an empty '
        'window says so (NAV-14, NAV-18, STATS-7)', (tester) async {
      await open(tester, Routes.toolsStatistics, seedWeeks);
      await tapText(tester, '4 weeks');
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.laterPeriod)),
        isSemantics(isEnabled: false, isButton: true),
      );
      await tester.tap(find.bySemanticsLabel(Strings.earlierPeriod));
      await settle(tester);
      expect(find.text(days(8, 24, 9, 20)), findsOneWidget);
      expectTotal(tester, Strings.statsWorkouts, '0');
      expectTotal(tester, 'Lifted (lb)', '0');
      expect(find.text(Strings.noData), findsOneWidget);
      expect(find.text(Strings.nothingInPeriod), findsOneWidget);
      // The streak does not depend on the window.
      expect(find.text('3 weeks'), findsNWidgets(2));
      await tester.tap(find.bySemanticsLabel(Strings.laterPeriod));
      await settle(tester);
      expect(find.text(days(9, 21, 10, 18)), findsOneWidget);
      // Changing the range starts from the current window again.
      await tester.tap(find.bySemanticsLabel(Strings.earlierPeriod));
      await settle(tester);
      await tapText(tester, '3 months');
      expect(find.text(days(7, 20, 10, 18)), findsOneWidget);
    });

    testWidgets('earlier stops at the first entry', (tester) async {
      await open(tester, Routes.toolsStatistics, seedWeeks);
      await tapText(tester, '12 months');
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.earlierPeriod)),
        isSemantics(isEnabled: false, isButton: true),
        reason: 'Nov 2025 is before the first entry (Jun 2026)',
      );
    });

    testWidgets('soft swipes move the window by its length (NAV-14)', (
      tester,
    ) async {
      await open(tester, Routes.toolsStatistics, seedWeeks);
      await tapText(tester, '4 weeks');
      final y = tester.getCenter(find.text(Strings.statsSets)).dy;
      await soft(tester, -260, y: y); // later: already the current window
      expect(find.text(days(9, 21, 10, 18)), findsOneWidget);
      await soft(tester, 260, y: y); // right = earlier
      expect(find.text(days(8, 24, 9, 20)), findsOneWidget);
      await soft(tester, 260, y: y);
      expect(find.text(days(7, 27, 8, 23)), findsOneWidget);
      await soft(tester, -260, y: y);
      expect(find.text(days(8, 24, 9, 20)), findsOneWidget);
      // A hard right still goes back to Tools.
      await tester.dragFrom(Offset(4, y), const Offset(240, 0));
      await settle(tester);
      expect(find.text('Totals and trends'), findsOneWidget);
    });

    testWidgets('dragging the range chips does not move the window '
        '(NAV-15)', (tester) async {
      tester.view.physicalSize = const Size(1080, 4500);
      await open(tester, Routes.toolsStatistics, seedWeeks);
      tester.view.physicalSize = const Size(900, 4500);
      await tester.pumpAndSettle();
      await tester.drag(find.text('3 months'), const Offset(260, 0));
      await settle(tester);
      expect(find.text(days(7, 20, 10, 18)), findsOneWidget);
    });
  });
}
