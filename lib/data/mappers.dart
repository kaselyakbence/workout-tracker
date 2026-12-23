import '../core/time.dart';
import '../domain/models/models.dart';
import 'database/app_database.dart';

// Row (drift) -> domain model conversions.

extension CategoryRowMapper on CategoryRow {
  Category toModel() =>
      Category(id: id, name: name, hidden: hidden, createdAtMillis: createdAt);
}

extension ExerciseRowMapper on ExerciseRow {
  Exercise toModel() => Exercise(
    id: id,
    name: name,
    type: type,
    categoryId: categoryId,
    hidden: hidden,
    createdAtMillis: createdAt,
    restSeconds: restSecondsV4,
    weightUnit: weightUnit,
    useWeight: useWeight,
    timeGoalSeconds: timeGoalSeconds,
  );
}

extension EntryRowMapper on EntryRow {
  Entry toModel() => Entry(
    id: id,
    exerciseId: exerciseId,
    status: status,
    performedAt: ZonedInstant(performedAt, utcOffsetMinutes),
    notes: notes,
    createdAtMillis: createdAt,
    finishedAtMillis: finishedAt,
    durationSeconds: durationSeconds,
    runId: runId,
    supersetKey: supersetKey,
  );
}

extension SetRowMapper on WorkoutSetRow {
  WorkoutSet toModel() => WorkoutSet(
    id: id,
    entryId: entryId,
    position: position,
    data: setData(
      reps: reps,
      weightKg: weightKg,
      durationSeconds: durationSeconds,
    ),
  );
}

/// A stored set's values (schema v5): a time set has a duration and no
/// reps, a reps set the opposite (the table's CHECK keeps exactly one).
SetData setData({
  required int? reps,
  required double? weightKg,
  required int? durationSeconds,
}) => durationSeconds != null
    ? SetData.timed(durationSeconds: durationSeconds, weightKg: weightKg)
    : SetData(reps: reps!, weightKg: weightKg);

/// The `sets` columns for [data]: `reps` is NULL for a time set.
({int? reps, int? durationSeconds}) setColumns(SetData data) => (
  reps: data.isTimed ? null : data.reps,
  durationSeconds: data.durationSeconds,
);

extension CardioFieldRowMapper on CardioFieldRow {
  CardioField toModel() => CardioField(
    id: id,
    exerciseId: exerciseId,
    preset: presetKey,
    name: name,
    unit: unit,
    step: step,
    position: position,
    hidden: hidden,
    customScope: scope,
  );
}

extension RoutineCompletionRowMapper on RoutineCompletionRow {
  RoutineCompletion toModel() => RoutineCompletion(
    id: id,
    routineId: routineId,
    routineName: routineName,
    startedAtMillis: startedAt,
    finishedAt: ZonedInstant(finishedAt, utcOffsetMinutes),
    runId: runId,
    rating: rating,
    note: note,
  );
}

extension BodyMeasurementValueRowMapper on BodyMeasurementValueRow {
  MeasurementValue toModel() =>
      MeasurementValue(kind: kind, value: value, name: name, unit: unit);
}
