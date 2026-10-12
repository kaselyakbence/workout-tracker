import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/units.dart';

void main() {
  final en = NumberFormatter('en');

  group('weight display (UNIT-4)', () {
    for (final (kg, unit, expected) in [
      (88.0, WeightUnit.kg, '88'),
      (112.5, WeightUnit.kg, '112.5'),
      (63.55, WeightUnit.kg, '63.55'),
      (63.554, WeightUnit.kg, '63.55'),
      (63.555, WeightUnit.kg, '63.56'),
      (0.0, WeightUnit.kg, '0'),
      (39.916, WeightUnit.lb, '88'), // 88.0004 lb
      (51.0291416, WeightUnit.lb, '112.5'),
      (1000.0, WeightUnit.kg, '1000'), // no grouping inside a set weight
    ]) {
      test('$kg kg in $unit = $expected', () {
        expect(en.weight(kg, unit), expected);
      });
    }

    test('uses the locale decimal separator', () {
      expect(NumberFormatter('hu').weight(112.5, WeightUnit.kg), '112,5');
      expect(NumberFormatter('de').decimal(63.55), '63,55');
    });
  });

  group('totals (UNIT-4)', () {
    test('whole number with thousands separators', () {
      // 9,304 lb control value from the old app.
      expect(en.total(9304 * UnitConverter.kgPerLb, WeightUnit.lb), '9,304');
      expect(en.total(4220.2, WeightUnit.kg), '4,220');
      expect(en.total(0.4, WeightUnit.kg), '0');
      expect(en.total(0.5, WeightUnit.kg), '1');
    });
  });

  group('signed delta (BODY-4)', () {
    for (final (value, expected) in [
      (0.5, '+0.5'),
      (-1.24, '−1.2'),
      (-1.25, '−1.3'),
      (0.04, '0.0'),
      (-0.04, '0.0'),
      (12.0, '+12.0'),
    ]) {
      test('$value = $expected', () {
        expect(en.signedDelta(value), expected);
      });
    }
  });

  group('set text (FMT-2)', () {
    test('reps and weight', () {
      expect(
        en.set(8, 88 * UnitConverter.kgPerLb, WeightUnit.lb),
        '8 reps × 88 lb',
      );
      expect(en.set(6, 0, WeightUnit.kg), '6 reps × 0 kg');
    });

    test('reps only and singular', () {
      expect(en.set(12, null, WeightUnit.lb), '12 reps');
      expect(en.set(1, null, WeightUnit.lb), '1 rep');
    });

    test('compact form', () {
      expect(en.setCompact(8, 40, WeightUnit.kg), '8 × 40');
      expect(en.setCompact(12, null, WeightUnit.kg), '12');
    });
  });
}
