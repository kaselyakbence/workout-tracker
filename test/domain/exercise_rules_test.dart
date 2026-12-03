import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/exercise_settings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/validation/exercise_rules.dart';

void main() {
  final bad = throwsA(isA<InvalidExerciseSettingsException>());

  group('ExerciseRules.check (EX-14, UNIT-10, CARDIO-1, CARDIO-10)', () {
    test('strength: rest time, unit and category allowed', () {
      ExerciseRules.check(
        type: ExerciseType.repsWeight,
        restSeconds: 120,
        weightUnit: WeightUnit.lb,
        categoryId: 'c1',
      );
      ExerciseRules.check(type: ExerciseType.repsOnly, categoryId: 'c1');
    });

    test('rest time is 0:00 to 59:59, any second (POP-2, POP-4, Q90 (a))', () {
      for (final ok in [0, 14, 15, 67, 100, 105, 600, 615, 3599]) {
        ExerciseRules.check(type: ExerciseType.repsWeight, restSeconds: ok);
      }
      for (final no in [-1, 3600]) {
        expect(
          () => ExerciseRules.check(
            type: ExerciseType.repsWeight,
            restSeconds: no,
          ),
          bad,
          reason: '$no',
        );
      }
    });

    test('cardio: no rest time, unit or category', () {
      ExerciseRules.check(type: ExerciseType.cardio);
      expect(
        () => ExerciseRules.check(type: ExerciseType.cardio, restSeconds: 60),
        bad,
      );
      expect(
        () => ExerciseRules.check(
          type: ExerciseType.cardio,
          weightUnit: WeightUnit.kg,
        ),
        bad,
      );
      expect(
        () => ExerciseRules.check(type: ExerciseType.cardio, categoryId: 'c1'),
        bad,
      );
    });
  });

  group('effective unit and rest time (UNIT-11, EX-14)', () {
    const settings = AppSettings(weightUnit: WeightUnit.lb, restSeconds: 90);
    Exercise x({int? rest, WeightUnit? unit}) => Exercise(
      id: 'x',
      name: 'X',
      type: ExerciseType.repsWeight,
      categoryId: null,
      hidden: false,
      createdAtMillis: 0,
      restSeconds: rest,
      weightUnit: unit,
    );

    test('own values win; otherwise Settings', () {
      expect(x().effectiveWeightUnit(settings), WeightUnit.lb);
      expect(
        x(unit: WeightUnit.kg).effectiveWeightUnit(settings),
        WeightUnit.kg,
      );
      expect(x().effectiveRestSeconds(settings), 90);
      expect(x(rest: 120).effectiveRestSeconds(settings), 120);
    });
  });
}
