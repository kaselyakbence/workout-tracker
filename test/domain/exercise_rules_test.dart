import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/exercise_settings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/validation/exercise_rules.dart';

void main() {
  final bad = throwsA(isA<InvalidExerciseSettingsException>());

  group('ExerciseRules.check (EX-14, UNIT-10, CARD-2, CARD-14)', () {
    test('strength: rest time and unit allowed, no metrics', () {
      expect(
        ExerciseRules.check(
          type: ExerciseType.repsWeight,
          restSeconds: 120,
          weightUnit: WeightUnit.lb,
        ),
        isNull,
      );
      expect(
        () => ExerciseRules.check(
          type: ExerciseType.repsOnly,
          cardioMetrics: const [CardioMetric.level],
        ),
        bad,
      );
    });

    test('rest time is 0:15 to 10:00 on the 15 s grid', () {
      for (final ok in [15, 105, 600]) {
        ExerciseRules.check(type: ExerciseType.repsWeight, restSeconds: ok);
      }
      for (final no in [0, 14, 100, 615]) {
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

    test('cardio: metrics in catalog order, no rest time or unit', () {
      expect(
        ExerciseRules.check(
          type: ExerciseType.cardio,
          cardioMetrics: const [CardioMetric.calories, CardioMetric.level],
        ),
        [CardioMetric.level, CardioMetric.calories],
      );
      expect(ExerciseRules.check(type: ExerciseType.cardio), isEmpty);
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

  test('CardioMetric.ordered drops unknown keys and repeats', () {
    expect(CardioMetric.ordered(['heart', 'distance', 'floors', 'heart']), [
      CardioMetric.distance,
      CardioMetric.heart,
    ]);
  });
}
