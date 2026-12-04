import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/graph_series.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/models/models.dart';
import '../helpers/exercises.dart';

SetData s(int reps, [double? kg]) => SetData(reps: reps, weightKg: kg);

/// A finished entry at [wall] local time (+02:00).
EntryDetail entry(
  String id,
  DateTime wall,
  List<SetData> sets, {
  ExerciseType type = ExerciseType.repsWeight,
}) => EntryDetail(
  entry: Entry(
    id: id,
    exerciseId: 'x',
    status: EntryStatus.finished,
    performedAt: const FixedOffsetZone(120).fromWallClock(wall),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: 0,
  ),
  exercise: Exercise(
    id: 'x',
    name: 'X',
    type: type,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  sets: [
    for (var i = 0; i < sets.length; i++)
      WorkoutSet(id: '$id$i', entryId: id, position: i + 1, data: sets[i]),
  ],
);

double lb(double v) => UnitConverter.displayToKg(v, WeightUnit.lb);

void main() {
  final from = LocalDate(2026, 7, 14);
  final to = LocalDate(2026, 10, 12);

  group('default range (GRAPH-3)', () {
    test('90 days ending today, as drawn (14/07 to 12/10/2026)', () {
      final r = GraphBuilder.defaultRange(LocalDate(2026, 10, 12));
      expect(r.from, LocalDate(2026, 7, 14));
      expect(r.to, LocalDate(2026, 10, 12));
    });
  });

  group('points (GRAPH-1, GRAPH-2, GRAPH-7)', () {
    // The `graph` sample profile: 3 × 10 at the stated weight.
    final entries = [
      for (final (m, d, w) in const [
        (10, 5, 99.0),
        (7, 20, 88.0),
        (8, 24, 99.0),
        (9, 14, 88.0),
        (8, 3, 99.0),
      ])
        entry('$m-$d', DateTime(2026, m, d, 18), [
          s(10, lb(w)),
          s(10, lb(w)),
          s(10, lb(w)),
        ]),
      // Outside the range on both sides.
      entry('old', DateTime(2025, 11, 21, 11, 56), [s(8, lb(88))]),
      entry('late', DateTime(2026, 10, 13, 0, 30), [s(8, lb(120))]),
    ];

    test('max weight: chronological, in lb, filtered to the range', () {
      final g = GraphBuilder.build(
        entries,
        GraphMetric.maxWeight,
        unit: WeightUnit.lb,
        from: from,
        to: to,
      );
      expect(g.points.map((p) => p.value), [88, 99, 99, 88, 99]);
      expect(g.points.first.date, LocalDate(2026, 7, 20));
      expect(g.points.last.date, LocalDate(2026, 10, 5));
      expect(g.best, 99);
      expect(g.sessions, 5);
      expect(g.scale!.ticks, [80, 85, 90, 95, 100]);
    });

    test('range bounds are inclusive local dates', () {
      final edge = [
        entry('a', DateTime(2026, 7, 14, 0, 5), [s(1, 10)]),
        entry('b', DateTime(2026, 10, 12, 23, 55), [s(1, 20)]),
        entry('c', DateTime(2026, 7, 13, 23, 55), [s(1, 30)]),
      ];
      final g = GraphBuilder.build(
        edge,
        GraphMetric.maxWeight,
        unit: WeightUnit.kg,
        from: from,
        to: to,
      );
      expect(g.points.map((p) => p.value), [10, 20]);
    });

    test('volume is a whole number in the display unit', () {
      final g = GraphBuilder.build(
        [
          entry('a', DateTime(2026, 8, 1, 10), [s(10, 40.5), s(8, 42.25)]),
        ],
        GraphMetric.volume,
        unit: WeightUnit.kg,
        from: from,
        to: to,
      );
      // 405 + 338 = 743
      expect(g.points.single.value, 743);
      final inLb = GraphBuilder.build(
        [
          entry('a', DateTime(2026, 8, 1, 10), [s(10, lb(88)), s(5, lb(99))]),
        ],
        GraphMetric.volume,
        unit: WeightUnit.lb,
        from: from,
        to: to,
      );
      expect(inLb.points.single.value, 1375);
    });

    test('max reps and total reps (repsOnly)', () {
      final reps = [
        entry('a', DateTime(2026, 8, 1, 10), [
          s(12),
          s(15),
          s(9),
        ], type: ExerciseType.repsOnly),
      ];
      GraphSeries g(GraphMetric m) =>
          GraphBuilder.build(reps, m, unit: WeightUnit.lb, from: from, to: to);
      expect(g(GraphMetric.maxReps).points.single.value, 15);
      expect(g(GraphMetric.totalReps).points.single.value, 36);
      expect(GraphMetric.forExercise(repsOnly), [
        GraphMetric.maxReps,
        GraphMetric.totalReps,
      ]);
    });

    test('weight turned on later: earlier sets count as 0, then the line '
        'rises (TIME-3 (sprint 8))', () {
      final pushUps = [
        entry('a', DateTime(2026, 8, 1, 10), [s(12), s(10)]),
        entry('b', DateTime(2026, 8, 8, 10), [s(12)]),
        entry('c', DateTime(2026, 8, 15, 10), [s(10, 10), s(8, 12.5)]),
      ];
      final g = GraphBuilder.build(
        pushUps,
        GraphMetric.maxWeight,
        unit: WeightUnit.kg,
        from: from,
        to: to,
      );
      expect(g.points.map((p) => p.value), [0, 0, 12.5]);
      expect(g.scale!.ticks.first, 0);
      expect(
        GraphMetric.forExercise(
          exerciseOf(ExerciseType.repsOnly, useWeight: true),
        ).first,
        GraphMetric.maxWeight,
      );
    });

    test('the unit setting changes values, not data (GRAPH-7)', () {
      final e = [
        entry('a', DateTime(2026, 8, 1, 10), [s(5, 100)]),
      ];
      double best(WeightUnit u) => GraphBuilder.build(
        e,
        GraphMetric.maxWeight,
        unit: u,
        from: from,
        to: to,
      ).best!;
      expect(best(WeightUnit.kg), 100);
      // A converted weight has one decimal (FIX-28, Q36).
      expect(best(WeightUnit.lb), 220.5);
    });

    test('no points: no scale, best null, sessions 0 (GRAPH-5)', () {
      final g = GraphBuilder.build(
        entries,
        GraphMetric.maxWeight,
        unit: WeightUnit.lb,
        from: LocalDate(2020, 1, 1),
        to: LocalDate(2020, 12, 31),
      );
      expect(g.points, isEmpty);
      expect(g.scale, isNull);
      expect(g.best, isNull);
      expect(g.sessions, 0);
    });

    test('same-day entries are ordered by time', () {
      final g = GraphBuilder.build(
        [
          entry('b', DateTime(2026, 8, 1, 18), [s(1, 2)]),
          entry('a', DateTime(2026, 8, 1, 8), [s(1, 1)]),
        ],
        GraphMetric.maxWeight,
        unit: WeightUnit.kg,
        from: from,
        to: to,
      );
      expect(g.points.map((p) => p.value), [1, 2]);
    });
  });

  group('nice scale (GRAPH-2)', () {
    List<double> ticks(double lo, double hi) =>
        GraphBuilder.niceScale(lo, hi).ticks;

    test('5 ticks, contains the data, steps of 1/2/5 × 10ⁿ', () {
      for (final (lo, hi) in const [
        (88.0, 99.0),
        (0.0, 1.0),
        (3.0, 17.0),
        (40.5, 41.0),
        (1200.0, 15400.0),
        (63.55, 70.2),
        (0.0, 0.0),
        (9999.0, 9999.0),
      ]) {
        final scale = GraphBuilder.niceScale(lo, hi);
        expect(scale.ticks, hasLength(5), reason: '$lo..$hi');
        expect(scale.min, lessThanOrEqualTo(lo), reason: '$lo..$hi');
        expect(scale.max, greaterThanOrEqualTo(hi), reason: '$lo..$hi');
        expect(scale.min, greaterThanOrEqualTo(0), reason: '$lo..$hi');
        final mantissa =
            scale.step /
            [1, 10, 100, 1000, 10000].lastWhere((m) => m <= scale.step);
        expect([1, 2, 5], contains(mantissa), reason: '$lo..$hi');
      }
    });

    test('spare steps go below the data first', () {
      expect(ticks(88, 99), [80, 85, 90, 95, 100]);
      expect(ticks(3, 17), [0, 5, 10, 15, 20]);
    });

    test('a single value sits in the middle', () {
      expect(ticks(88, 88), [86, 87, 88, 89, 90]);
    });

    test('never below zero for non-negative data', () {
      expect(ticks(1, 2), [0, 1, 2, 3, 4]);
      expect(ticks(0, 0), [0, 1, 2, 3, 4]);
    });

    test('fraction maps the scale to 0..1', () {
      final scale = GraphBuilder.niceScale(88, 99);
      expect(scale.fraction(80), 0);
      expect(scale.fraction(88), closeTo(0.4, 1e-9));
      expect(scale.fraction(99), closeTo(0.95, 1e-9));
      expect(scale.fraction(100), 1);
    });
  });

  group('x label thinning (GRAPH-2)', () {
    test('every label when slots are wide enough', () {
      expect(GraphBuilder.labelStride(56.8, 40), 1);
    });

    test('every n-th label when crowded', () {
      expect(GraphBuilder.labelStride(16, 40), 3);
      expect(GraphBuilder.labelStride(20, 40), 2);
    });
  });
}
