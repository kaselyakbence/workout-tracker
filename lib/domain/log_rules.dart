import '../core/time.dart';
import '../core/units.dart';
import 'models/models.dart';
import 'validation/number_input.dart';

/// Stepper values on the Log screen. Weight is kept in kg; steps happen in
/// the display unit.
typedef StepperValues = ({int reps, double weightKg});

/// Rules behind the Log screen's steppers and date/time chips
/// (PRODUCT_SPEC LOG-2, LOG-3, UNIT-5, TIME-4, TIME-5).
abstract final class LogRules {
  static const _max = NumberInput.maxValue;

  /// Initial stepper values (LOG-3, decision Q8): the draft's last set, else
  /// the last set of the most recent finished entry, else 0.
  static StepperValues initialValues({
    SetData? draftLastSet,
    SetData? lastFinishedSet,
  }) {
    final source = draftLastSet ?? lastFinishedSet;
    if (source == null) return (reps: 0, weightKg: 0);
    return (reps: source.reps, weightKg: source.weightKg ?? 0);
  }

  /// Reps ± [delta], kept within 0..9999.
  static int stepReps(int reps, int delta) => (reps + delta).clamp(0, _max);

  /// Weight ± [delta] in the display unit (LOG-2), kept within 0..9999 of
  /// that unit. The displayed value is rounded first, so 88 lb + 1 is
  /// exactly 89 lb, not 89.0004.
  static double stepWeightKg(double weightKg, int delta, WeightUnit unit) {
    final shown = roundHalfUp(UnitConverter.kgToDisplay(weightKg, unit));
    final next = (shown + delta).clamp(0, _max).toDouble();
    return UnitConverter.displayToKg(next, unit);
  }

  /// A weight typed in the display unit, stored as kg (UNIT-1, UNIT-5).
  /// The value was already validated by `NumberInput.parseDecimal`.
  static double typedWeightKg(double typed, WeightUnit unit) =>
      UnitConverter.displayToKg(typed.clamp(0, _max).toDouble(), unit);

  /// The weight in the display unit, rounded for showing/editing.
  static double displayWeight(double weightKg, WeightUnit unit) =>
      roundHalfUp(UnitConverter.kgToDisplay(weightKg, unit));

  /// The set Add set would save, or `null` when reps < 1 (LOG-4).
  static SetData? setToAdd(StepperValues v, ExerciseType type) {
    if (v.reps < 1) return null;
    return SetData(reps: v.reps, weightKg: type.hasWeight ? v.weightKg : null);
  }

  /// Replaces the date of [current] (keeping its wall-clock time) and
  /// converts with the zone rules for that date (TIME-4), never later than
  /// [now] (TIME-5).
  static ZonedInstant withDate(
    ZonedInstant current,
    LocalDate date,
    TimeZoneRules rules,
    ZonedInstant now,
  ) {
    final w = current.wallClock;
    return _notAfter(
      rules.fromWallClock(
        DateTime(date.year, date.month, date.day, w.hour, w.minute),
      ),
      now,
    );
  }

  /// Replaces the time of day of [current], keeping its date.
  static ZonedInstant withTime(
    ZonedInstant current,
    int hour,
    int minute,
    TimeZoneRules rules,
    ZonedInstant now,
  ) {
    final d = current.localDate;
    return _notAfter(
      rules.fromWallClock(DateTime(d.year, d.month, d.day, hour, minute)),
      now,
    );
  }

  /// Whether [picked] would be in the future (to tell the user).
  static bool isFuture(ZonedInstant picked, ZonedInstant now) =>
      picked.utcMillis > now.utcMillis;

  static ZonedInstant _notAfter(ZonedInstant picked, ZonedInstant now) =>
      isFuture(picked, now) ? now : picked;
}
