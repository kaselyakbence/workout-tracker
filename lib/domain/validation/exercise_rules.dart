import '../../core/units.dart';
import '../models/models.dart';
import '../settings/app_settings.dart';

/// A per-exercise setting that breaks EX-14, UNIT-10 or CARD-2/CARD-14.
final class InvalidExerciseSettingsException implements Exception {
  const InvalidExerciseSettingsException(this.message);
  final String message;

  @override
  String toString() => 'InvalidExerciseSettingsException: $message';
}

/// Rules for an exercise's own settings (schema v2). Pure Dart.
abstract final class ExerciseRules {
  /// Checks [restSeconds], [weightUnit] and [cardioMetrics] for an exercise
  /// of [type] and returns the metrics to store: catalog-ordered for cardio
  /// (an absent list means none), `null` otherwise.
  ///
  /// - Rest time: `null`, or 15..600 s on the 15 s grid (EX-14).
  /// - Strength only: rest time and weight unit (CARD-14).
  /// - Cardio only: tracked metrics (CARD-2).
  static List<CardioMetric>? check({
    required ExerciseType type,
    int? restSeconds,
    WeightUnit? weightUnit,
    List<CardioMetric>? cardioMetrics,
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
          'cardio exercises have no rest time',
        );
      }
      if (weightUnit != null) {
        throw const InvalidExerciseSettingsException(
          'cardio exercises have no weight unit',
        );
      }
      return CardioMetric.ordered(
        (cardioMetrics ?? const []).map((m) => m.name),
      );
    }
    if (cardioMetrics != null) {
      throw const InvalidExerciseSettingsException(
        'only cardio exercises track metrics',
      );
    }
    return null;
  }
}
