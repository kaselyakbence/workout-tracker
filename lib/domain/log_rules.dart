import '../core/time.dart';
import '../core/units.dart';
import 'models/models.dart';
import 'prefill.dart';
import 'validation/number_input.dart';

/// Stepper values on the Log screen. Weight is kept in kg; steps happen in
/// the display unit.
typedef StepperValues = ({int reps, double weightKg});

/// Rules behind the Log screen's steppers and date/time chips
/// (PRODUCT_SPEC LOG-2, LOG-3, UNIT-5, TIME-4, TIME-5).
abstract final class LogRules {
  static const _max = NumberInput.maxValue;

  /// Stepper values for the next set (LOG-3', LOG-3a, LOG-3b, LOG-3c):
  /// set *k* of the most recent finished session ([lastSession]), else the
  /// set just added to the current draft ([current]), else 0 and 0. Reps-only
  /// sets have no weight, which shows as 0. Replaces sprint 1's LOG-3 / D21
  /// ("the last set").
  static StepperValues prefill({
    required List<SetData> lastSession,
    required List<SetData> current,
  }) {
    final source = Prefill.next<SetData?>(
      lastSession: lastSession,
      current: current,
      empty: null,
    );
    if (source == null) return (reps: 0, weightKg: 0);
    return valuesOf(source);
  }

  /// The stepper values that show [set]: for the next set, and when a set
  /// is loaded to be edited (FIX-33b). No weight shows as 0.
  static StepperValues valuesOf(SetData set) =>
      (reps: set.reps, weightKg: set.weightKg ?? 0);

  /// Reps ± [delta], kept within 0..9999.
  static int stepReps(int reps, int delta) => (reps + delta).clamp(0, _max);

  /// Weight ± [delta] in the display unit (LOG-2), kept within 0..9999 of
  /// that unit. Steps start from the number shown, so 88 lb + 1 is exactly
  /// 89 lb, not 89.0004, and 8 kg shown as 17.6 lb + 1 is 18.6 lb.
  static double stepWeightKg(double weightKg, int delta, WeightUnit unit) {
    final next = (displayWeight(weightKg, unit) + delta)
        .clamp(0, _max)
        .toDouble();
    return UnitConverter.displayToKg(next, unit);
  }

  /// A weight typed in the display unit, stored as kg (UNIT-1, UNIT-5).
  /// The value was already validated by `NumberInput.parseDecimal`. When
  /// the number typed is the one [currentKg] shows as, the stored weight
  /// is kept: confirming 17.6 lb (8 kg) does not store 7.98 kg (FIX-28b).
  static double typedWeightKg(
    double typed,
    WeightUnit unit, {
    double? currentKg,
  }) {
    if (currentKg != null && typed == displayWeight(currentKg, unit)) {
      return currentKg;
    }
    return UnitConverter.displayToKg(typed.clamp(0, _max).toDouble(), unit);
  }

  /// The weight in the display unit, as shown: the typed number, or a
  /// conversion with one decimal (FIX-28). The steppers hold the stored
  /// kg, so a switch never changes the weight (FIX-28b), and the
  /// suggestion is the last record's original number converted (FIX-29a).
  static double displayWeight(double weightKg, WeightUnit unit) =>
      ExerciseWeights.shown(weightKg, unit);

  /// The set Add set would save, or `null` when reps < 1 (LOG-4). A timed
  /// exercise saves a time set of [seconds] (the Time card, TIME-4 (sprint
  /// 8)), `null` under 1 second. The weight is saved only while the
  /// exercise uses weight (TIME-1, TIME-3 (sprint 8)).
  static SetData? setToAdd(
    StepperValues v,
    Exercise exercise, {
    int seconds = 0,
  }) {
    final weightKg = exercise.useWeight ? v.weightKg : null;
    if (exercise.isTimed) {
      if (seconds < 1) return null;
      return SetData.timed(durationSeconds: seconds, weightKg: weightKg);
    }
    if (v.reps < 1) return null;
    return SetData(reps: v.reps, weightKg: weightKg);
  }

  /// The Time card's step (TIME-4 (sprint 8)): 5 seconds.
  static const holdStepSeconds = 5;

  /// The Time card's largest value: 59:59 (POP-3).
  static const maxHoldSeconds = 59 * 60 + 59;

  /// The Time card's value ± one 5 s step, kept within 0:00..59:59.
  static int stepHold(int seconds, int delta) =>
      (seconds + delta * holdStepSeconds).clamp(0, maxHoldSeconds);

  /// The Time card's starting value: the exercise's last goal, or 1:00 for
  /// a new timed exercise (TIME-4 (sprint 8), A95).
  static int holdGoal(Exercise exercise) =>
      exercise.timeGoalSeconds ?? ExerciseDefaults.timeGoalSeconds;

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

  /// Whether a session time counts as changed (LOG-12, A58): it is at
  /// least a minute away from [referenceMillis], earlier or later. The
  /// reference is a draft's `createdAt`, or "now" for a session that has no
  /// draft yet.
  static bool isTimeChanged(ZonedInstant at, int referenceMillis) =>
      (at.utcMillis - referenceMillis).abs() >= _minuteMillis;

  static const _minuteMillis = 60 * 1000;

  /// The session time to mark as changed (LOG-12): a draft's `performedAt`
  /// when it is at least a minute from its `createdAt`; without a draft,
  /// the time picked for the first set ([pickedAt], kept only when
  /// changed). `null` when unchanged.
  static ZonedInstant? changedAt({
    required ZonedInstant? draftPerformedAt,
    required int? draftCreatedAtMillis,
    required ZonedInstant? pickedAt,
  }) {
    if (draftPerformedAt == null || draftCreatedAtMillis == null) {
      return pickedAt;
    }
    return isTimeChanged(draftPerformedAt, draftCreatedAtMillis)
        ? draftPerformedAt
        : null;
  }

  /// Whether [picked] would be in the future (to tell the user).
  static bool isFuture(ZonedInstant picked, ZonedInstant now) =>
      picked.utcMillis > now.utcMillis;

  static ZonedInstant _notAfter(ZonedInstant picked, ZonedInstant now) =>
      isFuture(picked, now) ? now : picked;
}
