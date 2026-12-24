import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/confirm_dialog.dart';
import 'package:workoutlog/shared/widgets/stepper_card.dart';
import 'package:workoutlog/shared/widgets/warning_line.dart';

import '../helpers/date_time_pickers.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Weight as cards (FIX-62, BODY-8 to BODY-14, boards 187 to 189 and 192).
const _muscle = MeasurementKind.muscleMassPercent;
const _water = MeasurementKind.waterPercent;
const _waist = MeasurementKind.waistCm;
const _chest = MeasurementKind.chestCm;

MeasurementValue _v(MeasurementKind kind, double value) =>
    MeasurementValue(kind: kind, value: value);

MeasurementValue _c(String name, String? unit, double value) =>
    MeasurementValue(
      kind: MeasurementKind.custom,
      value: value,
      name: name,
      unit: unit,
    );

typedef _Entry = ({double kg, double? fat, List<MeasurementValue> values});

_Entry _e(double kg, {double? fat, List<MeasurementValue> values = const []}) =>
    (kg: kg, fat: fat, values: values);

/// Entries on 1 Oct, 2 Oct, ... (oldest first), then the Weight page, or
/// Edit entry of the entry at [edit].
Future<(TestRepos, List<String>)> _open(
  WidgetTester tester,
  List<_Entry> entries, {
  WeightUnit unit = WeightUnit.kg,
  int? edit,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ids = <String>[];
  await tester.runAsync(() async {
    await r.settings.setWeightUnit(unit);
    for (final (i, e) in entries.indexed) {
      final m = await r.body.add(
        BodyMeasurementInput(
          measuredAt: at(2026, 10, 1 + i, 8),
          weightKg: e.kg,
          bodyFatPercent: e.fat,
          values: e.values,
        ),
      );
      ids.add(m.id);
    }
  });
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: edit == null
        ? Routes.toolsWeight
        : Routes.editMeasurement(ids[edit]),
  );
  await settle(tester);
  return (r, ids);
}

List<String> _labels(WidgetTester tester) => [
  for (final c in tester.widgetList<StepperCard>(find.byType(StepperCard)))
    c.label,
];

String _value(WidgetTester tester, String label) => tester
    .widgetList<StepperCard>(find.byType(StepperCard))
    .firstWhere((c) => c.label == label)
    .value;

Finder _card(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(StepperCard));

Finder _chip(String name) => find.text(Strings.addMeasurementChip(name));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pump();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.tap(
    find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}.*Tap to type')),
  );
  await settle(tester);
  await tester.enterText(find.byType(TextField).last, text);
  await tester.tap(find.text(Strings.save));
  await settle(tester);
}

Future<void> _custom(WidgetTester tester, String name, String unit) async {
  await tester.tap(_chip(Strings.customMeasurement));
  await settle(tester);
  final fields = find.descendant(
    of: find.byType(AppDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), unit);
  await tester.tap(find.text(Strings.add));
  await settle(tester);
}

Future<List<BodyMeasurement>> _all(WidgetTester tester, TestRepos r) =>
    db(tester, () => r.body.watchAll().first);

Future<void> _save(WidgetTester tester, [String label = Strings.saveEntry]) =>
    tester.tap(find.text(label)).then((_) => settle(tester));

