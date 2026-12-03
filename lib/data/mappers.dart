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
  );
}

extension SetRowMapper on WorkoutSetRow {
  WorkoutSet toModel() => WorkoutSet(
    id: id,
    entryId: entryId,
    position: position,
    data: SetData(reps: reps, weightKg: weightKg),
  );
}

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
  );
}

extension BodyMeasurementValueRowMapper on BodyMeasurementValueRow {
  MeasurementValue toModel() =>
      MeasurementValue(kind: kind, value: value, name: name, unit: unit);
}
