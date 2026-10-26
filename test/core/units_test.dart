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

  group('ExerciseWeights (FIX-28, FIX-29, Q34)', () {
    final f = NumberFormatter('en');
    double kg(double typed, WeightUnit unit) =>
        UnitConverter.displayToKg(typed, unit);
    // A backup writes kg with 6 decimals (EXPORT_FORMAT).
    double restored(double kg) => roundHalfUp(kg, 6);
    WeightUnit otherThan(WeightUnit unit) =>
        unit == WeightUnit.kg ? WeightUnit.lb : WeightUnit.kg;

    test('8 kg shows as 17.6 lb, and back as 8 kg (FIX-28a, b)', () {
      expect(ExerciseWeights.shown(8, WeightUnit.lb), 17.6);
      expect(ExerciseWeights.shown(8, WeightUnit.kg), 8);
      expect(f.weight(8, WeightUnit.lb), '17.6');
      expect(f.weight(8, WeightUnit.kg), '8');
    });

    test('88 lb shows as 39.9 kg (FIX-28c)', () {
      expect(ExerciseWeights.shown(kg(88, WeightUnit.lb), WeightUnit.kg), 39.9);
      expect(ExerciseWeights.shown(kg(88, WeightUnit.lb), WeightUnit.lb), 88);
    });

    test('a weight typed in the unit shown keeps 2 decimals (UNIT-4)', () {
      expect(f.weight(63.55, WeightUnit.kg), '63.55');
      expect(f.weight(kg(63.55, WeightUnit.lb), WeightUnit.lb), '63.55');
      // Converted, it has one decimal: 24 kg is 52.9 lb (UNIT-6').
      expect(f.weight(24, WeightUnit.lb), '52.9');
      expect(f.weight(kg(63.55, WeightUnit.lb), WeightUnit.kg), '28.8');
    });

    test('body weight keeps 2 decimals (Q36)', () {
      expect(f.bodyWeight(24, WeightUnit.lb), '52.91');
    });

    test('the original number and unit are recovered (FIX-29b)', () {
      expect(ExerciseWeights.original(8, prefer: WeightUnit.lb), (
        value: 8.0,
        unit: WeightUnit.kg,
      ));
      expect(
        ExerciseWeights.original(
          kg(17.6, WeightUnit.lb),
          prefer: WeightUnit.kg,
        ),
        (value: 17.6, unit: WeightUnit.lb),
      );
      expect(ExerciseWeights.original(0, prefer: WeightUnit.lb), (
        value: 0.0,
        unit: WeightUnit.lb,
      ));
    });

    test('migrated history rounded to 0.25 kg reads as kg (Q34)', () {
      // 88 lb was stored as 40 kg by the old-app script.
      expect(ExerciseWeights.original(40, prefer: WeightUnit.lb), (
        value: 40.0,
        unit: WeightUnit.kg,
      ));
      expect(f.weight(40, WeightUnit.lb), '88.2');
    });

    test('a value not typed in the app converts like a kg value', () {
      expect(ExerciseWeights.shown(40.123456, WeightUnit.kg), 40.12);
      expect(ExerciseWeights.shown(40.123456, WeightUnit.lb), 88.5);
    });

    // Every value a user can type (UNIT-5: 0.01..9999.99, 2 decimals), in
    // both units, as stored and after a backup: shown in its own unit it is
    // the typed number, and shown in the other unit it is the conversion
    // with one decimal. Switching only changes the unit shown, so this is
    // also the no-drift property. A value that fits both grids (Q34) is
    // counted: it shows in the other unit as typed in that unit.
    for (final unit in WeightUnit.values) {
      final other = otherThan(unit);
      for (final (name, store) in [
        ('as stored', (double typed) => kg(typed, unit)),
        ('after a backup', (double typed) => restored(kg(typed, unit))),
      ]) {
        test('$unit, $name: every typed value shows unchanged', () {
          var eitherUnit = 0;
          for (var c = 1; c <= 999999; c++) {
            final typed = c / 100;
            final stored = store(typed);
            if (ExerciseWeights.original(stored, prefer: unit) !=
                (value: typed, unit: unit)) {
              fail('typed $typed $unit reads back as another number');
            }
            if (ExerciseWeights.shown(stored, unit) != typed) {
              fail('typed $typed $unit shows as another number');
            }
            if (ExerciseWeights.original(stored, prefer: other).unit != unit) {
              eitherUnit++;
              continue;
            }
            final converted = roundHalfUp(
              UnitConverter.kgToDisplay(stored, other),
              1,
            );
            if (ExerciseWeights.shown(stored, other) != converted) {
              fail('typed $typed $unit: the conversion is not one decimal');
            }
          }
          // About 1 in 2,500 values fit both grids (Q34).
          expect(eitherUnit, lessThan(999999 ~/ 1000));
        });
      }
    }

    test('gym weights keep their unit after a backup (Q34)', () {
      for (final unit in WeightUnit.values) {
        for (var q = 1; q <= 2000; q++) {
          final typed = q / 4; // 0.25 steps up to 500
          final stored = restored(kg(typed, unit));
          expect(
            ExerciseWeights.original(stored, prefer: otherThan(unit)),
            (value: typed, unit: unit),
            reason: 'typed $typed $unit',
          );
        }
      }
    });
  });
}
