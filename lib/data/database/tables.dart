import 'package:drift/drift.dart';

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
