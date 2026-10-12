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

extension BodyMeasurementValueRowMapper on BodyMeasurementValueRow {
  MeasurementValue toModel() =>
      MeasurementValue(kind: kind, value: value, name: name, unit: unit);
}
