import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/units.dart';

void main() {
  group('roundHalfUp (UNIT-4)', () {
    for (final (input, decimals, expected) in [
      (1.005, 2, 1.01), // float noise: 1.005 * 100 = 100.4999...
      (1.004, 2, 1.0),
      (2.675, 2, 2.68),
      (63.545, 2, 63.55),
      (88.0000000001, 2, 88.0),
      (87.99999999, 2, 88.0),
      (0.125, 2, 0.13),
      (-1.005, 2, -1.01),
      (-0.001, 2, 0.0),
      (9303.5, 0, 9304.0),
      (9303.49, 0, 9303.0),
      (0.05, 1, 0.1),
      (-0.05, 1, -0.1),
    ]) {
      test('$input to $decimals dp = $expected', () {
        expect(roundHalfUp(input, decimals), expected);
      });
    }

    test('never returns negative zero', () {
      expect(roundHalfUp(-0.001).isNegative, isFalse);
    });
  });

  group('UnitConverter (UNIT-1, UNIT-3, UNIT-8)', () {
    test('uses the exact lb definition', () {
      expect(UnitConverter.displayToKg(1, WeightUnit.lb), 0.45359237);
      expect(UnitConverter.kgToDisplay(0.45359237, WeightUnit.lb), 1);
    });

    test('kg is the identity', () {
      expect(UnitConverter.displayToKg(112.5, WeightUnit.kg), 112.5);
      expect(UnitConverter.kgToDisplay(112.5, WeightUnit.kg), 112.5);
    });

    test('lengths follow the weight unit', () {
      expect(UnitConverter.lengthUnitFor(WeightUnit.kg), LengthUnit.cm);
      expect(UnitConverter.lengthUnitFor(WeightUnit.lb), LengthUnit.inch);
      expect(UnitConverter.cmToDisplay(80, WeightUnit.kg), 80);
      expect(UnitConverter.cmToDisplay(2.54, WeightUnit.lb), closeTo(1, 1e-12));
      expect(UnitConverter.displayToCm(10, WeightUnit.lb), closeTo(25.4, 1e-9));
    });
  });

  group('round trip stability (UNIT-7)', () {
    final f = NumberFormatter('en');
    // Every value a user can type (0..9999 with up to 2 decimals) must read
    // back identically after kg storage. Sampled densely, including all
    // hundredths below 200.
    final samples = <double>[
      for (var c = 0; c <= 20000; c++) c / 100,
      for (var w = 200; w <= 9999; w += 7) w.toDouble(),
      for (var w = 200; w <= 9999; w += 37) w + 0.55,
      88,
      112.5,
      63.55,
      9999,
      9998.99,
    ];
    for (final unit in WeightUnit.values) {
      test('$unit: typed value displays unchanged', () {
        for (final typed in samples) {
          final stored = UnitConverter.displayToKg(typed, unit);
          final shown = roundHalfUp(UnitConverter.kgToDisplay(stored, unit));
          expect(shown, typed, reason: 'typed $typed $unit');
        }
      });
    }

    test('88 lb is stored as kg and shows as 88 lb', () {
      final stored = UnitConverter.displayToKg(88, WeightUnit.lb);
      expect(stored, closeTo(39.91613, 1e-5));
      expect(f.weight(stored, WeightUnit.lb), '88');
    });
  });
}
