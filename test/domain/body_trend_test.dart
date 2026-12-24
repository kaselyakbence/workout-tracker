import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/body_metrics.dart';
import 'package:workoutlog/domain/body_trend.dart';
import 'package:workoutlog/domain/graph_series.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

var _id = 0;

BodyMeasurement _e(
  LocalDate day,
  double kg, {
  double? fat,
  int hour = 8,
  int zone = 60,
  List<MeasurementValue> values = const [],
}) => BodyMeasurement(
  id: 'e${(_id++).toString().padLeft(5, '0')}',
  measuredAt: FixedOffsetZone(
    zone,
  ).fromWallClock(DateTime(day.year, day.month, day.day, hour)),
  weightKg: kg,
  bodyFatPercent: fat,
  notes: null,
  values: values,
);

/// The 145 entries of docs/sprint9/weight_sample.csv.
List<BodyMeasurement> _sample() => [
  for (final line in File(
    'docs/sprint9/weight_sample.csv',
  ).readAsLinesSync().skip(1))
    if (line.trim().split(',') case [final day, final kg])
      _e(LocalDate.tryParse(day)!, double.parse(kg)),
];

void main() {
  final today = LocalDate(2026, 12, 23);

  BodyTrend trend(
    List<BodyMeasurement> entries,
    TrendRange range, {
    BodyMetric metric = BodyMetric.weight,
    WeightUnit unit = WeightUnit.kg,
    LocalDate? on,
    WeekStart weekStart = WeekStart.mon,
  }) => BodyTrends.of(
    entries,
    metric,
    unit: unit,
    range: range,
    today: on ?? today,
    weekStart: weekStart,
  );

  /// The full sets of labels, as text, fullest first.
  List<String> labels(BodyTrend t, [int set = 0]) => [
    for (final (:date, :kind) in t.ticks[set])
      switch (kind) {
        TrendTickKind.day => '${date.day}/${date.month}',
        TrendTickKind.month => 'm${date.month}',
        TrendTickKind.year => '${date.year}',
      },
  ];

  group('months back (BODY-16)', () {
    test('the same day, or the last day of a shorter month', () {
      expect(LocalDate(2026, 12, 23).addMonths(-3), LocalDate(2026, 9, 23));
      expect(LocalDate(2026, 5, 31).addMonths(-3), LocalDate(2026, 2, 28));
      expect(LocalDate(2028, 3, 31).addMonths(-1), LocalDate(2028, 2, 29));
      expect(LocalDate(2028, 2, 29).addMonths(-12), LocalDate(2027, 2, 28));
      expect(LocalDate(2026, 1, 15).addMonths(-1), LocalDate(2025, 12, 15));
      expect(LocalDate(2026, 12, 1).addMonths(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2026, 12, 31).addMonths(-12), LocalDate(2025, 12, 31));
    });
  });

  group('the sample (boards 190, 191)', () {
    final sample = _sample();

    test('has the 145 entries the appendix names', () {
      expect(sample, hasLength(145));
    });

    test('3M: 23 Sep to today, +3.2 kg, 7-day average and entries', () {
      final t = trend(sample, TrendRange.months3);
      expect((t.from, t.to), (LocalDate(2026, 9, 23), today));
      expect(t.average, TrendAverage.sevenDays);
      expect(t.showsEntries, isTrue);
      expect(t.entries, hasLength(46));
      expect(t.latest, 76.6);
      expect(t.change, 3.2);
      expect(t.since, isNull, reason: 'the data is older than the range');
      // 18, 19, 22 and 23 Sep: three of them before the range.
      expect(t.line.first.date, LocalDate(2026, 9, 23));
      expect(
        t.line.first.value,
        closeTo((73.2 + 73.9 + 73.9 + 73.4) / 4, 1e-9),
      );
      // Board 190 draws the last point at y 110.7: 76.2.
      expect(t.line.last.value, closeTo((75.6 + 76.4 + 76.6) / 3, 1e-9));
      expect(labels(t), ['1/10', '1/11', '1/12']);
      // The app's rule for the axis (Q102), not the board's 72 to 80.
      expect(t.scale!.ticks, [70, 72, 74, 76, 78]);
    });

    test('1M: the axis has 1 Dec', () {
      final t = trend(sample, TrendRange.month1);
      expect(t.from, LocalDate(2026, 11, 23));
      expect(t.average, TrendAverage.sevenDays);
      expect(labels(t), ['1/12']);
      expect(t.change, closeTo(76.6 - 74.8, 1e-9));
    });

    test('6M: weeks, whole ones, no entries', () {
      final t = trend(sample, TrendRange.months6);
      expect(t.from, LocalDate(2026, 6, 23));
      expect(t.average, TrendAverage.week);
      expect(t.showsEntries, isFalse);
      expect(labels(t), ['m7', 'm8', 'm9', 'm10', 'm11', 'm12']);
      // The first week began before the range; its middle is on the axis.
      expect(t.line.first.start, LocalDate(2026, 6, 22));
      expect(t.line.first.date, LocalDate(2026, 6, 25));
      final week = t.line.singleWhere((p) => p.start == LocalDate(2026, 11, 9));
      expect(week.date, LocalDate(2026, 11, 12), reason: 'its middle');
      expect(week.value, closeTo((74.6 + 75.4 + 74.2) / 3, 1e-9));
    });

    test('1Y: starts at the first entry, "Since 24 Feb", +11.1 kg', () {
      final t = trend(sample, TrendRange.year1);
      expect(t.from, LocalDate(2026, 2, 24));
      expect(t.since, LocalDate(2026, 2, 24));
      expect(t.latest, 76.6);
      expect(t.change, 11.1);
      expect(t.average, TrendAverage.week);
      // Board 191: 43 points, the first in the middle of its week, the
      // last on today, and the labels of every 2nd month.
      expect(t.line, hasLength(43));
      expect(t.line.first.date, LocalDate(2026, 2, 26));
      expect(t.line.last.date, today);
      expect(labels(t, 1), ['m3', 'm5', 'm7', 'm9', 'm11']);
      expect(t.xOf(LocalDate(2026, 3, 1)), closeTo((42.4 - 38) / 264, 1e-3));
    });

    test('the gap in August: no point for the week without entries', () {
      for (final range in [TrendRange.year1, TrendRange.all]) {
        final starts = [for (final p in trend(sample, range).line) p.start];
        expect(starts, contains(LocalDate(2026, 8, 3)));
        expect(starts, isNot(contains(LocalDate(2026, 8, 10))));
        expect(starts, contains(LocalDate(2026, 8, 17)));
      }
    });

    test('All: like 1Y here, since the first entry', () {
      final t = trend(sample, TrendRange.all);
      expect(t.from, LocalDate(2026, 2, 24));
      expect(t.since, LocalDate(2026, 2, 24));
      expect(t.average, TrendAverage.week);
      expect(t.change, 11.1);
    });

    test('lb: the change of the shown numbers', () {
      final t = trend(sample, TrendRange.months3, unit: WeightUnit.lb);
      expect(t.latest, 168.87);
      expect(t.change, closeTo(168.87 - 161.82, 1e-9));
      expect(t.scale!.min, lessThanOrEqualTo(72.8 * 2.2046));
      expect(t.scale!.max, greaterThanOrEqualTo(168.87));
    });

    test('a tap: 14 Nov is 74.2 kg, and its week the mean', () {
      final t = trend(sample, TrendRange.months3);
      final x = t.xOf(LocalDate(2026, 11, 14));
      expect(t.nearest(x + 0.005, 1), (
        date: LocalDate(2026, 11, 14),
        start: LocalDate(2026, 11, 14),
        value: 74.2,
      ));
      expect(t.nearest(-1, 0)!.date, LocalDate(2026, 9, 23));
      expect(t.nearest(2, 0)!.date, today);
      final half = trend(sample, TrendRange.months6);
      expect(
        half.nearest(half.xOf(LocalDate(2026, 11, 13)), 0)!.start,
        LocalDate(2026, 11, 9),
      );
    });
  });

  group('weeks and months (BODY-18)', () {
    test('weeks follow the week start setting', () {
      // Sat 12, Sun 13 and Mon 14 Dec 2026.
      final entries = [
        _e(LocalDate(2026, 12, 12), 70),
        _e(LocalDate(2026, 12, 13), 72),
        _e(LocalDate(2026, 12, 14), 77),
      ];
      List<(LocalDate, double)> points(WeekStart start) => [
        for (final p in trend(
          entries,
          TrendRange.months6,
          weekStart: start,
        ).line)
          (p.start, p.value),
      ];
      expect(points(WeekStart.mon), [
        (LocalDate(2026, 12, 7), 71),
        (LocalDate(2026, 12, 14), 77),
      ]);
      expect(points(WeekStart.sun), [
        (LocalDate(2026, 12, 6), 70),
        (LocalDate(2026, 12, 13), 74.5),
      ]);
    });

    test('All turns to months after more than 2 years', () {
      List<BodyMeasurement> since(LocalDate d) => [_e(d, 70), _e(today, 72)];
      final two = trend(since(LocalDate(2024, 12, 23)), TrendRange.all);
      expect(two.average, TrendAverage.week);
      final more = trend(since(LocalDate(2024, 12, 22)), TrendRange.all);
      expect(more.average, TrendAverage.month);
      expect(
        [for (final p in more.line) p.start],
        [LocalDate(2024, 12, 1), LocalDate(2026, 12, 1)],
      );
      // The middle of December 2024 is before the first entry.
      expect(more.line.first.date, LocalDate(2024, 12, 22));
      expect(more.line.last.date, LocalDate(2026, 12, 16));
      expect(more.showsEntries, isFalse);
      // Only All: 1Y of the same data stays weekly.
      expect(
        trend(since(LocalDate(2020, 1, 1)), TrendRange.year1).average,
        TrendAverage.week,
      );
    });

    test('a month is the mean of its entries, without empty months', () {
      final t = trend([
        _e(LocalDate(2023, 1, 5), 70),
        _e(LocalDate(2023, 1, 25), 71),
        _e(LocalDate(2023, 4, 2), 74),
        _e(today, 76),
      ], TrendRange.all);
      expect(
        [for (final p in t.line) (p.start, p.date, p.value)],
        [
          (LocalDate(2023, 1, 1), LocalDate(2023, 1, 16), 70.5),
          (LocalDate(2023, 4, 1), LocalDate(2023, 4, 16), 74),
          (LocalDate(2026, 12, 1), LocalDate(2026, 12, 16), 76),
        ],
      );
    });
  });

  group('little data (BODY-22)', () {
    test('no entry at all', () {
      for (final range in TrendRange.values) {
        final t = trend(const [], range);
        expect(t.hasTrend, isFalse);
        expect(t.isEmpty, isTrue);
        expect(t.scale, isNull);
        expect(t.latest, isNull);
        expect(t.change, isNull);
        expect(t.since, isNull);
        expect(t.ticks.first, isNotEmpty);
        expect(t.nearest(0.5, 0.5), isNull);
      }
    });

    test('one entry overall: no trend', () {
      final t = trend([_e(today, 70)], TrendRange.months3);
      expect(t.hasTrend, isFalse);
      expect(t.latest, 70);
      expect(t.change, isNull);
    });

    test('none in the range: the full axis, Latest stays', () {
      final t = trend([
        _e(LocalDate(2026, 2, 24), 65),
        _e(LocalDate(2026, 3, 1), 66),
      ], TrendRange.months3);
      expect(t.hasTrend, isTrue);
      expect(t.isEmpty, isTrue);
      expect(t.line, isEmpty);
      expect(t.scale, isNull);
      expect(t.latest, 66);
      expect(t.change, isNull);
      expect(t.since, isNull);
      expect(t.from, LocalDate(2026, 9, 23));
    });

    test('one in the range: one point, no change', () {
      final t = trend([
        _e(LocalDate(2026, 2, 24), 65),
        _e(LocalDate(2026, 12, 1), 70),
      ], TrendRange.months3);
      expect(t.entries, hasLength(1));
      expect(t.line, hasLength(1));
      expect(t.change, isNull);
      expect(t.scale!.fraction(70), closeTo(0.5, 1e-9));
    });

    test('one in the range, another a few days before it: its own value', () {
      final t = trend([
        _e(LocalDate(2026, 11, 20), 74),
        _e(LocalDate(2026, 11, 24), 76),
      ], TrendRange.month1);
      expect(t.entries.single.value, 76);
      expect(t.line.single.value, 76);
      expect(t.line.single.date, LocalDate(2026, 11, 24));
    });

    test('one entry with a custom measurement twice (A158) is one entry', () {
      MeasurementValue arm(double value, String name) => MeasurementValue(
        kind: MeasurementKind.custom,
        value: value,
        name: name,
        unit: 'cm',
      );
      final twice = _e(
        LocalDate(2026, 12, 10),
        70,
        values: [arm(35, 'Arm'), arm(30, 'Arm')],
      );
      final metric = BodyMetric.custom('Arm', 'cm');
      final one = trend([twice], TrendRange.months3, metric: metric);
      expect(one.hasTrend, isFalse);
      expect(one.latest, 35);
      expect(one.change, isNull);

      final two = trend(
        [
          twice,
          _e(LocalDate(2026, 12, 20), 70, values: [arm(37, 'Arm')]),
        ],
        TrendRange.months3,
        metric: metric,
      );
      expect(two.entries, hasLength(2));
      expect(two.change, 2);
    });
  });

  group('days', () {
    test('two entries on one day: two dots, one point of the line', () {
      final day = LocalDate(2026, 12, 20);
      final t = trend([
        _e(day, 71, hour: 20),
        _e(day, 70, hour: 7),
        _e(LocalDate(2026, 12, 22), 72),
      ], TrendRange.month1);
      expect([for (final e in t.entries) e.value], [70, 71, 72]);
      expect([for (final p in t.line) p.value], [70.5, 71]);
      expect(t.change, 2);
      // Same day: the tap's height decides.
      final x = t.xOf(day);
      expect(t.nearest(x, t.scale!.fraction(70.1))!.value, 70);
      expect(t.nearest(x, t.scale!.fraction(70.9))!.value, 71);
    });

    test('the average window: 7 days, that day included', () {
      final t = trend([
        _e(LocalDate(2026, 12, 13), 60),
        _e(LocalDate(2026, 12, 14), 70),
        _e(LocalDate(2026, 12, 20), 72),
      ], TrendRange.month1);
      expect(t.line.last.value, 71, reason: '14 to 20 Dec');
    });

    test('all entries today: an axis of one day, points in the middle', () {
      final t = trend([
        _e(today, 70),
        _e(today, 71, hour: 9),
      ], TrendRange.months3);
      expect((t.from, t.to), (today, today));
      expect(t.xOf(today), 0.5);
      expect(t.line, hasLength(1));
      expect(labels(t), ['23/12']);
      expect(t.change, 1);
      expect(t.since, today);
    });

    test('an entry dated tomorrow (another time zone) is not drawn', () {
      final t = trend([
        _e(LocalDate(2026, 12, 1), 70),
        _e(LocalDate(2026, 12, 2), 71),
        _e(LocalDate(2026, 12, 24), 72),
      ], TrendRange.month1);
      expect(t.entries, hasLength(2));
      expect(t.line.last.date, LocalDate(2026, 12, 2));
      expect(t.latest, 72);
      final week = trend([
        _e(LocalDate(2026, 12, 24), 72),
        _e(LocalDate(2026, 12, 25), 72),
      ], TrendRange.all);
      expect(week.isEmpty, isTrue);
      expect(week.since, isNull);
    });

    test('a moment order that differs from the day order', () {
      // 1:00 on the 21st in Tokyo is before 20:00 on the 20th in New York.
      final t = trend([
        _e(LocalDate(2026, 12, 21), 71, hour: 1, zone: 540),
        _e(LocalDate(2026, 12, 20), 70, hour: 20, zone: -300),
      ], TrendRange.month1);
      expect(
        [for (final p in t.line) p.date],
        [LocalDate(2026, 12, 20), LocalDate(2026, 12, 21)],
      );
      expect(t.latest, 70, reason: 'the newest moment, as in History');
    });
  });

  group('the range and "Since" (BODY-16, BODY-21)', () {
    test('an entry on the first day of the range counts', () {
      final t = trend([
        _e(LocalDate(2026, 9, 23), 70),
        _e(today, 73),
      ], TrendRange.months3);
      expect(t.entries, hasLength(2));
      expect(t.since, isNull, reason: 'the data does not start later');
      final late = trend([
        _e(LocalDate(2026, 9, 24), 70),
        _e(today, 73),
      ], TrendRange.months3);
      expect(late.from, LocalDate(2026, 9, 24));
      expect(late.since, LocalDate(2026, 9, 24));
    });

    test('the axis starts at the first entry of that measurement', () {
      final t = trend(
        [
          _e(LocalDate(2026, 1, 1), 70),
          _e(LocalDate(2026, 12, 1), 71, fat: 20),
          _e(today, 72, fat: 19.5),
        ],
        TrendRange.months3,
        metric: BodyMetric.bodyFat,
      );
      expect(t.from, LocalDate(2026, 12, 1));
      expect(t.change, -0.5);
    });
  });

  group('date labels (BODY-19)', () {
    BodyTrend all(LocalDate from) =>
        trend([_e(from, 70), _e(today, 72)], TrendRange.all);

    test('January reads as its year when there is more than one', () {
      final t = trend(
        [_e(LocalDate(2020, 1, 1), 70), _e(today, 72)],
        TrendRange.months6,
        on: LocalDate(2027, 3, 10),
      );
      expect(labels(t), ['m10', 'm11', 'm12', '2027', 'm2', 'm3']);
      expect(labels(all(LocalDate(2026, 1, 1))).first, 'm1');
    });

    test('fewer and fewer, down to years', () {
      final t = all(LocalDate(2024, 10, 20));
      expect(
        [for (var i = 0; i < 6; i++) labels(t, i).length],
        [26, 13, 8, 6, 4, 2],
      );
      expect(labels(t, 4), ['2025', 'm7', '2026', 'm7']);
      expect(labels(t, 5), ['2025', '2026']);
    });

    test('no month start on the axis: its first and last day', () {
      final day = trend([
        _e(LocalDate(2026, 12, 5), 70),
        _e(today, 72),
      ], TrendRange.months3);
      expect(labels(day), ['5/12', '23/12']);
      expect(labels(day, 1), ['23/12']);
      expect(labels(all(LocalDate(2026, 12, 5))), ['5/12', '23/12']);
    });
  });

  group('the scale (BODY-19, Q102)', () {
    List<double> ticks(double lo, double hi) => GraphBuilder.niceScale(
      lo,
      hi,
      minStep: BodyTrends.minStep,
    ).ticks.map(roundHalfUp).toList();

    test('a flat month fills the chart: steps of 0.2 and 0.5', () {
      expect(ticks(74.1, 74.9), [73.5, 74, 74.5, 75, 75.5]);
      expect(ticks(74.2, 74.8), [74, 74.2, 74.4, 74.6, 74.8]);
      expect(ticks(74, 75.6), [74, 74.5, 75, 75.5, 76]);
      expect(ticks(74.5, 74.5), [74, 74.2, 74.4, 74.6, 74.8]);
      expect(ticks(70.2, 75.9), [68, 70, 72, 74, 76]);
    });

    test('the same spread gets the same steps at every weight', () {
      for (var fifth = 200; fifth < 700; fifth++) {
        final lo = fifth * 2 / 10, hi = (fifth * 2 + 8) / 10;
        expect(ticks(lo, hi), [
          for (var i = 0; i < 5; i++) roundHalfUp(lo + i * 0.2),
        ]);
      }
    });

    test('always 5 ticks around the data, never below 0', () {
      for (var lo = 0; lo < 400; lo += 7) {
        for (final spread in [0, 1, 3, 8, 15, 40, 200]) {
          final (a, b) = (lo / 10, (lo + spread) / 10);
          final s = GraphBuilder.niceScale(a, b, minStep: 0.2);
          expect(s.ticks, hasLength(5));
          expect(s.min, lessThanOrEqualTo(a + 1e-6), reason: '$a..$b');
          expect(s.max, greaterThanOrEqualTo(b - 1e-6), reason: '$a..$b');
          expect(s.min, greaterThanOrEqualTo(0));
        }
      }
    });
  });

  group('every kind of measurement', () {
    test('its own values, lengths in the display unit', () {
      const custom = MeasurementKind.custom;
      List<MeasurementValue> values(double by) => [
        MeasurementValue(
          kind: MeasurementKind.muscleMassPercent,
          value: 42 + by,
        ),
        MeasurementValue(kind: MeasurementKind.waterPercent, value: 55 + by),
        MeasurementValue(kind: MeasurementKind.waistCm, value: 84 + by),
        MeasurementValue(kind: MeasurementKind.chestCm, value: 100 + by),
        MeasurementValue(kind: custom, value: 35 + by, name: 'Arm', unit: 'cm'),
        MeasurementValue(kind: custom, value: 14 + by, name: 'Arm', unit: 'in'),
      ];
      final entries = [
        _e(LocalDate(2026, 12, 1), 70, fat: 20, values: values(0)),
        _e(LocalDate(2026, 12, 20), 71, fat: 21, values: values(2.54)),
      ];
      double? change(BodyMetric m, WeightUnit u) =>
          trend(entries, TrendRange.month1, metric: m, unit: u).change;
      for (final m in BodyTrends.metrics(entries)) {
        final t = trend(entries, TrendRange.month1, metric: m);
        expect(t.entries, hasLength(2), reason: '$m');
        expect(t.line, hasLength(2), reason: '$m');
      }
      const waist = BodyMetric(BodyMetricKind.waist);
      expect(change(BodyMetric.bodyFat, WeightUnit.kg), 1);
      expect(change(waist, WeightUnit.kg), 2.54);
      expect(change(waist, WeightUnit.lb), closeTo(1, 0.011));
      final arm = trend(
        entries,
        TrendRange.month1,
        metric: BodyMetric.custom('Arm', 'in'),
      );
      expect(arm.latest, 16.54);
    });
  });

  test('3,000 entries are fast enough to redraw on a tap', () {
    final many = [
      for (var i = 0; i < 3000; i++) _e(today.addDays(-i), 70 + (i % 9) / 10),
    ];
    final watch = Stopwatch()..start();
    for (final range in TrendRange.values) {
      trend(many, range);
    }
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });
}
