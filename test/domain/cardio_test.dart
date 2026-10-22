import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/cardio.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/number_input.dart';

CardioField preset(CardioPreset p, {bool hidden = false}) => CardioField(
  id: p.name,
  exerciseId: 'x',
  preset: p,
  position: p.index + 1,
  hidden: hidden,
);

CardioField custom(
  String name, {
  double step = 1,
  String? unit,
  int position = 10,
  bool hidden = false,
}) => CardioField(
  id: name,
  exerciseId: 'x',
  name: name,
  unit: unit,
  step: step,
  position: position,
  hidden: hidden,
);

EntryDetail session(
  String id,
  LocalDate date,
  int seconds, [
  Map<String, double> values = const {},
]) => EntryDetail(
  entry: Entry(
    id: id,
    exerciseId: 'x',
    status: EntryStatus.finished,
    performedAt: ZonedInstant(
      DateTime.utc(date.year, date.month, date.day, 7).millisecondsSinceEpoch,
      0,
    ),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: 0,
    durationSeconds: seconds,
  ),
  exercise: const Exercise(
    id: 'x',
    name: 'Stairmaster',
    type: ExerciseType.cardio,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  sets: const [],
  cardioValues: values,
);

void main() {
  group('CardioDuration.format (CARDIO-5)', () {
    test('MM:SS under an hour', () {
      expect(CardioDuration.format(0), '00:00');
      expect(CardioDuration.format(1), '00:01');
      expect(CardioDuration.format(25 * 60), '25:00');
      expect(CardioDuration.format(59 * 60 + 59), '59:59');
    });

    test('H:MM:SS from one hour', () {
      expect(CardioDuration.format(3600), '1:00:00');
      expect(CardioDuration.format(3600 + 5 * 60 + 7), '1:05:07');
      expect(CardioDuration.format(24 * 3600), '24:00:00');
    });

    test('negative shows as zero', () {
      expect(CardioDuration.format(-5), '00:00');
    });
  });

  group('CardioDuration.parse (CARDIO-5: mm:ss, h:mm:ss or minutes)', () {
    int? ok(String s) {
      final r = CardioDuration.parse(s);
      expect(r.error, isNull, reason: s);
      return r.value;
    }

    NumberInputError? error(String s) => CardioDuration.parse(s).error;

    test('plain minutes', () {
      expect(ok('25'), 25 * 60);
      expect(ok(' 0 '), 0);
      expect(ok('90'), 90 * 60);
    });

    test('mm:ss', () {
      expect(ok('25:00'), 1500);
      expect(ok('0:45'), 45);
      expect(ok('75:30'), 75 * 60 + 30);
      expect(ok('5:5'), 305);
    });

    test('h:mm:ss', () {
      expect(ok('1:05:07'), 3907);
      expect(ok('0:00:01'), 1);
      expect(ok('24:00:00'), 86400);
    });

    test('rejects bad input', () {
      expect(error(''), NumberInputError.empty);
      expect(error('abc'), NumberInputError.invalid);
      expect(error('1:2:3:4'), NumberInputError.invalid);
      expect(error('10:60'), NumberInputError.invalid);
      expect(error('1:60:00'), NumberInputError.invalid);
      expect(error(':30'), NumberInputError.invalid);
      expect(error('12.5'), NumberInputError.invalid);
      expect(error('-5'), NumberInputError.negative);
    });

    test('over 24 hours is too large', () {
      expect(error('24:00:01'), NumberInputError.tooLarge);
      expect(error('1441'), NumberInputError.tooLarge);
    });
  });

  group('CardioDuration.step (minus/plus = one minute)', () {
    test('adds and removes a minute', () {
      expect(CardioDuration.step(1500, 1), 1560);
      expect(CardioDuration.step(1500, -1), 1440);
    });

    test('never below zero or above 24 h', () {
      expect(CardioDuration.step(30, -1), 0);
      expect(CardioDuration.step(0, -1), 0);
      expect(CardioDuration.step(86400 - 10, 1), 86400);
    });
  });

  group('CardioUnits (CARDIO-3, CARDIO-14)', () {
    test('display units follow the distance setting', () {
      expect(
        CardioUnits.of(CardioPreset.distance, DistanceUnit.km),
        CardioUnit.km,
      );
      expect(
        CardioUnits.of(CardioPreset.distance, DistanceUnit.mi),
        CardioUnit.mi,
      );
      expect(
        CardioUnits.of(CardioPreset.speed, DistanceUnit.km),
        CardioUnit.kmh,
      );
      expect(
        CardioUnits.of(CardioPreset.speed, DistanceUnit.mi),
        CardioUnit.mph,
      );
      expect(
        CardioUnits.of(CardioPreset.incline, DistanceUnit.mi),
        CardioUnit.percent,
      );
      expect(CardioUnits.of(CardioPreset.level, DistanceUnit.km), isNull);
      expect(
        CardioUnits.of(CardioPreset.heart, DistanceUnit.km),
        CardioUnit.bpm,
      );
      expect(
        CardioUnits.of(CardioPreset.calories, DistanceUnit.km),
        CardioUnit.kcal,
      );
    });

    test('distance is stored in metres, speed in km/h', () {
      const km = DistanceUnit.km;
      const mi = DistanceUnit.mi;
      final d = preset(CardioPreset.distance);
      final s = preset(CardioPreset.speed);
      expect(CardioUnits.toStored(d, 5.2, km), closeTo(5200, 1e-9));
      expect(CardioUnits.toDisplay(d, 5200, km), 5.2);
      expect(CardioUnits.toStored(d, 1, mi), closeTo(1609.344, 1e-9));
      expect(CardioUnits.toDisplay(d, 1609.344, mi), 1);
      expect(CardioUnits.toStored(s, 8.5, km), 8.5);
      expect(CardioUnits.toStored(s, 5, mi), closeTo(8.04672, 1e-9));
      expect(CardioUnits.toDisplay(s, 8.04672, mi), 5);
    });

    test('a value typed in mi shows the same after storage (UNIT-7)', () {
      final d = preset(CardioPreset.distance);
      for (final typed in [0.1, 3.1, 6.25, 13.11, 26.22]) {
        final stored = CardioUnits.toStored(d, typed, DistanceUnit.mi);
        expect(CardioUnits.toDisplay(d, stored, DistanceUnit.mi), typed);
      }
    });

    test('other presets and custom fields are stored as shown', () {
      final c = custom('Floors', unit: 'floors');
      expect(CardioUnits.toStored(c, 52, DistanceUnit.mi), 52);
      expect(CardioUnits.toDisplay(c, 52, DistanceUnit.mi), 52);
      final cal = preset(CardioPreset.calories);
      expect(CardioUnits.toDisplay(cal, 280, DistanceUnit.mi), 280);
    });
  });

  group('CardioLog.prefill (CARDIO-6)', () {
    final level = preset(CardioPreset.level);
    final calories = preset(CardioPreset.calories);
    final floors = custom('Floors');
    final hiddenHeart = preset(CardioPreset.heart, hidden: true);
    final fields = [level, calories, hiddenHeart, floors];

    test('nothing logged: 00:00 and empty fields', () {
      final v = CardioLog.prefill(fields: fields);
      expect(v.durationSeconds, 0);
      expect(v.values, isEmpty);
    });

    test('from the most recent finished session, visible fields only', () {
      final v = CardioLog.prefill(
        fields: fields,
        last: const CardioData(
          durationSeconds: 1500,
          values: {'level': 8, 'calories': 280, 'heart': 130, 'Floors': 52},
        ),
      );
      expect(v.durationSeconds, 1500);
      expect(v.values, {'level': 8, 'calories': 280, 'Floors': 52});
    });

    test('a draft wins over the last session', () {
      final v = CardioLog.prefill(
        fields: fields,
        draft: const CardioData(durationSeconds: 600, values: {'level': 4}),
        last: const CardioData(durationSeconds: 1500, values: {'level': 8}),
      );
      expect(v, const CardioData(durationSeconds: 600, values: {'level': 4}));
    });
  });

  group('CardioLog.stepValue (CARDIO-3 steps)', () {
    const km = DistanceUnit.km;

    test('steps in the display unit by the field step', () {
      final cal = preset(CardioPreset.calories);
      expect(CardioLog.stepValue(cal, 280, 1, km), 290);
      expect(CardioLog.stepValue(cal, 280, -1, km), 270);
      final level = preset(CardioPreset.level);
      expect(CardioLog.stepValue(level, 8, 1, km), 9);
      final incline = preset(CardioPreset.incline);
      expect(CardioLog.stepValue(incline, 2, 1, km), 2.5);
      final floors = custom('Floors', step: 5);
      expect(CardioLog.stepValue(floors, 52, 1, km), 57);
    });

    test('distance steps 0.1 of the shown unit', () {
      final d = preset(CardioPreset.distance);
      expect(CardioLog.stepValue(d, 5200, 1, km), closeTo(5300, 1e-6));
      final mi = CardioLog.stepValue(d, 1609.344, 1, DistanceUnit.mi)!;
      expect(CardioUnits.toDisplay(d, mi, DistanceUnit.mi), 1.1);
    });

    test('no float noise: 0.1 steps stay on the grid', () {
      final tenth = custom('Rpm', step: 0.1);
      double? v = 0;
      for (var i = 0; i < 7; i++) {
        v = CardioLog.stepValue(tenth, v, 1, km);
      }
      expect(v, 0.7);
    });

    test('preset steps: incline 0.5, level 1, heart rate 1', () {
      final incline = preset(CardioPreset.incline);
      expect(CardioLog.stepOf(incline), 0.5);
      expect(CardioLog.stepValue(incline, 3, -1, km), 2.5);
      expect(CardioLog.stepValue(incline, null, 1, km), 0.5);
      final level = preset(CardioPreset.level);
      expect(CardioLog.stepOf(level), 1);
      expect(CardioLog.stepValue(level, 8, -1, km), 7);
      expect(CardioLog.stepValue(level, null, 1, km), 1);
      final heart = preset(CardioPreset.heart);
      expect(CardioLog.stepOf(heart), 1);
      expect(CardioLog.stepValue(heart, 130, 1, km), 131);
      expect(CardioLog.stepValue(heart, 130, -1, km), 129);
    });

    test('empty: plus starts at one step, minus stays empty', () {
      final cal = preset(CardioPreset.calories);
      expect(CardioLog.stepValue(cal, null, 1, km), 10);
      expect(CardioLog.stepValue(cal, null, -1, km), isNull);
    });

    test('kept within 0..9999 of the shown unit', () {
      final cal = preset(CardioPreset.calories);
      expect(CardioLog.stepValue(cal, 5, -1, km), 0);
      expect(CardioLog.stepValue(cal, 9995, 1, km), 9999);
    });
  });

  group('allowed characters (UNIT-5)', () {
    bool allows(String pattern, String text) =>
        text.split('').every(RegExp(pattern).hasMatch);

    test('heart rate takes digits only; other fields either separator', () {
      final heart = preset(CardioPreset.heart);
      expect(CardioLog.isWholeNumber(heart), isTrue);
      expect(CardioLog.allowedChars(heart), '[0-9]');
      expect(allows(CardioLog.allowedChars(heart), '130'), isTrue);
      expect(allows(CardioLog.allowedChars(heart), '130.5'), isFalse);
      for (final f in [
        preset(CardioPreset.distance),
        preset(CardioPreset.speed),
        preset(CardioPreset.incline),
        preset(CardioPreset.level),
        preset(CardioPreset.calories),
        custom('Floors'),
      ]) {
        expect(CardioLog.isWholeNumber(f), isFalse, reason: f.id);
        final p = CardioLog.allowedChars(f);
        expect(allows(p, '8.5'), isTrue, reason: f.id);
        expect(allows(p, '8,5'), isTrue, reason: f.id);
        expect(allows(p, '-8'), isFalse, reason: f.id);
        expect(allows(p, '8e2'), isFalse, reason: f.id);
      }
    });

    test('a duration takes digits and colons', () {
      const p = CardioDuration.allowedChars;
      expect(allows(p, '1:05:07'), isTrue);
      expect(allows(p, '25'), isTrue);
      expect(allows(p, '25.5'), isFalse);
      expect(allows(p, '25,5'), isFalse);
      expect(allows(p, '-1'), isFalse);
    });
  });

  group('CardioLog.parseValue (UNIT-5)', () {
    test('decimals for most fields, whole numbers for heart rate', () {
      final cal = preset(CardioPreset.calories);
      expect(CardioLog.parseValue(cal, '280,5').value, 280.5);
      final heart = preset(CardioPreset.heart);
      expect(CardioLog.parseValue(heart, '130').value, 130);
      expect(
        CardioLog.parseValue(heart, '130.5').error,
        NumberInputError.notWhole,
      );
    });

    test('empty clears the field', () {
      final r = CardioLog.parseValue(preset(CardioPreset.level), '  ');
      expect(r.value, isNull);
      expect(r.error, isNull);
      expect(r.cleared, isTrue);
    });

    test('limits as UNIT-5', () {
      final cal = preset(CardioPreset.calories);
      expect(
        CardioLog.parseValue(cal, '10000').error,
        NumberInputError.tooLarge,
      );
      expect(
        CardioLog.parseValue(cal, '1.234').error,
        NumberInputError.tooManyDecimals,
      );
    });
  });

  group('CardioLog.toSave (CARDIO-6, CARDIO-7)', () {
    final level = preset(CardioPreset.level);
    final heart = preset(CardioPreset.heart, hidden: true);

    test('nothing under one second', () {
      expect(
        CardioLog.toSave(const CardioData(durationSeconds: 0), [level]),
        isNull,
      );
      expect(CardioLog.canFinish(0), isFalse);
      expect(CardioLog.canFinish(1), isTrue);
    });

    test('keeps only visible fields of the activity', () {
      final data = CardioLog.toSave(
        const CardioData(
          durationSeconds: 60,
          values: {'level': 5, 'heart': 120, 'gone': 3},
        ),
        [level, heart],
      );
      expect(data, const CardioData(durationSeconds: 60, values: {'level': 5}));
    });
  });

  group('CardioRows (CARDIO-8)', () {
    final level = preset(CardioPreset.level);
    final calories = preset(CardioPreset.calories);
    final heart = preset(CardioPreset.heart, hidden: true);
    final incline = preset(CardioPreset.incline, hidden: true);
    final floors = custom('Floors');

    test('duration first, then fields in order', () {
      final rows = CardioRows.of(
        const CardioData(
          durationSeconds: 1500,
          values: {'level': 8, 'calories': 280, 'Floors': 52},
        ),
        [level, calories, floors],
      );
      expect(
        [for (final r in rows) r.field?.id],
        [null, 'level', 'calories', 'Floors'],
      );
      expect(rows.first.seconds, 1500);
      expect(rows[2].value, 280);
    });

    test('hidden fields only with a value; visible ones always', () {
      final rows = CardioRows.of(
        const CardioData(durationSeconds: 60, values: {'heart': 130}),
        [level, heart, incline],
      );
      expect([for (final r in rows) r.field?.id], [null, 'level', 'heart']);
      expect(rows[1].value, isNull);
    });

    test('values only: drafts and Home leave empty fields out', () {
      final rows = CardioRows.of(
        const CardioData(durationSeconds: 60, values: {'calories': 10}),
        [level, calories],
        withEmpty: false,
      );
      expect([for (final r in rows) r.field?.id], [null, 'calories']);
    });
  });

  group('CardioFieldEdits.changes (CARDIO-10, Save changes)', () {
    final level = preset(CardioPreset.level);
    final calories = preset(CardioPreset.calories);
    final speed = preset(CardioPreset.speed, hidden: true);
    final floors = custom('Floors', unit: 'floors');
    final rpm = custom('Rpm', hidden: true);
    final before = [level, calories, speed, floors, rpm];
    CustomFieldEdit edit(CardioField f, {bool? on}) => CustomFieldEdit(
      id: f.id,
      name: f.name!,
      unit: f.unit,
      step: f.step!,
      on: on ?? !f.hidden,
    );

    test('nothing changed: nothing to do', () {
      expect(
        CardioFieldEdits.changes(
          before: before,
          presetsOn: {CardioPreset.level, CardioPreset.calories},
          customs: [edit(floors), edit(rpm)],
        ),
        isEmpty,
      );
    });

    test('presets: turn on a hidden or new one, turn off a shown one', () {
      final ops = CardioFieldEdits.changes(
        before: before,
        presetsOn: {CardioPreset.level, CardioPreset.speed, CardioPreset.heart},
        customs: [edit(floors), edit(rpm)],
      );
      expect(ops, [
        const SetPresetEnabled(CardioPreset.speed, enabled: true),
        const SetPresetEnabled(CardioPreset.heart, enabled: true),
        const SetPresetEnabled(CardioPreset.calories, enabled: false),
      ]);
    });

    test('custom fields: edit, hide, show, add; a new one turned off is '
        'never created', () {
      final ops = CardioFieldEdits.changes(
        before: before,
        presetsOn: {CardioPreset.level, CardioPreset.calories},
        customs: [
          const CustomFieldEdit(
            id: 'Floors',
            name: 'Floors',
            unit: 'fl',
            step: 5,
            on: false,
          ),
          edit(rpm, on: true),
          const CustomFieldEdit(name: 'Watts', unit: 'W', step: 10),
          const CustomFieldEdit(name: 'Gone', step: 1, on: false),
        ],
      );
      expect(ops, [
        const UpdateCustomField('Floors', name: 'Floors', unit: 'fl', step: 5),
        const SetFieldHidden('Floors', hidden: true),
        const SetFieldHidden('Rpm', hidden: false),
        const AddCustomField(name: 'Watts', unit: 'W', step: 10),
      ]);
    });

    test('a new activity: presets in catalog order, then custom fields', () {
      expect(
        CardioFieldEdits.specs(
          presetsOn: {CardioPreset.calories, CardioPreset.level},
          customs: const [
            CustomFieldEdit(name: 'Floors', unit: 'floors', step: 1),
            CustomFieldEdit(name: 'Off', step: 1, on: false),
          ],
        ).map((s) => s.preset?.name ?? s.name),
        ['level', 'calories', 'Floors'],
      );
    });
  });

  group('CardioSessionEdit.fieldsShown (CARDIO-4, CARDIO-8)', () {
    final level = preset(CardioPreset.level);
    final calories = preset(CardioPreset.calories, hidden: true);
    final heart = preset(CardioPreset.heart, hidden: true);
    final distance = preset(CardioPreset.distance);
    final floors = custom('Floors', position: 2);
    final rpm = custom('Rpm', position: 1, hidden: true);

    test('visible fields always; hidden ones only with a value', () {
      final shown = CardioSessionEdit.fieldsShown(
        [level, calories, heart, distance, floors, rpm],
        {'calories': 280},
      );
      expect(
        [for (final f in shown) f.id],
        ['distance', 'level', 'calories', 'Floors'],
      );
    });

    test('display order: presets by catalog, then custom by position', () {
      final shown = CardioSessionEdit.fieldsShown(
        [floors, rpm, heart, level, distance],
        {'Rpm': 90, 'heart': 130},
      );
      expect(
        [for (final f in shown) f.id],
        ['distance', 'level', 'heart', 'Rpm', 'Floors'],
      );
    });

    test('nothing hidden with a value: the visible fields only', () {
      expect(
        [
          for (final f in CardioSessionEdit.fieldsShown([calories, level], {}))
            f.id,
        ],
        ['level'],
      );
      expect(CardioSessionEdit.fieldsShown(const [], {'x': 1}), isEmpty);
    });
  });

  group('CardioSessionEdit.validate (CARDIO-8)', () {
    final d = preset(CardioPreset.distance);
    final level = preset(CardioPreset.level);
    final heart = preset(CardioPreset.heart);
    CardioFieldInput input(
      CardioField f,
      String text, {
      String? initial,
      double? stored,
    }) => (field: f, text: text, initialText: initial ?? text, stored: stored);

    test('untouched values keep their exact stored number', () {
      final r = CardioSessionEdit.validate(
        durationText: '25:00',
        fields: [
          input(d, '3.1', stored: 4988.97),
          input(level, '8', stored: 8),
        ],
        distanceUnit: DistanceUnit.mi,
      );
      expect(
        r.data,
        const CardioData(
          durationSeconds: 1500,
          values: {'distance': 4988.97, 'level': 8},
        ),
      );
    });

    test('typed values convert; empty removes the value', () {
      final r = CardioSessionEdit.validate(
        durationText: '1:00:00',
        fields: [
          input(d, '5', initial: '4', stored: 4000),
          input(level, '', initial: '8', stored: 8),
        ],
        distanceUnit: DistanceUnit.km,
      );
      expect(
        r.data,
        const CardioData(durationSeconds: 3600, values: {'distance': 5000}),
      );
    });

    test('errors: duration under a second, bad numbers', () {
      final r = CardioSessionEdit.validate(
        durationText: '0',
        fields: [input(heart, '120.5', initial: '120', stored: 120)],
        distanceUnit: DistanceUnit.km,
      );
      expect(r.data, isNull);
      expect(r.durationError, NumberInputError.tooSmall);
      expect(r.fieldErrors, {'heart': NumberInputError.notWhole});
      expect(
        CardioSessionEdit.validate(
          durationText: '5:75',
          fields: const [],
          distanceUnit: DistanceUnit.km,
        ).durationError,
        NumberInputError.invalid,
      );
    });
  });

  group('CardioGraph (CARDIO-9)', () {
    final level = preset(CardioPreset.level);
    final heart = preset(CardioPreset.heart, hidden: true);
    final floors = custom('Floors', unit: 'floors');
    final dates = [
      LocalDate(2026, 9, 21),
      LocalDate(2026, 9, 28),
      LocalDate(2026, 10, 2),
      LocalDate(2026, 10, 7),
      LocalDate(2026, 10, 11),
    ];
    const minutes = [25, 30, 30, 30, 25];
    const levels = [5, 5, 6, 5, 8];
    final entries = [
      for (var i = 0; i < 5; i++)
        session('e$i', dates[i], minutes[i] * 60, {
          'level': levels[i].toDouble(),
          if (i != 2) 'Floors': 40.0 + i,
        }),
    ];

    test('metrics: Duration, then the visible fields', () {
      expect(CardioGraph.metrics([level, heart, floors]), [
        const CardioMetric.duration(),
        CardioMetric.field(level),
        CardioMetric.field(floors),
      ]);
    });

    test('duration in minutes, one point per session, oldest first', () {
      final s = CardioGraph.build(
        entries.reversed,
        const CardioMetric.duration(),
        from: LocalDate(2026, 7, 14),
        to: LocalDate(2026, 10, 12),
        distanceUnit: DistanceUnit.km,
      );
      expect([for (final p in s.points) p.value], [25, 30, 30, 30, 25]);
      expect([for (final p in s.points) p.date], dates);
      expect(s.best, 30);
      expect(s.sessions, 5);
      expect(s.scale, isNotNull);
    });

    test('a field: sessions without a value are skipped', () {
      final s = CardioGraph.build(
        entries,
        CardioMetric.field(floors),
        from: LocalDate(2026, 7, 14),
        to: LocalDate(2026, 10, 12),
        distanceUnit: DistanceUnit.km,
      );
      expect([for (final p in s.points) p.value], [40, 41, 43, 44]);
      expect(s.sessions, 4);
    });

    test('the range is inclusive', () {
      final s = CardioGraph.build(
        entries,
        CardioMetric.field(level),
        from: LocalDate(2026, 9, 28),
        to: LocalDate(2026, 10, 7),
        distanceUnit: DistanceUnit.km,
      );
      expect([for (final p in s.points) p.value], [5, 6, 5]);
    });

    test('distance in the display unit', () {
      final d = preset(CardioPreset.distance);
      final s = CardioGraph.build(
        [
          session('a', dates[0], 60, {'distance': 1609.344}),
        ],
        CardioMetric.field(d),
        from: dates[0],
        to: dates[0],
        distanceUnit: DistanceUnit.mi,
      );
      expect(s.points.single.value, 1);
    });

    test('no data: no scale', () {
      final s = CardioGraph.build(
        const [],
        const CardioMetric.duration(),
        from: dates[0],
        to: dates[4],
        distanceUnit: DistanceUnit.km,
      );
      expect(s.points, isEmpty);
      expect(s.scale, isNull);
      expect(s.best, isNull);
    });
  });
}
