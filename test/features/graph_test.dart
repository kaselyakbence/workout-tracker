import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/lolli_chart.dart';

import '../helpers/exercises.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished, lb;

/// Opens [exercise]'s Graph tab after [seed] (unit lb, clock Mon 12 Oct
/// 2026 17:00).
Future<TestRepos> openGraph(
  WidgetTester tester,
  Future<Exercise> Function(TestRepos r) seed,
) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ex = (await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    return seed(r);
  }))!;
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: Routes.exercise(ex.id),
  );
  await settle(tester);
  await tester.tap(find.text(Strings.tabGraph));
  await settle(tester);
  return r;
}

/// The `graph` sample profile: five Bench Press entries in range (3 × 10 at
/// 88/99/99/88/99 lb) and one long before it.
Future<Exercise> graphProfile(TestRepos r) async {
  final bench = await r.exercises.create(name: 'Bench Press');
  await finished(r, bench, at(2025, 11, 21, 10, 56, 60), [
    SetData(reps: 8, weightKg: lb(88)),
  ]);
  for (final (m, d, w) in const [
    (7, 20, 88.0),
    (8, 3, 99.0),
    (8, 24, 99.0),
    (9, 14, 88.0),
    (10, 5, 99.0),
  ]) {
    await finished(r, bench, at(2026, m, d, 16, 0, 120), [
      for (var i = 0; i < 3; i++) SetData(reps: 10, weightKg: lb(w)),
    ]);
  }
  return bench;
}

LolliChart chart(WidgetTester tester) =>
    tester.widget<LolliChart>(find.byType(LolliChart));

void main() {
  testWidgets('graph profile (9): range, chips, points, Best and Sessions', (
    tester,
  ) async {
    await openGraph(tester, graphProfile);
    for (final m in GraphMetric.forExercise(repsWeight)) {
      expect(find.text(Strings.graphMetric(m)), findsOneWidget);
    }
    expect(find.text('14/07/2026'), findsOneWidget);
    expect(find.text('12/10/2026'), findsOneWidget);
    expect(find.text(Strings.rangeTo), findsOneWidget);
    final c = chart(tester);
    expect(c.xLabels, ['20/07', '03/08', '24/08', '14/09', '05/10']);
    expect(c.yLabels, ['80', '85', '90', '95', '100']);
    expect(c.fractions[0], closeTo(0.4, 1e-9));
    expect(c.fractions[1], closeTo(0.95, 1e-9));
    expect(find.text('99 lb'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    await tester.tap(find.text(Strings.graphMetric(GraphMetric.volume)));
    await tester.pump();
    expect(find.text('2,970 lb'), findsOneWidget);

    await tester.tap(find.text(Strings.graphMetric(GraphMetric.maxReps)));
    await tester.pump();
    expect(find.text('10 reps'), findsOneWidget);
  });

  testWidgets('no data (20): empty chart, "–" and 0 (GRAPH-5)', (tester) async {
    await openGraph(
      tester,
      (r) => r.exercises.create(name: 'Incline Dumbbell Press'),
    );
    expect(find.text(Strings.noData), findsOneWidget);
    expect(find.text(Strings.noDataBody), findsOneWidget);
    expect(find.text(Strings.noValue), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('reps-only exercises offer Max reps and Total reps', (
    tester,
  ) async {
    await openGraph(tester, (r) async {
      final ex = await r.exercises.create(
        name: 'Pull-up',
        type: ExerciseType.repsOnly,
      );
      await finished(r, ex, at(2026, 10, 1, 8), const [
        SetData(reps: 12),
        SetData(reps: 9),
      ]);
      return ex;
    });
    expect(find.text(Strings.graphMetric(GraphMetric.maxWeight)), findsNothing);
    expect(find.text('12 reps'), findsOneWidget);
    await tester.tap(find.text(Strings.graphMetric(GraphMetric.totalReps)));
    await tester.pump();
    expect(find.text('21 reps'), findsOneWidget);
  });

  testWidgets('deletes and unit changes show immediately (GRAPH-7)', (
    tester,
  ) async {
    final r = await openGraph(tester, graphProfile);
    final last = (await db(
      tester,
      () => r.entries
          .watchFinishedInRange(
            at(2026, 10, 5).localDate,
            at(2026, 10, 5).localDate,
          )
          .first,
    )).single;
    await db(tester, () => r.entries.deleteEntry(last.entry.id));
    await settle(tester);
    expect(find.text('4'), findsOneWidget);
    expect(chart(tester).fractions, hasLength(4));

    await db(tester, () => r.settings.setWeightUnit(WeightUnit.kg));
    await settle(tester);
    expect(find.text('44.9 kg'), findsOneWidget);
  });

  testWidgets('200+ points scroll horizontally, newest end first (GRAPH-6)', (
    tester,
  ) async {
    await openGraph(tester, (r) async {
      final ex = await r.exercises.create(name: 'Squat');
      for (var i = 0; i < 210; i++) {
        await r.entries.addDraftSet(
          exerciseId: ex.id,
          set: SetData(reps: 5, weightKg: 60.0 + i % 7),
          // Every 8 hours back from today: 70 days, all in the range.
          performedAt: ZonedInstant(
            at(2026, 10, 12, 8).utcMillis - i * 8 * 3600000,
            0,
          ),
        );
        await r.entries.finishDraft(
          (await r.entries.draftFor(ex.id))!.entry.id,
        );
      }
      return ex;
    });
    expect(chart(tester).fractions, hasLength(210));
    final scroll = find.descendant(
      of: find.byType(LolliChart),
      matching: find.byType(SingleChildScrollView),
    );
    expect(scroll, findsOneWidget);
    final view = tester.widget<SingleChildScrollView>(scroll);
    expect(view.scrollDirection, Axis.horizontal);
    expect(view.reverse, isTrue);
    expect(tester.takeException(), isNull);
  });
}
