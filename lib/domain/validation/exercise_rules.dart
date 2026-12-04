import '../../core/units.dart';
import '../models/models.dart';
import '../settings/app_settings.dart';

/// A per-exercise setting that breaks EX-14, UNIT-10 or CARDIO-1/CARDIO-10.
final class InvalidExerciseSettingsException implements Exception {
  const InvalidExerciseSettingsException(this.message);
  final String message;

  @override
  String toString() => 'InvalidExerciseSettingsException: $message';
}

/// Rules for an exercise's own settings (schemas v2 and v3). Pure Dart.
abstract final class ExerciseRules {
  /// A timed exercise's goal: 0:00 (no target) to 59:59 (TIME-4 (sprint
  /// 8), POP-3).
  static const maxTimeGoalSeconds = 59 * 60 + 59;

  /// Checks the settings of an exercise of [type]:
  ///
  /// - Rest time: `null`, or 0..3599 s, any second (EX-14 as amended by
  ///   POP-2 and POP-4, Q90 (a); 0 = no rest).
  /// - Strength only: rest time and weight unit (CARDIO-10).
  /// - Cardio activities have no category (CARDIO-1).
  static void check({
    required ExerciseType type,
    int? restSeconds,
    WeightUnit? weightUnit,
    String? categoryId,
    bool useWeight = false,
    int? timeGoalSeconds,
  }) {
    if (timeGoalSeconds != null) {
      if (type != ExerciseType.timed) {
        throw const InvalidExerciseSettingsException(
          'only timed exercises have a time goal',
        );
      }
      if (timeGoalSeconds < 0 || timeGoalSeconds > maxTimeGoalSeconds) {
        throw const InvalidExerciseSettingsException(
          'time goal must be 0:00 to 59:59',
        );
      }
    }
    if (restSeconds != null && !RestTimerLimits.isExerciseRest(restSeconds)) {
      throw const InvalidExerciseSettingsException(
        'rest time must be 0:00 to 59:59',
      );
    }
    if (type == ExerciseType.cardio) {
      if (restSeconds != null) {
        throw const InvalidExerciseSettingsException(
          'cardio activities have no rest time',
        );
      }
      if (weightUnit != null) {
        throw const InvalidExerciseSettingsException(
          'cardio activities have no weight unit',
        );
      }
      if (categoryId != null) {
        throw const InvalidExerciseSettingsException(
          'cardio activities have no category',
        );
      }
      if (useWeight) {
        throw const InvalidExerciseSettingsException(
          'cardio activities have no weight',
        );
      }
    }
  }
}