void main() {
  group('which cards (BODY-10, BODY-11)', () {
    testWidgets('the very first entry: only Weight, the rest chips (192)', (
      tester,
    ) async {
      await _open(tester, const []);
      expect(_labels(tester), ['Weight (kg)']);
      for (final name in [
        'Body fat',
        'Muscle mass',
        'Water',
        'Waist',
        'Chest',
        Strings.customMeasurement,
      ]) {
        expect(_chip(name), findsOneWidget, reason: name);
      }
      expect(find.bySemanticsLabel(RegExp('^Remove')), findsNothing);
      expect(
        tester.getSize(find.byType(StepperCard)).width,
        350,
        reason: 'full width',
      );
    });

    testWidgets('an entry with only a weight brings no card back', (
      tester,
    ) async {
      await _open(tester, [_e(76)]);
      expect(_labels(tester), ['Weight (kg)']);
      expect(_value(tester, 'Weight (kg)'), '76');
    });

    testWidgets('the last 3 entries, in the fixed order (188)', (tester) async {
      await _open(tester, [
        _e(75, values: [_v(_chest, 100)]),
        _e(75, values: [_v(_waist, 84)]),
        _e(76),
        _e(76.6, fat: 20.8, values: [_v(_muscle, 42.1)]),
      ]);
      expect(_labels(tester), [
        'Weight (kg)',
        'Body fat (%)',
        'Muscle mass (%)',
        'Waist (cm)',
      ]);
      expect(_chip('Water'), findsOneWidget);
      expect(_chip('Chest'), findsOneWidget, reason: 'the 4th last entry');
      expect(_chip('Waist'), findsNothing);
    });

    testWidgets('1 to 5 cards: an odd number gives Weight the full row', (
      tester,
    ) async {
      await _open(tester, const []);
      Rect rect(String label) => tester.getRect(_card(label));
      const half = (350 - 12) / 2;

      await _tap(tester, _chip('Chest')); // 2
      expect(rect('Weight (kg)').width, half);
      expect(rect('Chest (cm)').top, rect('Weight (kg)').top);
      expect(rect('Chest (cm)').left - rect('Weight (kg)').right, 12);

      await _tap(tester, _chip('Body fat')); // 3
      expect(rect('Weight (kg)').width, 350);
      expect(rect('Body fat (%)').top - rect('Weight (kg)').bottom, 12);
      expect(rect('Body fat (%)').width, half);
      expect(rect('Chest (cm)').top, rect('Body fat (%)').top);
      expect(rect('Chest (cm)').left, greaterThan(rect('Body fat (%)').right));

      await _tap(tester, _chip('Water')); // 4
      expect(rect('Weight (kg)').width, half);
      expect(rect('Body fat (%)').top, rect('Weight (kg)').top);
      expect(rect('Water (%)').top, rect('Chest (cm)').top);

      await _custom(tester, 'Biceps', 'cm'); // 5
      expect(rect('Weight (kg)').width, 350);
      expect(_labels(tester), [
        'Weight (kg)',
        'Body fat (%)',
        'Water (%)',
        'Chest (cm)',
        'Biceps (cm)',
      ]);
      expect(rect('Biceps (cm)').top, rect('Chest (cm)').top);
    });

    testWidgets('an untouched form follows an edited entry, a touched one '
        'keeps its cards', (tester) async {
      final (r, ids) = await _open(tester, [_e(75), _e(76)]);
      Future<void> update(double kg, List<MeasurementValue> values) async {
        await db(
          tester,
          () => r.body.update(
            ids.last,
            BodyMeasurementInput(
              measuredAt: at(2026, 10, 2, 8),
              weightKg: kg,
              values: values,
            ),
          ),
        );
        await settle(tester);
      }

      await update(77, [_v(_waist, 84)]);
      expect(_labels(tester), ['Weight (kg)', 'Waist (cm)']);
      expect(_value(tester, 'Weight (kg)'), '77');
      await _tap(tester, find.bySemanticsLabel(Strings.increaseWeight));
      await update(70, [_v(_water, 50)]);
      expect(_labels(tester), ['Weight (kg)', 'Waist (cm)']);
      expect(_value(tester, 'Weight (kg)'), '78');
    });
  });

  group('starting values and "Last" (BODY-12)', () {
    testWidgets('a card left at "–" is not saved (FIX-62)', (tester) async {
      final (r, _) = await _open(tester, [
        _e(76.6, fat: 20.8, values: [_v(_muscle, 42.1), _c('Grip', null, 40)]),
      ]);
      expect(_value(tester, 'Body fat (%)'), Strings.noValue);
      expect(_value(tester, 'Muscle mass (%)'), Strings.noValue);
      expect(find.text('Last 42.1'), findsOneWidget);
      await _save(tester);
      final all = await _all(tester, r);
      expect(all, hasLength(2));
      expect(all.first.weightKg, 76.6);
      expect(all.first.bodyFatPercent, isNull);
      expect(all.first.values, isEmpty);
    });

    testWidgets('tapping "Last" fills it in; then the line is only text', (
      tester,
    ) async {
      final (r, _) = await _open(tester, [
        _e(76, fat: 20.8, values: [_v(_muscle, 42.123)]),
      ]);
      final last = find.bySemanticsLabel(
        Strings.useLastMeasurement('Muscle mass', '42.12'),
      );
      expect(last, findsOneWidget);
      expect(tester.getSize(last).height, 44);
      await _tap(tester, last);
      expect(_value(tester, 'Muscle mass (%)'), '42.12');
      expect(last, findsNothing);
      expect(find.text('Last 42.12'), findsOneWidget, reason: 'it stays');
      await _save(tester);
      final saved = (await _all(tester, r)).first;
      expect(saved.values.single.value, 42.123, reason: 'the stored number');
      expect(saved.bodyFatPercent, isNull);
    });

    testWidgets('− and + start from the last value', (tester) async {
      await _open(tester, [
        _e(76, fat: 20.8, values: [_v(_muscle, 42.1)]),
      ]);
      await _tap(
        tester,
        find.bySemanticsLabel(Strings.increaseField('Muscle mass')),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(Strings.decreaseField('Body fat')),
      );
      expect(_value(tester, 'Muscle mass (%)'), '43.1');
      expect(_value(tester, 'Body fat (%)'), '19.8');
    });

    testWidgets('never saved: no "Last", + starts at 1, − is off', (
      tester,
    ) async {
      await _open(tester, const []);
      await _tap(tester, _chip('Water'));
      expect(find.textContaining('Last'), findsNothing);
      final minus = find.bySemanticsLabel(Strings.decreaseField('Water'));
      expect(tester.getSemantics(minus), isSemantics(isEnabled: false));
      await _tap(tester, minus);
      expect(_value(tester, 'Water (%)'), Strings.noValue);
      await _tap(tester, find.bySemanticsLabel(Strings.increaseField('Water')));
      expect(_value(tester, 'Water (%)'), '1');
    });

    testWidgets('typed: up to 2 decimals, a percentage up to 100', (
      tester,
    ) async {
      final (r, _) = await _open(tester, [
        _e(76, values: [_v(_muscle, 42.1)]),
      ]);
      await _type(tester, 'Muscle mass (%)', '101');
      expect(find.byType(AppDialog), findsOneWidget, reason: 'refused');
      await tester.enterText(find.byType(TextField).last, '42,35');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      expect(_value(tester, 'Muscle mass (%)'), '42.35');
      await _save(tester);
      expect((await _all(tester, r)).first.values.single.value, 42.35);
    });
  });

  group('removing and custom ones (BODY-9, BODY-13)', () {
    testWidgets('the × removes Body fat from this entry only', (tester) async {
      final (r, _) = await _open(tester, [
        _e(76, fat: 20.8, values: [_v(_muscle, 42.1)]),
      ]);
      await _tap(tester, find.text('Last 20.8'));
      expect(_value(tester, 'Body fat (%)'), '20.8');
      final remove = find.bySemanticsLabel(
        Strings.removeMeasurement('Body fat'),
      );
      expect(tester.getSize(remove), const Size(44, 44));
      await _tap(tester, remove);
      expect(_labels(tester), ['Weight (kg)', 'Muscle mass (%)']);
      // A157: back through its chip, at "–" again.
      await _tap(tester, _chip('Body fat'));
      expect(_value(tester, 'Body fat (%)'), Strings.noValue);
      await _tap(tester, remove);
      await _save(tester);
      final all = await _all(tester, r);
      expect(all.first.bodyFatPercent, isNull);
      expect(all.last.bodyFatPercent, 20.8, reason: 'the old entry');
      expect(
        find.bySemanticsLabel(Strings.removeMeasurement('Weight')),
        findsNothing,
      );
    });

    testWidgets('"+ Custom": a name, then its card; saved with its unit', (
      tester,
    ) async {
      final (r, _) = await _open(tester, [_e(76)]);
      await _custom(tester, '  ', 'cm');
      expect(find.text(Strings.customNameRequired), findsOneWidget);
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      expect(_labels(tester), hasLength(1));

      await _custom(tester, ' Biceps ', ' cm ');
      expect(_labels(tester).last, 'Biceps (cm)');
      expect(_value(tester, 'Biceps (cm)'), Strings.noValue);
      await _custom(tester, 'Grip', '');
      expect(_labels(tester).last, 'Grip', reason: 'the unit is optional');
      await _type(tester, 'Biceps (cm)', '35.5');
      await _save(tester);
      final v = (await _all(tester, r)).first.values.single;
      expect(
        (v.kind, v.name, v.unit, v.value),
        (MeasurementKind.custom, 'Biceps', 'cm', 35.5),
      );
    });

    testWidgets('"Already added." for the same name and unit; another unit '
        'is another card', (tester) async {
      await _open(tester, [
        _e(76, values: [_c('Biceps', 'cm', 35.5), _v(_waist, 84)]),
      ]);
      Future<void> refused(String name, String unit) async {
        await _custom(tester, name, unit);
        expect(
          find.text(Strings.measurementAlreadyAdded),
          findsOneWidget,
          reason: '$name $unit',
        );
        await tester.tap(find.text(Strings.cancel));
        await settle(tester);
      }

      await refused('biceps', 'cm');
      await refused('Waist', 'cm');
      await refused('Weight', 'kg');
      expect(_labels(tester), hasLength(3));
      await _custom(tester, 'Biceps', 'in');
      expect(_labels(tester), [
        'Weight (kg)',
        'Waist (cm)',
        'Biceps (cm)',
        'Biceps (in)',
      ]);
    });

    testWidgets('a removed custom one is a chip, typed or saved before', (
      tester,
    ) async {
      await _open(tester, [
        _e(76, values: [_c('Thigh', 'cm', 55)]),
        for (var i = 0; i < 3; i++) _e(76),
      ]);
      // Saved, but not in the last 3 entries.
      expect(_labels(tester), ['Weight (kg)']);
      await _tap(tester, _chip('Thigh (cm)'));
      expect(find.text('Last 55'), findsOneWidget);
      await _custom(tester, 'Biceps', 'cm');
      await _tap(
        tester,
        find.bySemanticsLabel(Strings.removeMeasurement('Biceps (cm)')),
      );
      expect(_labels(tester), ['Weight (kg)', 'Thigh (cm)']);
      expect(_chip('Biceps (cm)'), findsOneWidget);
    });

    testWidgets('the pop-up fits above the keyboard of a small phone', (
      tester,
    ) async {
      await _open(tester, const []);
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      await tester.pump();
      await tester.ensureVisible(_chip(Strings.customMeasurement));
      await tester.pump();
      await tester.tap(_chip(Strings.customMeasurement));
      await settle(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(Strings.add));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(Strings.customNameRequired), findsOneWidget);
    });
  });

  group('a picked date and time are what is saved (TIME-4)', () {
    testWidgets('on a new entry, also when it is saved later', (tester) async {
      final (r, _) = await _open(tester, [_e(76)]);
      await pickTime(tester, '17:00', 7, 5);
      r.clock.set(DateTime(2026, 10, 12, 17, 30));
      await _save(tester);
      final m = (await _all(tester, r)).first.measuredAt;
      expect(m.localDate, LocalDate(2026, 10, 12));
      expect((m.wallClock.hour, m.wallClock.minute), (7, 5));
    });

    testWidgets('in Edit entry', (tester) async {
      final (r, ids) = await _open(tester, [_e(75), _e(76)], edit: 1);
      final before = (await _all(tester, r)).first.measuredAt.wallClock;
      final time =
          '${'${before.hour}'.padLeft(2, '0')}:'
          '${'${before.minute}'.padLeft(2, '0')}';
      await pickDay(tester, '02/10/2026', 5);
      await pickTime(tester, time, 7, 5);
      await _save(tester, Strings.saveChanges);
      final m = (await _all(tester, r)).firstWhere((m) => m.id == ids[1]);
      expect(m.measuredAt.localDate, LocalDate(2026, 10, 5));
      expect(
        (m.measuredAt.wallClock.hour, m.measuredAt.wallClock.minute),
        (7, 5),
      );
      expect(m.weightKg, 76);
    });
  });

  group('Edit entry (BODY-14)', () {
    // Typed in kg and cm; shown in lb and in: no number is on the 0.01 grid.
    final entries = [
      _e(75, fat: 21, values: [_v(_waist, 85)]),
      _e(
        76.6,
        fat: 20.8,
        values: [_c('Arm', 'cm', 35.123), _v(_waist, 84), _v(_muscle, 42.1)],
      ),
      _e(77, fat: 19, values: [_v(_waist, 80)]),
    ];

    testWidgets('opens with its own values; "Last" is the entry before it', (
      tester,
    ) async {
      await _open(tester, entries, edit: 1);
      expect(_labels(tester), [
        'Weight (kg)',
        'Body fat (%)',
        'Muscle mass (%)',
        'Waist (cm)',
        'Arm (cm)',
      ]);
      expect(_value(tester, 'Waist (cm)'), '84');
      expect(find.text('Last 85'), findsOneWidget);
      expect(find.text('Last 21'), findsOneWidget);
      expect(
        find.textContaining('Last'),
        findsNWidgets(2),
        reason: 'Muscle mass and Arm were never saved before it',
      );
    });

    testWidgets('an untouched value keeps its stored number, also when the '
        'typing dialog is confirmed or it is stepped there and back', (
      tester,
    ) async {
      final (r, ids) = await _open(
        tester,
        entries,
        edit: 1,
        unit: WeightUnit.lb,
      );
      expect(_value(tester, 'Waist (in)'), '33.07');
      await _type(tester, 'Waist (in)', '33.07');
      await _type(tester, 'Weight (lb)', '168.87');
      await _type(tester, 'Arm (cm)', '35.12');
      for (final step in [
        Strings.increaseWeight,
        Strings.decreaseWeight,
        Strings.increaseField('Waist'),
        Strings.decreaseField('Waist'),
      ]) {
        await _tap(tester, find.bySemanticsLabel(step));
      }
      // Nothing changed: the X does not ask (DISC-1).
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(find.byType(AppDialog), findsNothing);
      expect(find.text(Strings.titleEditEntry), findsNothing);

      final m = (await db(tester, () => r.body.byId(ids[1])))!;
      expect(m.weightKg, 76.6);
    });

    testWidgets('saving one change leaves every other number as stored', (
      tester,
    ) async {
      final (r, ids) = await _open(
        tester,
        entries,
        edit: 1,
        unit: WeightUnit.lb,
      );
      await _type(tester, 'Waist (in)', '33.07');
      await _type(tester, 'Muscle mass (%)', '43');
      await _save(tester, Strings.saveChanges);
      final m = (await db(tester, () => r.body.byId(ids[1])))!;
      expect(m.weightKg, 76.6);
      expect(m.bodyFatPercent, 20.8);
      expect(
        {for (final v in m.values) v.kind: v.value},
        {_muscle: 43, _waist: 84, MeasurementKind.custom: 35.123},
      );
    });

    testWidgets('removing a card and saving deletes that value', (
      tester,
    ) async {
      final (r, ids) = await _open(tester, entries, edit: 1);
      for (final name in ['Body fat', 'Waist']) {
        await _tap(
          tester,
          find.bySemanticsLabel(Strings.removeMeasurement(name)),
        );
      }
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.keepEditing));
      await settle(tester);
      await _save(tester, Strings.saveChanges);
      final m = (await db(tester, () => r.body.byId(ids[1])))!;
      expect(m.bodyFatPercent, isNull);
      expect(
        [for (final v in m.values) v.kind],
        [_muscle, MeasurementKind.custom],
      );
    });

    testWidgets('WARN-6: against the other entries, with Save anyway', (
      tester,
    ) async {
      await _open(tester, [_e(72), _e(72), _e(72), _e(100)], edit: 3);
      expect(find.byType(WarningLine), findsOneWidget);
      expect(find.text(Strings.saveAnyway), findsOneWidget);
      await _type(tester, 'Weight (kg)', '73');
      expect(find.byType(WarningLine), findsNothing);
      expect(find.text(Strings.saveChanges), findsOneWidget);
    });

    testWidgets('WARN-6: the edited entry does not count as one of the 3', (
      tester,
    ) async {
      await _open(tester, [_e(72), _e(72), _e(72)], edit: 2);
      await _type(tester, 'Weight (kg)', '715');
      expect(find.byType(WarningLine), findsNothing);
    });

    testWidgets('a card added and left at "–" is no change', (tester) async {
      await _open(tester, entries, edit: 1);
      await _tap(tester, _chip('Chest'));
      expect(_value(tester, 'Chest (cm)'), Strings.noValue);
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(find.text(Strings.titleEditEntry), findsNothing);
    });
  });

  testWidgets('WARN-6: the line stands under the row with the Weight card, '
      'and only Weight warns', (tester) async {
    await _open(tester, [
      for (var i = 0; i < 4; i++)
        _e(72, fat: 15, values: [_v(_muscle, 42), _v(_waist, 84)]),
    ]);
    await _type(tester, 'Waist (cm)', '800');
    await _type(tester, 'Muscle mass (%)', '1');
    expect(find.byType(WarningLine), findsNothing);
    await _type(tester, 'Weight (kg)', '715');
    final line = tester.getRect(find.byType(WarningLine));
    expect(line.top - tester.getRect(_card('Body fat (%)')).bottom, 12);
    expect(tester.getRect(_card('Waist (cm)')).top - line.bottom, 12);
    expect(find.text(Strings.saveAnyway), findsOneWidget);

    // With an odd number the Weight card's row is the card itself.
    await _tap(
      tester,
      find.bySemanticsLabel(Strings.removeMeasurement('Waist')),
    );
    expect(
      tester.getRect(find.byType(WarningLine)).top -
          tester.getRect(_card('Weight (kg)')).bottom,
      12,
    );
    await _type(tester, 'Weight (kg)', '72');
    expect(find.byType(WarningLine), findsNothing);
    expect(find.text(Strings.saveEntry), findsOneWidget);
  });

  group('the date of a new entry', () {
    Future<(TestRepos, FakeClock)> openAndSleep(
      WidgetTester tester, {
      Future<void> Function()? before,
    }) async {
      final (r, _) = await _open(tester, [_e(76)]);
      await before?.call();
      final clock = r.clock..set(DateTime(2026, 10, 13, 8));
      await comeBack(tester);
      return (r, clock);
    }

    testWidgets('is the moment it is saved, also when the page stayed open '
        'since yesterday', (tester) async {
      final (r, _) = await openAndSleep(tester);
      expect(find.text('13/10/2026'), findsOneWidget);
      await _save(tester);
      final newest = (await _all(tester, r)).first;
      expect(newest.measuredAt.localDate, LocalDate(2026, 10, 13));
    });

    testWidgets('a form left after a save starts at the new day too', (
      tester,
    ) async {
      final (r, _) = await openAndSleep(tester, before: () => _save(tester));
      await tester.tap(find.text(Strings.tabLog));
      await settle(tester);
      await _save(tester);
      expect(
        [for (final m in await _all(tester, r)) m.measuredAt.localDate.day],
        [13, 12, 1],
      );
    });

    testWidgets('a picked one stays', (tester) async {
      final (r, _) = await openAndSleep(
        tester,
        before: () async {
          await tester.tap(find.text('12/10/2026'));
          await settle(tester);
          await tester.tap(find.text('10').last);
          await tester.tap(find.text(Strings.ok).last);
          await settle(tester);
          expect(find.text('10/10/2026'), findsOneWidget);
        },
      );
      expect(find.text('10/10/2026'), findsOneWidget);
      await _save(tester);
      expect(
        (await _all(tester, r)).first.measuredAt.localDate,
        LocalDate(2026, 10, 10),
      );
    });
  });
}
