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
  /// Checks the settings of an exercise of [type]:
  ///
  /// - Rest time: `null`, or 15..600 s on the 15 s grid (EX-14).
  /// - Strength only: rest time and weight unit (CARDIO-10).
  /// - Cardio activities have no category (CARDIO-1).
  static void check({
    required ExerciseType type,
    int? restSeconds,
    WeightUnit? weightUnit,
    String? categoryId,
  }) {
    if (restSeconds != null &&
        (restSeconds < RestTimerLimits.minSeconds ||
            restSeconds > RestTimerLimits.maxSeconds ||
            restSeconds % RestTimerLimits.stepSeconds != 0)) {
      throw const InvalidExerciseSettingsException(
        'rest time must be 0:15 to 10:00 in 15 s steps',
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
    }
  }
}
