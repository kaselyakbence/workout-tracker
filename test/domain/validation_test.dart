import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/names.dart';
import 'package:workoutlog/domain/validation/number_input.dart';
import 'package:workoutlog/domain/validation/set_rules.dart';

void main() {
  group('parseDecimal (UNIT-5)', () {
    for (final (raw, value) in [
      ('88', 88.0),
      ('112.5', 112.5),
      ('112,5', 112.5),
      ('63.55', 63.55),
      ('63,55', 63.55),
      (' 7.5 ', 7.5),
      ('0', 0.0),
      ('88.', 88.0),
      ('.5', 0.5),
      (',5', 0.5),
      ('9999', 9999.0),
      ('0009', 9.0),
    ]) {
      test('"$raw" = $value', () {
        expect(NumberInput.parseDecimal(raw), (value: value, error: null));
      });
    }

    for (final (raw, error) in [
      ('', NumberInputError.empty),
      ('   ', NumberInputError.empty),
      ('-5', NumberInputError.negative),
      ('63.555', NumberInputError.tooManyDecimals),
      ('1,234.5', NumberInputError.invalid),
      ('1.2.3', NumberInputError.invalid),
      ('abc', NumberInputError.invalid),
      ('.', NumberInputError.invalid),
      ('1e3', NumberInputError.invalid),
      ('9999.01', NumberInputError.tooLarge),
      ('10000', NumberInputError.tooLarge),
    ]) {
      test('"$raw" is $error', () {
        expect(NumberInput.parseDecimal(raw), (value: null, error: error));
      });
    }

    test('minimum is configurable (body weight > 0)', () {
      expect(
        NumberInput.parseDecimal('0', min: 0.01).error,
        NumberInputError.tooSmall,
      );
    });
  });

  group('parseInt (reps)', () {
    test('accepts whole numbers', () {
      expect(NumberInput.parseInt('8'), (value: 8, error: null));
      expect(NumberInput.parseInt(' 12 '), (value: 12, error: null));
    });

    for (final (raw, error) in [
      ('', NumberInputError.empty),
      ('-1', NumberInputError.negative),
      ('8.5', NumberInputError.notWhole),
      ('8,5', NumberInputError.notWhole),
      ('x', NumberInputError.invalid),
      ('10000', NumberInputError.tooLarge),
    ]) {
      test('"$raw" is $error', () {
        expect(NumberInput.parseInt(raw).error, error);
      });
    }

    test('Add set requires at least 1 rep (LOG-4)', () {
      expect(
        NumberInput.parseInt('0', min: 1).error,
        NumberInputError.tooSmall,
      );
      expect(NumberInput.parseInt('1', min: 1).value, 1);
    });
  });

  group('NameRules (EX-1, EX-10)', () {
    test('trims and keys case-insensitively', () {
      expect(NameRules.normalize('  Bench Press '), 'Bench Press');
      expect(NameRules.key('  Bench PRESS '), 'bench press');
    });

    test('length limits', () {
      expect(NameRules.validate('   ', maxLength: 60), NameError.empty);
      expect(NameRules.validate('a' * 60, maxLength: 60), isNull);
      expect(NameRules.validate('a' * 61, maxLength: 60), NameError.tooLong);
      expect(NameRules.validate(' ${'a' * 40} ', maxLength: 40), isNull);
      // Code points, not UTF-16 units.
      expect(NameRules.validate('💪' * 40, maxLength: 40), isNull);
    });

    test('a category cannot be named Cardio (FIX-30d)', () {
      for (final name in ['Cardio', 'cardio', '  CARDIO ']) {
        expect(NameRules.validateCategory(name), NameError.reserved);
      }
      expect(NameRules.validateCategory('Cardio day'), isNull);
      expect(NameRules.validateCategory(' '), NameError.empty);
      expect(
        NameRules.validateCategory('a' * (NameRules.categoryMaxLength + 1)),
        NameError.tooLong,
      );
      // Exercises may still be named Cardio.
      expect(NameRules.validate('Cardio', maxLength: 60), isNull);
    });
  });

  group('SetRules (LOG-4)', () {
    void ok(SetData s, ExerciseType t) => SetRules.check(s, t);
    void bad(SetData s, ExerciseType t) =>
        expect(() => SetRules.check(s, t), throwsA(isA<InvalidSetException>()));

    test('reps and weight', () {
      ok(const SetData(reps: 8, weightKg: 40), ExerciseType.repsWeight);
      ok(const SetData(reps: 6, weightKg: 0), ExerciseType.repsWeight);
      bad(const SetData(reps: 0, weightKg: 40), ExerciseType.repsWeight);
      bad(const SetData(reps: 8, weightKg: -1), ExerciseType.repsWeight);
    });

    // TIME-3 (sprint 8): Use weight can change, so a weight is optional on
    // any Reps set (old sets keep or lack theirs).
    test('reps, with or without a weight', () {
      ok(const SetData(reps: 12), ExerciseType.repsOnly);
      ok(const SetData(reps: 12, weightKg: 10), ExerciseType.repsOnly);
      ok(const SetData(reps: 8), ExerciseType.repsWeight);
      bad(const SetData(reps: 10000), ExerciseType.repsOnly);
      bad(const SetData.timed(durationSeconds: 30), ExerciseType.repsOnly);
    });

    test('time sets: 1 s to 59:59, a timed exercise only (TIME-4)', () {
      ok(const SetData.timed(durationSeconds: 1), ExerciseType.timed);
      ok(const SetData.timed(durationSeconds: 3599), ExerciseType.timed);
      ok(
        const SetData.timed(durationSeconds: 45, weightKg: 10),
        ExerciseType.timed,
      );
      bad(const SetData.timed(durationSeconds: 0), ExerciseType.timed);
      bad(const SetData.timed(durationSeconds: 3600), ExerciseType.timed);
      bad(
        const SetData.timed(durationSeconds: 45, weightKg: -1),
        ExerciseType.timed,
      );
      bad(const SetData(reps: 8), ExerciseType.timed);
      bad(const SetData.timed(durationSeconds: 45), ExerciseType.cardio);
    });
  });
}
