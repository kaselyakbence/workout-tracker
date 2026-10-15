import 'package:drift/drift.dart';

import '../../core/units.dart';
import '../../domain/models/models.dart';

// Drift table definitions for DATA_MODEL.md. Generated row classes use a
// `Row` suffix so they never clash with the domain models.
// (React analogy: this is the Prisma schema; build_runner generates the
// typed client into app_database.g.dart.)

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text().unique()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ExerciseRow')
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text().unique()();

  /// Immutable after insert (EX-3); a trigger enforces it.
  TextColumn get type => textEnum<ExerciseType>()();
  TextColumn get categoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  // ---- schema v2 (sprint 2): added by the v1 to v2 migration, so they
  // must stay last (ALTER TABLE ADD COLUMN appends). ----

  /// Own rest time, 15..600 s; `NULL` = the Settings default (EX-14).
  // ignore: recursive_getters
  IntColumn get restSeconds => integer().nullable().check(
    // ignore: recursive_getters
    restSeconds.isBetweenValues(15, 600),
  )();

  /// Own weight unit; `NULL` = follow Settings (UNIT-10).
  TextColumn get weightUnit => textEnum<WeightUnit>().nullable()();

  /// JSON array of [CardioMetric] names in catalog order; non-null only for
  /// cardio (CARD-2). Converted in the repository.
  TextColumn get cardioMetrics => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EntryRow')
@TableIndex(name: 'entries_status_performed', columns: {#status, #performedAt})
@TableIndex(
  name: 'entries_exercise_performed',
  columns: {#exerciseId, #status, #performedAt},
)
@TableIndex.sql(
  'CREATE UNIQUE INDEX entries_one_draft_per_exercise '
  "ON entries (exercise_id) WHERE status = 'draft'",
)
class Entries extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  TextColumn get status => textEnum<EntryStatus>()();
  IntColumn get performedAt => integer()();
  IntColumn get utcOffsetMinutes => integer()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get finishedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('WorkoutSetRow')
@TableIndex(name: 'sets_entry', columns: {#entryId})
class WorkoutSets extends Table {
  @override
  String get tableName => 'sets';

  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  // Drift's column-check idiom references the column inside its own getter.
  // ignore: recursive_getters
  IntColumn get reps => integer().check(reps.isBiggerOrEqualValue(1))();
  RealColumn get weightKg => real().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {entryId, position},
  ];
}

/// A cardio entry's intervals (schema v2, CARD-3). An entry has sets or
/// intervals, never both (the exercise type decides; repository rule).
@DataClassName('CardioIntervalRow')
@TableIndex(name: 'cardio_intervals_entry', columns: {#entryId})
class CardioIntervals extends Table {
  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  IntColumn get durationSeconds =>
      // ignore: recursive_getters
      integer().check(durationSeconds.isBiggerOrEqualValue(1))();
  RealColumn get distanceM => real().nullable()();
  RealColumn get speedKmh => real().nullable()();
  RealColumn get inclinePercent => real().nullable()();
  RealColumn get level => real().nullable()();
  IntColumn get heartRateBpm => integer().nullable()();
  RealColumn get caloriesKcal => real().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {entryId, position},
  ];
}

/// Routines (schema v2, ROUT-1).
@DataClassName('RoutineRow')
class Routines extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text().unique()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A routine's exercises in order (schema v2).
@DataClassName('RoutineItemRow')
class RoutineItems extends Table {
  TextColumn get id => text()();
  TextColumn get routineId =>
      text().references(Routines, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.restrict)();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {routineId, position},
    {routineId, exerciseId},
  ];
}

/// The active workout started from a routine (schema v2, ROUT-4). At most
/// one row (repository rule); finished or discarded runs are deleted.
@DataClassName('RoutineRunRow')
class RoutineRuns extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().nullable().references(
    Routines,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get startedAt => integer()();
  IntColumn get utcOffsetMinutes => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Where a run item came from (ROUT-8).
enum RunItemSource { routine, added }

/// A run's checklist items (schema v2). Done is derived, never stored.
@DataClassName('RoutineRunItemRow')
class RoutineRunItems extends Table {
  TextColumn get id => text()();
  TextColumn get runId =>
      text().references(RoutineRuns, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  TextColumn get originalExerciseId => text().nullable().references(
    Exercises,
    #id,
    onDelete: KeyAction.restrict,
  )();
  TextColumn get source => textEnum<RunItemSource>()();
  BoolColumn get skipped => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {runId, position},
    {runId, exerciseId},
  ];
}

@DataClassName('BodyMeasurementRow')
@TableIndex(name: 'body_measured', columns: {#measuredAt})
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  IntColumn get measuredAt => integer()();
  IntColumn get utcOffsetMinutes => integer()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPercent => real().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BodyMeasurementValueRow')
@TableIndex(name: 'body_values_measurement', columns: {#measurementId})
class BodyMeasurementValues extends Table {
  TextColumn get id => text()();
  TextColumn get measurementId =>
      text().references(BodyMeasurements, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text().map(const MeasurementKindConverter())();
  TextColumn get name => text().nullable()();
  TextColumn get unit => text().nullable()();
  RealColumn get value => real()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Stores [MeasurementKind] by its stable wire name (`waist_cm`, ...).
class MeasurementKindConverter extends TypeConverter<MeasurementKind, String> {
  const MeasurementKindConverter();

  @override
  MeasurementKind fromSql(String fromDb) => MeasurementKind.fromWire(fromDb);

  @override
  String toSql(MeasurementKind value) => value.wire;
}
