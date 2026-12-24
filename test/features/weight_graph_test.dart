import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/debug/weight_sample.dart';
import 'package:workoutlog/domain/body_metrics.dart';
import 'package:workoutlog/domain/body_trend.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/shared/widgets/chart_grid.dart';
import 'package:workoutlog/shared/widgets/line_chart.dart';
import 'package:workoutlog/shared/widgets/pill_chip.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The Weight page's line graph (BODY-15 to BODY-23, boards 190 and 191).
const _biceps = MeasurementKind.custom;

typedef _Entry = ({
  DateTime at,
  double kg,
  double? fat,
  List<MeasurementValue> values,
});

_Entry _e(
  DateTime at,
  double kg, {
  double? fat,
  List<MeasurementValue> values = const [],
}) => (at: at, kg: kg, fat: fat, values: values);

Future<TestRepos> _openGraph(
  WidgetTester tester, {
  SampleProfile? profile,
  List<_Entry> entries = const [],
  WeightUnit unit = WeightUnit.kg,
  WeekStart? weekStart,
  DateTime? now,
  String locale = 'en_GB',
}) async {
  final clock = FakeClock(now ?? weightNow);
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    if (profile != null) await seedSampleProfile(r.db, profile);
    await r.settings.setWeightUnit(unit);
    if (weekStart != null) await r.settings.setWeekStart(weekStart);
    for (final e in entries) {
      await r.body.add(
        BodyMeasurementInput(
          measuredAt: const FixedOffsetZone(0).fromWallClock(e.at),
          weightKg: e.kg,
          bodyFatPercent: e.fat,
          values: e.values,
        ),
      );
    }
  });
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: Routes.toolsWeight,
    locale: locale,
  );
  await settle(tester);
  await tester.tap(find.text(Strings.tabGraph));
  await tester.pumpAndSettle();
  return r;
}

LineChart _chart(WidgetTester tester) => tester.widget(find.byType(LineChart));

String? _mark(WidgetTester tester) => switch (_chart(tester).mark) {
  null => null,
  final m => '${m.text}${m.value}',
};

/// Where fraction [x] of the time axis is; [dy] below the chart's top.
Offset _on(WidgetTester tester, double x, {double dy = 120}) {
  final box = tester.getRect(find.byType(LineChart));
  // The y labels, wider in the test font, move the axis.
  final chart = find.byType(LineChart);
  final context = tester.element(chart);
  final labels = [
    for (final l in _chart(tester).yLabels)
      measureChartText(
        l,
        context.text.monoAxis,
        MediaQuery.textScalerOf(context),
      ).width,
  ];
  final first = labels.fold(22.0, math.max) + 16;
  return Offset(box.left + first + (box.width - 14 - first) * x, box.top + dy);
}

Future<void> _tapAt(WidgetTester tester, double x, {double dy = 120}) async {
  await tester.tapAt(_on(tester, x, dy: dy));
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String label) async {
  // "Weight" is also the page's title.
  final text = find.text(label);
  final chip = find.descendant(of: find.byType(PillChip), matching: text);
  final target = chip.evaluate().isEmpty ? text : chip;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

List<String> _texts(List<ChartXLabel> labels) => [
  for (final l in labels) l.text,
];

/// What the chart draws itself.
Finder get _painted => find.descendant(
  of: find.byType(LineChart),
  matching: find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter != null,
  ),
);

String _selectedRange(WidgetTester tester) => Strings.trendRangeSpoken(
  TrendRange.values.singleWhere(
    (r) =>
        tester
            .getSemantics(find.bySemanticsLabel(Strings.trendRangeSpoken(r)))
            .flagsCollection
            .isSelected ==
        Tristate.isTrue,
  ),
);

