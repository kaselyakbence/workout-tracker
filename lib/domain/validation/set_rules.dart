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

  /// The longest hold a time set can have: 59:59 (the goal pop-up's
  /// limit, POP-3, TypedTimeKind.goal).
  static const maxDurationSeconds = 59 * 60 + 59;

  /// Checks a set of an exercise of [type] (TIME-1 (sprint 8)): a reps
  /// exercise's set has reps and no time, a timed exercise's set a time
  /// and no reps. A weight is allowed on any strength set, whatever Use
  /// weight says now: turning it off only hides saved weights (TIME-3).
  static void check(SetData set, ExerciseType type) {
    switch (type) {
      case ExerciseType.cardio:
        // A cardio entry has intervals, never sets (CARD-3).
        throw const InvalidSetException('cardio exercises have no sets');
      case ExerciseType.timed:
        final d = set.durationSeconds;
        if (d == null) throw const InvalidSetException('time required');
        if (d < 1 || d > maxDurationSeconds) {
          throw const InvalidSetException('time out of range');
        }
      case ExerciseType.repsWeight || ExerciseType.repsOnly:
        if (set.isTimed) {
          throw const InvalidSetException('reps exercises have no time sets');
        }
        if (set.reps < 1 || set.reps > NumberInput.maxValue) {
          throw const InvalidSetException('reps out of range');
        }
    }
    final w = set.weightKg;
    if (w != null && (w.isNaN || w < 0 || w > maxWeightKg)) {
      throw const InvalidSetException('weight out of range');
    }
  }
}

abstract final class MeasurementRules {
  static const maxCustomNameLength = 40;

  /// The unit field's limit; older or imported entries may be longer.
  static const maxCustomUnitLength = 12;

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
