import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/body_format.dart';
import 'package:workoutlog/domain/body_metrics.dart';
import 'package:workoutlog/domain/calendar_rules.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/validation/number_input.dart';

import 'home_summary_test.dart' show entry, lb;

BodyMeasurement body(
  String id,
  DateTime wall, {
  required double weightLb,
  double? fat,
  List<MeasurementValue> values = const [],
}) => BodyMeasurement(
  id: id,
  measuredAt: const FixedOffsetZone(60).fromWallClock(wall),
  weightKg: lb(weightLb),
  bodyFatPercent: fat,
  notes: null,
  values: values,
);

/// WIREFRAME_SAMPLE_DATA body measurements (entered in lb).
final sampleBody = [
  body('b', DateTime(2026, 3, 11, 12, 27), weightLb: 64.2, fat: 13),
  body('a', DateTime(2026, 2, 24, 19, 6), weightLb: 65.5, fat: 12),
  body('c', DateTime(2026, 3, 25, 16, 45), weightLb: 63.5, fat: 11),
];

void main() {
  final today = LocalDate(2026, 10, 12);

  group('month pills (CAL-1)', () {
    test('first entry month through current + 3', () {
      final m = CalendarRules.months(
        today: today,
        firstEntry: LocalDate(2026, 9, 28),
      );
      expect(m, [
        (year: 2026, month: 9),
        (year: 2026, month: 10),
        (year: 2026, month: 11),
        (year: 2026, month: 12),
        (year: 2027, month: 1),
      ]);
    });

    test('no entries: current month + 3; crosses years', () {
      expect(CalendarRules.months(today: LocalDate(2026, 11, 2)), [
        (year: 2026, month: 11),
        (year: 2026, month: 12),
        (year: 2027, month: 1),
        (year: 2027, month: 2),
      ]);
    });

    test('an entry dated after today does not move the start', () {
      final m = CalendarRules.months(
        today: today,
        firstEntry: LocalDate(2026, 12, 1),
      );
      expect(m.first, (year: 2026, month: 10));
    });
  });

  group('grid (CAL-2, CAL-3)', () {
    test('Oct 2026, Monday start: 28 Sep to 1 Nov, 5 weeks, as drawn', () {
      final g = CalendarRules.grid((year: 2026, month: 10), WeekStart.mon);
      expect(g, hasLength(35));
      expect(g.first.date, LocalDate(2026, 9, 28));
      expect(g.first.inMonth, isFalse);
      expect(g[3].date, LocalDate(2026, 10, 1));
      expect(g[3].inMonth, isTrue);
      expect(g.last.date, LocalDate(2026, 11, 1));
      expect(g.last.inMonth, isFalse);
    });

    test('Sunday start reorders the grid', () {
      final g = CalendarRules.grid((year: 2026, month: 10), WeekStart.sun);
      expect(g.first.date, LocalDate(2026, 9, 27));
      expect(g.last.date, LocalDate(2026, 10, 31));
      expect(g, hasLength(35));
      expect(CalendarRules.weekdays(WeekStart.sun), [7, 1, 2, 3, 4, 5, 6]);
      expect(CalendarRules.weekdays(WeekStart.mon).first, 1);
    });

    test('Saturday start (STREAK-14)', () {
      final g = CalendarRules.grid((year: 2026, month: 10), WeekStart.sat);
      // Thu 1 Oct: the week of Sat 26 Sep; Sat 31 Oct starts a last week
      // that ends on Fri 6 Nov.
      expect(g.first.date, LocalDate(2026, 9, 26));
      expect(g.last.date, LocalDate(2026, 11, 6));
      expect(g, hasLength(42));
      expect(CalendarRules.weekdays(WeekStart.sat), [6, 7, 1, 2, 3, 4, 5]);
    });

    test('every grid is whole weeks, starts on the week start, covers the '
        'month', () {
      for (final start in WeekStart.values) {
        for (var y = 2024; y <= 2027; y++) {
          for (var m = 1; m <= 12; m++) {
            final g = CalendarRules.grid((year: y, month: m), start);
            expect(g.length % 7, 0);
            expect(g.length, inInclusiveRange(28, 42));
            expect(g.first.date.toDateTime().weekday, start.isoWeekday);
            expect(g.where((d) => d.inMonth).first.date, LocalDate(y, m, 1));
            // Consecutive days, no gaps.
            for (var i = 1; i < g.length; i++) {
              expect(g[i - 1].date.daysUntil(g[i].date), 1);
            }
          }
        }
      }
    });

    test('Feb 2027 starting Monday fills exactly 4 weeks', () {
      // 1 Feb 2027 is a Monday, 28 Feb a Sunday.
      final g = CalendarRules.grid((year: 2027, month: 2), WeekStart.mon);
      expect(g, hasLength(28));
      expect(g.every((d) => d.inMonth), isTrue);
    });
  });

  group('day card (CAL-4)', () {
    test('names newest first, distinct; exercise and set counts', () {
      final entries = [
        entry('Ab Machine', DateTime(2026, 10, 12, 9, 56), [
          for (var i = 0; i < 6; i++) (12, lb(115)),
        ]),
        entry('Landmine 180', DateTime(2026, 10, 12, 10, 22), [
          for (var i = 0; i < 5; i++) (6, 0),
        ]),
        entry('Kettlebell Halo', DateTime(2026, 10, 12, 10, 12), [
          for (var i = 0; i < 4; i++) (8, lb(18)),
        ]),
        entry('Squat', DateTime(2026, 10, 11, 18), [(5, 100)]),
        entry('Bench Press', DateTime(2026, 10, 12, 11), [
          (8, 40),
        ], status: EntryStatus.draft),
      ];
      final s = CalendarRules.daySummary(today, entries);
      expect(s.exercises, ['Landmine 180', 'Kettlebell Halo', 'Ab Machine']);
      expect(s.exerciseCount, 3);
      expect(s.setCount, 15);
    });

    test("routine lines: completions finished that day (CAL-4')", () {
      RoutineCompletion done(String name, DateTime finished) =>
          RoutineCompletion(
            id: name,
            routineId: null,
            routineName: name,
            startedAtMillis: 0,
            finishedAt: const FixedOffsetZone(120).fromWallClock(finished),
          );
      final s = CalendarRules.daySummary(
        today,
        const [],
        completions: [
          done('Evening', DateTime(2026, 10, 12, 19)),
          // A run started the night before and finished after midnight.
          done('Night', DateTime(2026, 10, 12, 0, 30)),
          done('Yesterday', DateTime(2026, 10, 11, 23, 59)),
        ],
      );
      expect(s.routines, ['Evening', 'Night']);
      expect(CalendarRules.daySummary(today, const []).routines, isEmpty);
    });

    test('a day without entries', () {
      final s = CalendarRules.daySummary(today, const []);
      expect(s.exercises, isEmpty);
      expect((s.exerciseCount, s.setCount), (0, 0));
    });
  });

  group('History (all) range', () {
    test('last 7 days through today, as drawn (05/10 to 12/10)', () {
      final r = HistoryRange.defaultFor(today);
      expect(r.from, LocalDate(2026, 10, 5));
      expect(r.to, today);
    });
  });

  group('body history deltas (BODY-4)', () {
    test('sample data: newest first, signed deltas, blank for the first', () {
      final h = BodyMetrics.history(sampleBody, WeightUnit.lb);
      expect(h.map((e) => e.entry.id), ['c', 'b', 'a']);
      List<(double, double?)> rows(int i) => [
        for (final r in h[i].rows) (r.value, r.delta),
      ];
      expect(rows(0), [(63.5, -0.7), (11.0, -2.0)]);
      expect(rows(1), [(64.2, -1.3), (13.0, 1.0)]);
      expect(rows(2), [(65.5, null), (12.0, null)]);
    });

    test('a delta skips entries without that measurement', () {
      final h = BodyMetrics.history([
        body('1', DateTime(2026, 1, 1), weightLb: 70, fat: 15),
        body('2', DateTime(2026, 1, 2), weightLb: 69),
        body('3', DateTime(2026, 1, 3), weightLb: 68, fat: 14.5),
      ], WeightUnit.lb);
      expect(h.first.rows.last.metric, BodyMetric.bodyFat);
      expect(h.first.rows.last.delta, -0.5);
      expect(h[1].rows, hasLength(1));
    });

    test('kg display and lengths in inches (UNIT-7, UNIT-8)', () {
      final h = BodyMetrics.history([
        body(
          '1',
          DateTime(2026, 1, 1),
          weightLb: 154.32,
          values: const [
            MeasurementValue(kind: MeasurementKind.waistCm, value: 81.28),
          ],
        ),
        body(
          '2',
          DateTime(2026, 1, 8),
          weightLb: 152.12,
          values: const [
            MeasurementValue(kind: MeasurementKind.waistCm, value: 80.01),
          ],
        ),
      ], WeightUnit.lb);
      final waist = h.first.rows.last;
      expect(waist.metric.kind, BodyMetricKind.waist);
      expect(waist.value, 31.5);
      expect(waist.delta, -0.5);
      final kg = BodyMetrics.history([
        body('1', DateTime(2026, 1, 1), weightLb: 154.32),
      ], WeightUnit.kg);
      expect(kg.single.rows.single.value, 70);
    });

    test('custom measurements are separate series by name and unit', () {
      MeasurementValue arm(double v, String unit) => MeasurementValue(
        kind: MeasurementKind.custom,
        value: v,
        name: 'Arm',
        unit: unit,
      );
      final h = BodyMetrics.history([
        body('1', DateTime(2026, 1, 1), weightLb: 70, values: [arm(35, 'cm')]),
        body('2', DateTime(2026, 1, 2), weightLb: 70, values: [arm(14, 'in')]),
        body('3', DateTime(2026, 1, 3), weightLb: 70, values: [arm(36, 'cm')]),
      ], WeightUnit.lb);
      expect(h.first.rows.last.delta, 1);
      expect(h[1].rows.last.delta, isNull);
    });
  });

  group('body graph (BODY-5)', () {
    test('weight: points, axis, latest and change', () {
      final g = BodyMetrics.graph(sampleBody, BodyMetric.weight, WeightUnit.lb);
      expect(g.points.map((p) => p.value), [65.5, 64.2, 63.5]);
      // One rule for every graph (spare steps below first): 62..66. The
      // weight wireframe draws 63..67 (see DECISIONS.md, Phase 6).
      expect(g.scale!.ticks, [62, 63, 64, 65, 66]);
      expect(g.scale!.fraction(65.5), closeTo(0.875, 1e-9));
      expect(g.latest, 63.5);
      expect(g.change, closeTo(-2.0, 1e-9));
      expect(g.firstDate, LocalDate(2026, 2, 24));
      expect(g.hasTrend, isTrue);
    });

    test('body fat: axis 10..14 as drawn, change −1', () {
      final g = BodyMetrics.graph(
        sampleBody,
        BodyMetric.bodyFat,
        WeightUnit.lb,
      );
      expect(g.scale!.ticks, [10, 11, 12, 13, 14]);
      expect(g.change, -1);
    });

    test('fewer than two entries: no trend', () {
      final one = BodyMetrics.graph(
        [sampleBody.first],
        BodyMetric.weight,
        WeightUnit.lb,
      );
      expect(one.hasTrend, isFalse);
      expect(one.change, isNull);
      expect(
        BodyMetrics.graph(const [], BodyMetric.weight, WeightUnit.lb).latest,
        isNull,
      );
    });

    test('chips: Weight and Body fat, then extras with data', () {
      final metrics = BodyMetrics.graphMetrics([
        ...sampleBody,
        body(
          'd',
          DateTime(2026, 4, 1),
          weightLb: 63,
          values: const [
            MeasurementValue(kind: MeasurementKind.waterPercent, value: 55),
          ],
        ),
      ], WeightUnit.lb);
      expect(metrics.map((m) => m.kind), [
        BodyMetricKind.weight,
        BodyMetricKind.bodyFat,
        BodyMetricKind.water,
      ]);
    });
  });

  group('Log form (BODY-2)', () {
    test('body fat stepper: unset → 1, within 0..100', () {
      expect(BodyMetrics.stepBodyFat(null, 1), 1);
      expect(BodyMetrics.stepBodyFat(null, -1), isNull);
      expect(BodyMetrics.stepBodyFat(11, 1), 12);
      expect(BodyMetrics.stepBodyFat(0, -1), 0);
      expect(BodyMetrics.stepBodyFat(100, 1), 100);
      expect(BodyMetrics.stepBodyFat(11.5, -1), 10.5);
    });

    test('weight must be above 0; percent up to 100', () {
      expect(BodyMetrics.parseWeight('63.5').value, 63.5);
      expect(BodyMetrics.parseWeight('0').error, NumberInputError.tooSmall);
      expect(BodyMetrics.parsePercent('101').error, NumberInputError.tooLarge);
      expect(BodyMetrics.parsePercent('11,5').value, 11.5);
    });
  });

  group('body display text (wireframe 12)', () {
    final lbFmt = BodyFormat(NumberFormatter('en_GB'), WeightUnit.lb);
    final kgFmt = BodyFormat(NumberFormatter('en_GB'), WeightUnit.kg);
    const waist = BodyMetric(BodyMetricKind.waist);
    const arm = BodyMetric(BodyMetricKind.custom, name: 'Arm', unit: 'cm');
    const bare = BodyMetric(BodyMetricKind.custom, name: 'Grip');

    test('values', () {
      expect(lbFmt.value(BodyMetric.weight, 63.5), '63.5 lb');
      expect(lbFmt.value(BodyMetric.bodyFat, 11), '11 %');
      expect(lbFmt.value(waist, 31.5), '31.5 in');
      expect(kgFmt.value(waist, 80), '80 cm');
      expect(lbFmt.value(arm, 35), '35 cm');
      expect(lbFmt.value(bare, 40), '40');
    });

    test('deltas: weights and lengths 1 decimal, percentages compact', () {
      expect(lbFmt.delta(BodyMetric.weight, -0.7), '−0.7');
      expect(lbFmt.delta(BodyMetric.weight, -2), '−2.0');
      expect(lbFmt.delta(BodyMetric.bodyFat, -2), '−2');
      expect(lbFmt.delta(BodyMetric.bodyFat, 1), '+1');
      expect(lbFmt.delta(BodyMetric.bodyFat, 0.5), '+0.5');
      expect(lbFmt.delta(waist, 0.5), '+0.5');
    });

    test('change tile', () {
      expect(lbFmt.change(BodyMetric.weight, -2), '−2.0 lb');
      expect(lbFmt.change(BodyMetric.bodyFat, -1), '−1 pt');
      expect(lbFmt.change(arm, 1), '+1 cm');
    });

    test('labels and field labels', () {
      expect(lbFmt.label(BodyMetric.bodyFat), 'Body fat');
      expect(lbFmt.label(arm), 'Arm');
      expect(lbFmt.fieldLabel(waist), 'Waist (in)');
      expect(
        lbFmt.fieldLabel(const BodyMetric(BodyMetricKind.water)),
        'Water (%)',
      );
    });
  });

  group('LocalDate.tryParse (route parameters)', () {
    test('round-trips toString, rejects malformed or overflowing dates', () {
      expect(LocalDate.tryParse('2026-10-12'), LocalDate(2026, 10, 12));
      expect(
        LocalDate.tryParse(LocalDate(2026, 1, 5).toString()),
        LocalDate(2026, 1, 5),
      );
      expect(LocalDate.tryParse('2026-02-31'), isNull);
      expect(LocalDate.tryParse('12/10/2026'), isNull);
      expect(LocalDate.tryParse(null), isNull);
    });
  });
}