void main() {
  test('the seeded weights are weight_sample.csv', () {
    final file = File('docs/sprint9/weight_sample.csv');
    final rows = [
      for (final line in file.readAsLinesSync().skip(1))
        if (line.trim().split(',') case [final date, final kg])
          (LocalDate.tryParse(date)!, double.parse(kg)),
    ];
    expect([
      for (final (month, day, kg) in weightSample)
        (LocalDate(2026, month, day), kg),
    ], rows);
  });

  group('the sample (boards 190, 191)', () {
    testWidgets('opens on 3M: +3.2 kg, 7-day average and entries', (
      tester,
    ) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      expect(_selectedRange(tester), '3 months');
      expect(find.text('76.6 kg'), findsOneWidget);
      expect(find.text('Last 3 months'), findsOneWidget);
      expect(find.text('+3.2 kg'), findsOneWidget);
      expect(find.text('7-day average'), findsOneWidget);
      expect(find.text('Entries'), findsOneWidget);
      expect(_chart(tester).dots, hasLength(46));
      expect(
        [for (final l in _chart(tester).xLabels.first) l.text],
        ['1 Oct', '1 Nov', '1 Dec'],
      );
      expect(_chart(tester).yLabels, ['70', '72', '74', '76', '78']);
      expect(
        [
          for (final c in tester.widgetList<PillChip>(find.byType(PillChip)))
            c.label,
        ],
        ['Weight', 'Body fat', 'Muscle mass', 'Waist'],
      );
    });

    testWidgets('1Y: since 24 Feb, +11.1 kg, weekly', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      await _pick(tester, '1Y');
      expect(find.text('Since 24 Feb'), findsOneWidget);
      expect(find.text('+11.1 kg'), findsOneWidget);
      expect(find.text('Weekly average'), findsOneWidget);
      expect(find.text('Entries'), findsNothing);
      expect(_chart(tester).dots, isEmpty);
      expect(_chart(tester).line, hasLength(43));
      expect(_chart(tester).xLabels.map(_texts), contains(contains('Nov')));
      expect(_chart(tester).xLabels.map(_texts).first.first, 'Mar');
    });

    testWidgets('a flat month: labels with one decimal (Q102)', (tester) async {
      await _openGraph(
        tester,
        entries: [
          _e(DateTime(2026, 12, 2, 8), 74.2),
          _e(DateTime(2026, 12, 20, 8), 75),
        ],
      );
      await _pick(tester, '1M');
      expect(_chart(tester).yLabels, ['74.2', '74.4', '74.6', '74.8', '75.0']);
    });

    testWidgets('over several years January is its year', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightYears);
      await _pick(tester, 'All');
      final labels = _texts(_chart(tester).xLabels.first);
      expect(labels, containsAllInOrder(['2025', '2026']));
      expect(labels, isNot(contains('Jan')));
    });

    testWidgets('the range moves on when the app comes back another day', (
      tester,
    ) async {
      final r = await _openGraph(
        tester,
        entries: [
          _e(DateTime(2026, 12, 13, 8), 70),
          _e(DateTime(2026, 12, 23, 8), 71),
        ],
      );
      expect(_chart(tester).line.last.x, 1);
      r.clock.advance(const Duration(days: 10));
      ProviderScope.containerOf(
        tester.element(find.byType(LineChart)),
      ).read(resumeCountProvider.notifier).bump();
      await settle(tester);
      expect(_chart(tester).line.last.x, closeTo(0.5, 1e-9));
    });

    testWidgets('the other captions', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightYears);
      for (final (range, caption) in [
        ('1M', 'Last month'),
        ('6M', 'Last 6 months'),
        ('1Y', 'Last year'),
        ('All', 'Since 5 Mar 2024'),
      ]) {
        await _pick(tester, range);
        expect(find.text(caption), findsOneWidget, reason: range);
      }
      expect(find.text('Monthly average'), findsOneWidget);
    });

    testWidgets('lb', (tester) async {
      await _openGraph(
        tester,
        profile: SampleProfile.weightGraph,
        unit: WeightUnit.lb,
      );
      expect(find.text('168.87 lb'), findsOneWidget);
      await _tapAt(tester, 52 / 91);
      expect(_mark(tester), 'Sat, 14 Nov · 163.58 lb');
    });
  });

  group('a tap (BODY-20)', () {
    testWidgets('shows the nearest entry, moves, and is cleared', (
      tester,
    ) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      expect(_mark(tester), isNull);
      await _tapAt(tester, 52 / 91);
      expect(_mark(tester), 'Sat, 14 Nov · 74.2 kg');
      await _tapAt(tester, 1);
      expect(_mark(tester), 'Wed, 23 Dec · 76.6 kg');
      // Outside the chart.
      await tester.tap(find.text('+3.2 kg'));
      await tester.pumpAndSettle();
      expect(_mark(tester), isNull);
      // Another range, and another measurement.
      await _tapAt(tester, 0);
      expect(_mark(tester), 'Wed, 23 Sept · 73.4 kg');
      await _pick(tester, '1M');
      expect(_mark(tester), isNull);
      await _tapAt(tester, 0);
      expect(_mark(tester), isNotNull);
      await _pick(tester, 'Waist');
      await _pick(tester, 'Weight');
      expect(_mark(tester), isNull);
    });

    testWidgets('a week', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      await _pick(tester, '6M');
      // Thu 12 Nov, the middle of its week: 142 of 183 days.
      await _tapAt(tester, 142 / 183);
      expect(_mark(tester), 'Week of 9 Nov · 74.7 kg');
    });

    testWidgets('a month, and a week of another year', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightYears);
      await _pick(tester, 'All');
      await _tapAt(tester, 1);
      expect(_mark(tester), startsWith('Dec 2026 · '));
      await _pick(tester, '1Y');
      await _tapAt(tester, 0);
      expect(_mark(tester), contains('Dec 2025 · '));
    });

    testWidgets('US dates', (tester) async {
      await _openGraph(
        tester,
        profile: SampleProfile.weightGraph,
        locale: 'en_US',
      );
      await _tapAt(tester, 52 / 91);
      expect(_mark(tester), 'Sat, Nov 14 · 74.2 kg');
      expect(_chart(tester).xLabels.first.first.text, 'Oct 1');
    });

    testWidgets('the label never covers its point and stays in the chart', (
      tester,
    ) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      for (final range in ['1M', '3M', '6M', '1Y', 'All']) {
        await _pick(tester, range);
        for (var x = 0.0; x <= 1; x += 0.1) {
          await _tapAt(tester, x);
          final chart = tester.getRect(find.byType(LineChart));
          final label = tester.getRect(
            find
                .ancestor(
                  of: find.textContaining(' · ', findRichText: true),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final at = _chart(tester).mark!.at;
          final point = Offset(
            _on(tester, at.x).dx,
            chart.top + 222 - 212 * at.y,
          );
          expect(label.contains(point), isFalse, reason: '$range $x');
          expect(label.left, greaterThanOrEqualTo(chart.left));
          expect(label.right, lessThanOrEqualTo(chart.right));
        }
      }
    });

    testWidgets('a swipe that starts on the chart changes the tab', (
      tester,
    ) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      await tester.dragFrom(_on(tester, 0.3), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.byType(LineChart), findsNothing);
      expect(find.text('Wed, 23 Dec 2026'), findsOneWidget);
    });
  });

  testWidgets('the range is kept across measurements and tabs (BODY-16)', (
    tester,
  ) async {
    await _openGraph(tester, profile: SampleProfile.weightYears);
    await _pick(tester, '1Y');
    await _pick(tester, 'Body fat');
    expect(_selectedRange(tester), '1 year');
    await tester.tap(find.text(Strings.tabLog));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.tabGraph));
    await tester.pumpAndSettle();
    expect(_selectedRange(tester), '1 year');
    expect(find.text('Last year'), findsOneWidget);
  });

  testWidgets('weeks follow the setting (BODY-18)', (tester) async {
    await _openGraph(
      tester,
      profile: SampleProfile.weightGraph,
      weekStart: WeekStart.sun,
    );
    await _pick(tester, '6M');
    await _tapAt(tester, 142 / 183);
    expect(_mark(tester), startsWith('Week of 8 Nov · '));
  });

  group('little data (BODY-22)', () {
    testWidgets('one entry of a measurement: needs two, the row stays', (
      tester,
    ) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      await _pick(tester, 'Body fat');
      expect(find.text(Strings.bodyTrendNeedsTwo), findsOneWidget);
      expect(find.text('20.8 %'), findsOneWidget);
      expect(find.text(Strings.noValue), findsOneWidget);
      expect(find.text('3M'), findsOneWidget);
    });

    testWidgets('none in the range', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightYears);
      final full = tester.getSize(find.byType(LineChart));
      await _pick(tester, 'Biceps (cm)');
      await _pick(tester, '1M');
      expect(find.text(Strings.noEntriesInRange), findsOneWidget);
      expect(find.text(Strings.noValue), findsOneWidget);
      expect(find.text('Last month'), findsOneWidget);
      expect(tester.getSize(find.byType(LineChart)), full);
      // A tap there does nothing.
      await _tapAt(tester, 0.5);
      expect(_mark(tester), isNull);
    });

    testWidgets('one in the range: a dot and no line', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightYears);
      await _pick(tester, 'Body fat');
      await _pick(tester, '1M');
      expect(_chart(tester).line, hasLength(1));
      expect(find.text(Strings.noValue), findsOneWidget);
      expect(
        _painted,
        paints
          ..circle(radius: LineChart.dotRadius)
          ..circle(radius: 4),
      );
      expect(_painted, isNot(paints..path(style: PaintingStyle.stroke)));
    });

    testWidgets('what is drawn: entries, the line, a tapped point', (
      tester,
    ) async {
      await _openGraph(
        tester,
        entries: [
          _e(DateTime(2026, 12, 1, 8), 70),
          _e(DateTime(2026, 12, 20, 8), 72),
        ],
      );
      expect(_painted, paintsExactlyCountTimes(#drawCircle, 2));
      expect(_painted, paints..path(style: PaintingStyle.stroke));
      await _tapAt(tester, 1);
      // The point: its outline and its dot.
      expect(_painted, paintsExactlyCountTimes(#drawCircle, 4));
    });

    testWidgets('two entries today and nothing else', (tester) async {
      await _openGraph(
        tester,
        entries: [
          _e(DateTime(2026, 12, 23, 7), 70),
          _e(DateTime(2026, 12, 23, 19), 71),
        ],
      );
      for (final range in ['1M', '3M', '6M', '1Y', 'All']) {
        await _pick(tester, range);
        expect(tester.takeException(), isNull, reason: range);
        expect(find.text('Since 23 Dec'), findsOneWidget);
        expect(find.text('+1.0 kg'), findsOneWidget);
      }
    });
  });

  testWidgets('every kind of measurement draws its line', (tester) async {
    List<MeasurementValue> values(double by) => [
      MeasurementValue(kind: MeasurementKind.muscleMassPercent, value: 42 + by),
      MeasurementValue(kind: MeasurementKind.waterPercent, value: 55 + by),
      MeasurementValue(kind: MeasurementKind.waistCm, value: 84 + by),
      MeasurementValue(kind: MeasurementKind.chestCm, value: 100 + by),
      MeasurementValue(kind: _biceps, value: 35 + by, name: 'Arm', unit: 'cm'),
      MeasurementValue(kind: _biceps, value: 14 + by, name: 'Arm', unit: 'in'),
    ];
    await _openGraph(
      tester,
      entries: [
        _e(DateTime(2026, 11, 20, 8), 70, fat: 20, values: values(0)),
        _e(DateTime(2026, 12, 20, 8), 71, fat: 21, values: values(1)),
      ],
    );
    for (final (chip, change) in [
      ('Weight', '+1.0 kg'),
      ('Body fat', '+1 pt'),
      ('Muscle mass', '+1 pt'),
      ('Water', '+1 pt'),
      ('Waist', '+1.0 cm'),
      ('Chest', '+1.0 cm'),
      ('Arm (cm)', '+1 cm'),
      ('Arm (in)', '+1 in'),
    ]) {
      await _pick(tester, chip);
      expect(_chart(tester).line, hasLength(2), reason: chip);
      expect(find.text(change), findsOneWidget, reason: chip);
    }
  });

  group('accessibility (BODY-23)', () {
    testWidgets('the chart says what it shows', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      expect(
        find.bySemanticsLabel(
          'Weight graph, 3 months. Latest 76.6 kg. Last 3 months: +3.2 kg.',
        ),
        findsOneWidget,
      );
      await _pick(tester, 'Body fat');
      expect(
        find.bySemanticsLabel(
          'Body fat graph, 3 months. ${Strings.bodyTrendNeedsTwo} '
          'Latest 20.8 %.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the ranges: 44 dp targets, a selected state', (tester) async {
      await _openGraph(tester, profile: SampleProfile.weightGraph);
      for (final range in TrendRange.values) {
        final option = find.bySemanticsLabel(Strings.trendRangeSpoken(range));
        expect(
          tester.getSemantics(option),
          isSemantics(
            isButton: true,
            isInMutuallyExclusiveGroup: true,
            hasSelectedState: true,
            isSelected: range == TrendRange.months3,
            hasTapAction: true,
          ),
        );
        expect(tester.getSize(option).height, 44);
        expect(tester.getSize(option).width, greaterThanOrEqualTo(44));
      }
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    });
  });

  group('date labels are whole and never cut off (BODY-19)', () {
    // 6.6 dp a letter, a chart of 316 with its first day at 38.
    List<({double left, String text})> place(
      List<List<ChartXLabel>> sets, {
      double width = 316,
    }) => LineChart.placeXLabels(
      sets,
      width: width,
      centre: (x) => 38 + (width - 52) * x,
      widthOf: (s) => s.length * 6.6,
    );

    test('the first set that fits', () {
      List<ChartXLabel> every(int n) => [
        for (var i = 0; i < 12; i += n) (x: i / 11, text: 'Mar'),
      ];
      // 24 dp apart: 19.8 wide labels need 27.8.
      expect(place([every(1), every(2)]), hasLength(6));
      expect(place([every(2), every(3)]), hasLength(6));
    });

    test('moved inwards at the edges', () {
      final labels = place([
        [(x: 0, text: '23 September'), (x: 1, text: '23 December')],
      ]);
      expect(labels.first.left, 0);
      expect(labels.last.left + 11 * 6.6, closeTo(316, 1e-9));
    });

    test('nothing overlaps for any length of data', () {
      final today = LocalDate(2026, 12, 23);
      for (final width in [220.0, 316.0]) {
        for (var days = 0; days < 9000; days += 37) {
          BodyMeasurement on(LocalDate d) => BodyMeasurement(
            id: '$d',
            measuredAt: const FixedOffsetZone(0).fromWallClock(d.toDateTime()),
            weightKg: 70,
            bodyFatPercent: null,
            notes: null,
            values: const [],
          );
          for (final range in TrendRange.values) {
            final t = BodyTrends.of(
              [on(today.addDays(-days)), on(today)],
              BodyMetric.weight,
              unit: WeightUnit.kg,
              range: range,
              today: today,
              weekStart: WeekStart.mon,
            );
            final labels = place([
              for (final set in t.ticks)
                [
                  for (final tick in set)
                    (
                      x: t.xOf(tick.date),
                      text: tick.kind == TrendTickKind.month
                          ? 'Sept'
                          : '1 Sept',
                    ),
                ],
            ], width: width);
            expect(labels, isNotEmpty, reason: '$days $range');
            for (final (i, l) in labels.indexed) {
              expect(l.left, greaterThanOrEqualTo(0));
              final right = l.left + l.text.length * 6.6;
              final next = i + 1 < labels.length
                  ? labels[i + 1].left
                  : width + LineChart.xLabelGap;
              expect(
                right + LineChart.xLabelGap,
                lessThanOrEqualTo(next + 1e-6),
                reason: '$days $range $width',
              );
            }
          }
        }
      }
    });
  });

  testWidgets('no overflow at any width and text size', (tester) async {
    for (final width in [320.0, 360.0, 412.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        await _openGraph(tester, profile: SampleProfile.weightYears);
        tester.view.physicalSize = Size(width * 3, 900 * 3);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        for (final range in ['1M', '3M', '6M', '1Y', 'All']) {
          await _pick(tester, range);
          expect(
            tester.takeException(),
            isNull,
            reason: '$width $scale $range',
          );
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      }
    }
  });
}
