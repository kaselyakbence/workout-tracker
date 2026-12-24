import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/body_cards.dart';
import 'package:workoutlog/domain/body_metrics.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/number_input.dart';

const _muscle = BodyMetric(BodyMetricKind.muscleMass);
const _water = BodyMetric(BodyMetricKind.water);
const _waist = BodyMetric(BodyMetricKind.waist);
const _chest = BodyMetric(BodyMetricKind.chest);

BodyMetric _custom(String name, [String? unit]) =>
    BodyMetric(BodyMetricKind.custom, name: name, unit: unit);

MeasurementValue _v(
  MeasurementKind kind,
  double value, {
  String? name,
  String? unit,
}) => MeasurementValue(kind: kind, value: value, name: name, unit: unit);

BodyMeasurement _entry(
  int day, {
  String? id,
  double? fat,
  List<MeasurementValue> values = const [],
}) => BodyMeasurement(
  id: id ?? 'e$day',
  measuredAt: const FixedOffsetZone(60).fromWallClock(DateTime(2026, 12, day)),
  weightKg: 76,
  bodyFatPercent: fat,
  notes: null,
  values: values,
);

void main() {
  const kg = WeightUnit.kg;
  const lb = WeightUnit.lb;

  group('which cards a new entry opens with (BODY-11)', () {
    test('no entry at all: only Weight', () {
      expect(BodyCards.opening(const []), isEmpty);
    });

    test('an entry with only a weight: only Weight', () {
      expect(BodyCards.opening([_entry(1)]), isEmpty);
    });

    test('everything saved in any of the last 3, in the fixed order', () {
      final entries = [
        _entry(
          21,
          values: [
            _v(MeasurementKind.custom, 35, name: 'Thigh', unit: 'cm'),
            _v(MeasurementKind.chestCm, 100),
          ],
        ),
        _entry(22, values: [_v(MeasurementKind.waistCm, 84)]),
        _entry(
          23,
          fat: 20.8,
          values: [
            _v(MeasurementKind.custom, 35, name: 'biceps', unit: 'cm'),
            _v(MeasurementKind.waterPercent, 55),
            _v(MeasurementKind.muscleMassPercent, 42.1),
          ],
        ),
      ];
      // Whatever order the list comes in.
      for (final list in [entries, entries.reversed.toList()]) {
        expect(BodyCards.opening(list), [
          BodyMetric.bodyFat,
          _muscle,
          _water,
          _waist,
          _chest,
          _custom('biceps', 'cm'),
          _custom('Thigh', 'cm'),
        ]);
      }
    });

    test('a measurement only in the 4th last entry is not a card', () {
      final entries = [
        _entry(20, fat: 20, values: [_v(MeasurementKind.waistCm, 84)]),
        _entry(21, values: [_v(MeasurementKind.chestCm, 100)]),
        _entry(22),
        _entry(23),
      ];
      expect(BodyCards.opening(entries), [_chest]);
    });

    test('a custom one is written as in the newest entry', () {
      final cards = BodyCards.opening([
        _entry(
          22,
          values: [_v(MeasurementKind.custom, 35, name: 'BICEPS', unit: 'cm')],
        ),
        _entry(
          23,
          values: [
            _v(MeasurementKind.custom, 35, name: ' Biceps ', unit: 'cm'),
          ],
        ),
      ]);
      expect(cards.single.name, 'Biceps');
    });

    test('the same custom name with another unit is another card', () {
      final cards = BodyCards.opening([
        _entry(
          23,
          values: [
            _v(MeasurementKind.custom, 14, name: 'Arm', unit: 'in'),
            _v(MeasurementKind.custom, 35, name: 'Arm', unit: 'cm'),
            _v(MeasurementKind.custom, 3, name: 'Arm'),
          ],
        ),
      ]);
      expect(cards, [
        _custom('Arm'),
        _custom('Arm', 'cm'),
        _custom('Arm', 'in'),
      ]);
    });
  });

  group('chips: the rest (BODY-9, BODY-11)', () {
    test('the very first entry: every built-in one, Body fat too', () {
      expect(BodyCards.chips(const [], const []), BodyCards.builtIn);
    });

    test('what has a card is left out; a removed one is back in its place', () {
      expect(BodyCards.chips(const [], [BodyMetric.bodyFat, _waist]), [
        _muscle,
        _water,
        _chest,
      ]);
    });

    test('custom ones ever saved or typed here, once, by name', () {
      final entries = [
        _entry(
          1,
          values: [_v(MeasurementKind.custom, 35, name: 'Thigh', unit: 'cm')],
        ),
        for (var d = 2; d < 6; d++) _entry(d),
      ];
      expect(
        BodyCards.chips(
          entries,
          BodyCards.builtIn,
          added: [_custom('Biceps', 'cm'), _custom('thigh', 'cm')],
        ),
        [_custom('Biceps', 'cm'), _custom('Thigh', 'cm')],
      );
      expect(
        BodyCards.chips(entries, [
          ...BodyCards.builtIn,
          _custom('THIGH', 'cm'),
        ]),
        isEmpty,
      );
    });
  });

  group('"Last" (BODY-12, BODY-14)', () {
    final entries = [
      _entry(23, fat: 20.8, values: [_v(MeasurementKind.waistCm, 84)]),
      _entry(22, fat: 21),
      _entry(
        10,
        fat: 22,
        values: [
          _v(MeasurementKind.muscleMassPercent, 42.1),
          _v(MeasurementKind.custom, 35, name: 'Biceps', unit: 'cm'),
        ],
      ),
    ];

    test('the most recent entry that has it, however old', () {
      expect(BodyCards.last(BodyMetric.bodyFat, entries), 20.8);
      expect(BodyCards.last(_muscle, entries), 42.1);
      expect(BodyCards.last(_custom('biceps', 'cm'), entries), 35);
      expect(BodyCards.last(BodyMetric.bodyFat, entries.reversed), 20.8);
    });

    test('never saved: none', () {
      expect(BodyCards.last(_water, entries), isNull);
      expect(BodyCards.last(_custom('Biceps', 'in'), entries), isNull);
      expect(BodyCards.last(_custom('Biceps'), entries), isNull);
    });

    test('in Edit entry only the entries before it count', () {
      double? last(BodyMetric m, BodyMeasurement edited) =>
          BodyCards.last(m, entries, before: edited);
      expect(last(BodyMetric.bodyFat, entries[0]), 21);
      expect(last(BodyMetric.bodyFat, entries[1]), 22);
      expect(last(BodyMetric.bodyFat, entries[2]), isNull);
      expect(last(_waist, entries[0]), isNull, reason: 'its own value');
      expect(last(_waist, entries[1]), isNull, reason: 'a later entry');
      expect(last(_muscle, entries[0]), 42.1);
    });

    test('two entries at the same moment: the order of History decides', () {
      final a = _entry(5, id: 'a', fat: 10);
      final b = _entry(5, id: 'b', fat: 11);
      expect(BodyCards.last(BodyMetric.bodyFat, [a, b]), 11);
      expect(BodyCards.last(BodyMetric.bodyFat, [a, b], before: b), 10);
      expect(BodyCards.last(BodyMetric.bodyFat, [a, b], before: a), isNull);
    });
  });

  test('rows of two; an odd number gives Weight the full row (BODY-10)', () {
    expect(BodyCards.rows(1), [
      [0],
    ]);
    expect(BodyCards.rows(2), [
      [0, 1],
    ]);
    expect(BodyCards.rows(3), [
      [0],
      [1, 2],
    ]);
    expect(BodyCards.rows(4), [
      [0, 1],
      [2, 3],
    ]);
    expect(BodyCards.rows(5), [
      [0],
      [1, 2],
      [3, 4],
    ]);
  });

  group('− and + (BODY-8, BODY-12)', () {
    test('never saved: + starts at 1, − stays at "–"', () {
      expect(BodyCards.step(_muscle, null, 1, kg), 1);
      expect(BodyCards.step(_muscle, null, -1, kg), isNull);
      expect(
        BodyCards.step(_waist, null, 1, lb),
        closeTo(2.54, 1e-9),
        reason: '1 in',
      );
    });

    test('from "–" with a last value: from that value', () {
      expect(BodyCards.step(_muscle, null, 1, kg, last: 42.1), 43.1);
      expect(BodyCards.step(_muscle, null, -1, kg, last: 42.1), 41.1);
    });

    test('steps of 1, percentages within 0 to 100', () {
      expect(BodyCards.step(BodyMetric.bodyFat, 11, 1, kg), 12);
      expect(BodyCards.step(BodyMetric.bodyFat, 11.5, -1, kg), 10.5);
      expect(BodyCards.step(BodyMetric.bodyFat, 0, -1, kg), 0);
      expect(BodyCards.step(_muscle, 99.5, 1, kg), 100);
      expect(BodyCards.step(_waist, 100, 1, kg), 101);
      expect(BodyCards.step(_custom('Steps'), 100, 1, kg), 101);
    });

    test('a length steps in the unit shown', () {
      // 84 cm is 33.07 in.
      expect(BodyCards.step(_waist, 84, 1, lb), closeTo(34.07 * 2.54, 1e-9));
    });

    test('there and back is the stored number again (UNIT-6)', () {
      for (final (metric, stored, unit) in [
        (_waist, 84.0, lb),
        (BodyMetric.weight, 76.6, lb),
        (_custom('Arm', 'cm'), 35.123, kg),
      ]) {
        final up = BodyCards.step(metric, stored, 1, unit);
        expect(BodyCards.step(metric, up, -1, unit, keep: [stored]), stored);
        // Not the older entry's number, when both show as the same one.
        expect(
          BodyCards.step(
            metric,
            up,
            -1,
            unit,
            last: stored + 0.0001,
            keep: [stored],
          ),
          stored,
        );
      }
    });
  });

  group('typed and stored values (UNIT-5, UNIT-6)', () {
    test('confirming the number shown keeps the stored one', () {
      expect(BodyCards.shown(_waist, 84, lb), 33.07);
      expect(BodyCards.toStored(_waist, 33.07, lb, keep: [84]), 84);
      expect(
        BodyCards.toStored(_waist, 33.08, lb, keep: [84]),
        closeTo(33.08 * 2.54, 1e-9),
      );
      expect(
        BodyCards.toStored(BodyMetric.weight, 168.87, lb, keep: [null, 76.6]),
        76.6,
      );
    });

    test('limits', () {
      expect(BodyCards.parse(_muscle, '42,15', kg).value, 42.15);
      expect(BodyCards.parse(_muscle, '100.5', kg).value, isNull);
      expect(BodyCards.parse(_custom('Steps'), '250', kg).value, 250);
      expect(BodyCards.parse(BodyMetric.weight, '0', kg).value, isNull);
      expect(BodyCards.parse(_waist, '', kg).error, NumberInputError.empty);
      // 9,999 cm is the most an entry can hold: 3,936 in, not 9,999 in.
      expect(BodyCards.parse(_waist, '9999', kg).value, 9999);
      expect(BodyCards.parse(_waist, '3936', lb).value, 3936);
      expect(
        BodyCards.parse(_waist, '3937', lb).error,
        NumberInputError.tooLarge,
      );
    });
  });

  group('what is saved (BODY-12, BODY-14)', () {
    final entry = _entry(
      23,
      fat: 20.8,
      values: [
        _v(MeasurementKind.custom, 35, name: 'Biceps', unit: ''),
        _v(MeasurementKind.waistCm, 84.0123456),
      ],
    );

    test('stored: in card order, Body fat included', () {
      expect(BodyCards.stored(entry), [
        (metric: BodyMetric.bodyFat, value: 20.8),
        (metric: _waist, value: 84.0123456),
        (metric: _custom('Biceps'), value: 35.0),
      ]);
    });

    test('back to the fields of an entry', () {
      final f = BodyCards.toFields(BodyCards.stored(entry));
      expect(f.bodyFatPercent, 20.8);
      expect(
        [for (final v in f.values) (v.kind, v.value, v.name, v.unit)],
        [
          (MeasurementKind.waistCm, 84.0123456, null, null),
          (MeasurementKind.custom, 35.0, 'Biceps', null),
        ],
      );
      final none = BodyCards.toFields(const []);
      expect(none.bodyFatPercent, isNull);
      expect(none.values, isEmpty);
    });

    test('an old entry with the same one twice keeps both (A158)', () {
      final twice = _entry(
        5,
        values: [
          _v(MeasurementKind.custom, 35, name: 'Arm', unit: 'cm'),
          _v(MeasurementKind.chestCm, 100),
          _v(MeasurementKind.custom, 36, name: 'arm', unit: 'cm'),
        ],
      );
      expect([for (final m in BodyCards.stored(twice)) m.value], [100, 35, 36]);
      expect(BodyCards.differs(twice, BodyCards.stored(twice)), isFalse);
    });

    test('differs: a changed, removed or added value', () {
      final same = BodyCards.stored(entry);
      expect(BodyCards.differs(entry, same), isFalse);
      expect(BodyCards.differs(entry, same.sublist(1)), isTrue);
      expect(
        BodyCards.differs(entry, [...same, (metric: _water, value: 1)]),
        isTrue,
      );
      expect(
        BodyCards.differs(entry, [
          (metric: BodyMetric.bodyFat, value: 20.9),
          ...same.skip(1),
        ]),
        isTrue,
      );
    });
  });
}
