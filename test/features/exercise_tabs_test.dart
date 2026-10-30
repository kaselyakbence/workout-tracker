import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/lolli_chart.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'log_test.dart' show stopTimer;

const kg24 = 24.0;

/// Finds the Log tab's reps / weight value (its semantics label).
Finder repsIs(int n) =>
    find.bySemanticsLabel(Strings.typeValue('${Strings.fieldReps} $n'));

/// The owner's Shrug (TEST_NOTES 9): last session 12, 12, 10, 10 at 24 kg.
Future<String> seedShrug(TestRepos r, {List<SetData>? draft}) async {
  final shrug = await r.exercises.create(name: 'Shrug');
  await finished(r, shrug, at(2026, 10, 11, 10, 0, 120), [
    const SetData(reps: 12, weightKg: kg24),
    const SetData(reps: 12, weightKg: kg24),
    const SetData(reps: 10, weightKg: kg24),
    const SetData(reps: 10, weightKg: kg24),
  ]);
  for (final set in draft ?? const <SetData>[]) {
    await r.entries.addDraftSet(
      exerciseId: shrug.id,
      set: set,
      performedAt: at(2026, 10, 12, 14, 0, 120),
    );
  }
  return shrug.id;
}

/// An exercise with 25 sessions in the last 90 days: its chart scrolls
/// (GRAPH-6: at most about 17 points fit at 390 dp).
Future<String> seedLongHistory(TestRepos r) async {
  final bench = await r.exercises.create(name: 'Bench Press');
  for (var i = 0; i < 25; i++) {
    await finished(r, bench, at(2026, 9, 1 + i, 10, 0, 120), [
      SetData(reps: 8, weightKg: 40.0 + i),
    ]);
  }
  return bench.id;
}

Future<ProviderContainer> open(
  WidgetTester tester,
  Future<String> Function(TestRepos r) seed,
) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final id = (await tester.runAsync(() => seed(r)))!;
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: Routes.exercise(id),
  );
  await settle(tester);
  return container;
}

Future<void> addSet(WidgetTester tester) async {
  await tester.tap(find.text(Strings.addSet));
  await settle(tester);
}

Future<void> tapReps(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
  }
  await tester.pump();
}

Future<void> tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await settle(tester);
}

