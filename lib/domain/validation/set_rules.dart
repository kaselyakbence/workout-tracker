import '../errors.dart';
import '../models/models.dart';
import 'number_input.dart';

/// Validation of stored sets and measurements (LOG-4, UNIT-5, BODY-2/3).
///
/// Input parsing works in the display unit; these checks run on stored
/// values (kg, cm) as a last line of defence in the repositories.
abstract final class SetRules {
  /// Generous kg ceiling: 9999 lb is about 4536 kg, so any value that passed
  /// the display-unit check (UNIT-5) also passes here.
  static const maxWeightKg = NumberInput.maxValue + 0.0;

  static void check(SetData set, ExerciseType type) {
    if (set.reps < 1 || set.reps > NumberInput.maxValue) {
      throw const InvalidSetException('reps out of range');
    }
    final w = set.weightKg;
    switch (type) {
      case ExerciseType.repsWeight:
        if (w == null) throw const InvalidSetException('weight required');
        if (w.isNaN || w < 0 || w > maxWeightKg) {
          throw const InvalidSetException('weight out of range');
        }
      case ExerciseType.repsOnly:
        if (w != null) {
          throw const InvalidSetException('reps-only sets have no weight');
        }
      case ExerciseType.cardio:
        // A cardio entry has intervals, never sets (CARD-3).
        throw const InvalidSetException('cardio exercises have no sets');
    }
  }
}

abstract final class MeasurementRules {
  static const maxCustomNameLength = 40;

  static void check(BodyMeasurementInput input) {
    if (!(input.weightKg > 0) || input.weightKg > SetRules.maxWeightKg) {
      throw const InvalidMeasurementException('weight out of range');
    }
    final fat = input.bodyFatPercent;
    if (fat != null && !(fat >= 0 && fat <= 100)) {
      throw const InvalidMeasurementException('body fat out of range');
    }
    for (final v in input.values) {
      if (v.value.isNaN || v.value < 0 || v.value > NumberInput.maxValue) {
        throw const InvalidMeasurementException('value out of range');
      }
      if (v.kind.isPercent && v.value > 100) {
        throw const InvalidMeasurementException('percent out of range');
      }
      if (v.kind == MeasurementKind.custom) {
        final name = v.name?.trim() ?? '';
        if (name.isEmpty || name.runes.length > maxCustomNameLength) {
          throw const InvalidMeasurementException('custom name required');
        }
      }
    }
  }
}
