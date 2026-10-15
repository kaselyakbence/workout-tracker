import '../core/units.dart';
import 'models/models.dart';
import 'settings/app_settings.dart';

/// Per-exercise settings resolved against the app settings (DATA_MODEL v2,
/// derived data).
extension ExerciseSettings on Exercise {
  /// UNIT-11: the exercise's own weight unit, else the Settings unit.
  WeightUnit effectiveWeightUnit(AppSettings settings) =>
      weightUnit ?? settings.weightUnit;

  /// EX-14, TIMER-10: the exercise's own rest time, else the Settings
  /// default.
  int effectiveRestSeconds(AppSettings settings) =>
      restSeconds ?? settings.restSeconds;
}