void main() {
  group('set-by-set pre-fill (LOG-3\', TEST_NOTES 9)', () {
    testWidgets('Shrug: 12, 12, 10, 10, then the set just added', (
      tester,
    ) async {
      final container = await open(tester, seedShrug);
      expect(repsIs(12), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          Strings.typeValue('${Strings.fieldWeight(WeightUnit.kg)} 24'),
        ),
        findsOneWidget,
      );
      await addSet(tester); // set 1: 12
      expect(repsIs(12), findsOneWidget); // set 2 from last time's set 2
      await tapReps(tester, 3); // set 2 done as 15 instead
      await addSet(tester);
      // A changed value does not carry: set 3 is last time's set 3.
      expect(repsIs(10), findsOneWidget);
      await addSet(tester); // set 3: 10
      expect(repsIs(10), findsOneWidget); // set 4 from last time
      await tapReps(tester, 1); // set 4 done as 11
      await addSet(tester);
      // Beyond the last session: the set just added.
      expect(repsIs(11), findsOneWidget);
      expect(find.text(Strings.setCount(4)), findsOneWidget);
      stopTimer(container);
    });

    testWidgets('removing a set leaves the steppers alone (S3 decision)', (
      tester,
    ) async {
      final container = await open(tester, seedShrug);
      await addSet(tester);
      await addSet(tester); // two sets; set 3 shows 10
      await tapReps(tester, 4); // being edited: 14
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(2)));
      await settle(tester);
      expect(find.text(Strings.setCount(1)), findsOneWidget);
      expect(repsIs(14), findsOneWidget);
      stopTimer(container);
    });

    testWidgets('the next visit pre-fills from the session just finished', (
      tester,
    ) async {
      final container = await open(tester, seedShrug);
      await tapReps(tester, 3); // set 1 done as 15 × 24
      await addSet(tester);
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
      final summaries = await db(
        tester,
        () => container.read(exerciseRepositoryProvider).watchSummaries().first,
      );
      container
          .read(routerProvider)
          .go(Routes.exercise(summaries.single.exercise.id));
      await settle(tester);
      expect(repsIs(15), findsOneWidget);
    });

    testWidgets('resuming a draft continues from its set count (LOG-3b)', (
      tester,
    ) async {
      await open(
        tester,
        (r) => seedShrug(
          r,
          draft: const [
            SetData(reps: 12, weightKg: kg24),
            SetData(reps: 11, weightKg: kg24),
          ],
        ),
      );
      expect(find.text(Strings.setCount(2)), findsOneWidget);
      expect(repsIs(10), findsOneWidget); // last session's set 3
    });
  });

  group('tabs stay alive (NAV-2, TEST_NOTES 12)', () {
    testWidgets('Log values survive History and Graph', (tester) async {
      final container = await open(tester, seedShrug);
      await addSet(tester); // the note button appears with the first set
      // LOG-1 (sprint 5): the note is saved from its sheet.
      await tester.tap(find.bySemanticsLabel(Strings.addNote));
      await settle(tester);
      await tester.enterText(find.byType(EditableText), 'heavy day');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      await tapReps(tester, 1); // set 2: 12 → 13, not added yet
      await tab(tester, Strings.tabHistory);
      expect(find.text(Strings.addSet), findsNothing);
      await tab(tester, Strings.tabGraph);
      await tab(tester, Strings.tabLog);
      expect(repsIs(13), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.editNote), findsOneWidget);
      expect(find.byKey(const ValueKey('noteDot')), findsOneWidget);
      stopTimer(container);
    });

    testWidgets('the Graph keeps its metric', (tester) async {
      await open(tester, seedLongHistory);
      await tab(tester, Strings.tabGraph);
      await tester.tap(find.text('Volume'));
      await settle(tester);
      final best = find.text('512 kg'); // 8 × 64 kg, the best volume
      expect(best, findsOneWidget);
      await tab(tester, Strings.tabHistory);
      await tab(tester, Strings.tabGraph);
      expect(best, findsOneWidget);
    });
  });

  group('swipe (NAV-1, NAV-3, TEST_NOTES 8)', () {
    testWidgets('swiping changes the tab; not past the first', (tester) async {
      await open(tester, seedShrug);
      // Right on the first tab: nothing further.
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await settle(tester);
      expect(find.text(Strings.addSet), findsOneWidget);
      // Left: History.
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await settle(tester);
      expect(find.text(Strings.addSet), findsNothing);
      expect(find.text('Sun, 11 Oct 2026'), findsOneWidget);
      // Left again: Graph; then nothing further.
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await settle(tester);
      expect(find.text(Strings.statBest), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await settle(tester);
      expect(find.text(Strings.statBest), findsOneWidget);
    });

    testWidgets('on a scrollable chart a drag scrolls the chart; elsewhere '
        'it changes the tab', (tester) async {
      await open(tester, seedLongHistory);
      await tab(tester, Strings.tabGraph);
      final chartScroll = find.descendant(
        of: find.byType(LolliChart),
        matching: find.byType(Scrollable),
      );
      expect(chartScroll, findsOneWidget);
      double offset() =>
          tester.state<ScrollableState>(chartScroll).position.pixels;
      expect(offset(), 0); // opens at the newest end

      await tester.drag(find.byType(LolliChart), const Offset(150, 0));
      await settle(tester);
      expect(offset(), greaterThan(0)); // scrolled towards older points
      expect(find.text(Strings.statBest), findsOneWidget); // still Graph

      await tester.drag(find.text(Strings.statBest), const Offset(300, 0));
      await settle(tester);
      expect(find.text(Strings.statBest), findsNothing); // now History
      expect(find.text('Fri, 25 Sept 2026'), findsOneWidget);
    });
  });
}
