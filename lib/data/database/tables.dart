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

  /// **Deprecated (schema v3): unused, always `NULL`.** Sprint 2's planned
  /// cardio metrics; kept to avoid a table rebuild. Cardio fields live in
  /// [CardioFields].
  TextColumn get cardioMetrics => text().nullable()();

  // ---- schema v4 (sprint 8): added by the v3 to v4 migration; keep last.

  /// Own rest time, 0..3599 s (0 = no rest); `NULL` = the Settings
  /// default (POP-2, POP-4, Q90 (a)). Copied from [restSeconds] by the
  /// migration; [restSeconds] stays in the table, **unused** (its v2 CHECK
  /// of 15..600 cannot be relaxed without a rebuild).
  IntColumn get restSecondsV4 => integer().nullable().check(
    // ignore: recursive_getters
    restSecondsV4.isBetweenValues(0, 3599),
  )();

  // ---- schema v5 (sprint 8, Y4): added by the v4 to v5 migration; keep
  // last.

  /// Use weight (TIME-1 (sprint 8)): whether the Log shows a Weight card.
  /// Free to change; set to true for `repsWeight` exercises by the
  /// migration (TIME-2).
  BoolColumn get useWeight => boolean().withDefault(const Constant(false))();

  /// A timed exercise's goal, 0..3599 s (0 = no target, TIME-4 (sprint
  /// 8)); `NULL` = never set.
  IntColumn get timeGoalSeconds => integer().nullable().check(
    // ignore: recursive_getters
    timeGoalSeconds.isBetweenValues(0, 3599),
  )();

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
@TableIndex(name: 'entries_run', columns: {#runId})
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

  // ---- schema v3 (sprint 3): added by the v2 to v3 migration; keep last.

  /// A cardio session's duration, at least 1 s; `NULL` for strength
  /// entries (repository rule by exercise type).
  IntColumn get durationSeconds =>
      // ignore: recursive_getters
      integer().nullable().check(durationSeconds.isBiggerOrEqualValue(1))();

  // ---- schema v4 (sprint 8): added by the v3 to v4 migration; keep last.

  /// The routine run this session was started from or counted done in
  /// (HOME-1 (sprint 8), FIX-58); `NULL` = none. Not a foreign key: the
  /// run row is deleted at Finish, and [RoutineCompletions.runId] keeps
  /// the same id.
  TextColumn get runId => text().nullable()();

  // ---- schema v7 (sprint 8): added by the v6 to v7 migration; keep last.

  /// One id shared by the member sessions of one run of a superset
  /// (SSET-8), for History's "Superset with ..."; `NULL` = none.
  TextColumn get supersetKey => text().nullable()();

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

  /// The reps, at least 1; `NULL` for a time set (schema v5).
  // Drift's column-check idiom references the column inside its own getter.
  IntColumn get reps =>
      // ignore: recursive_getters
      integer().nullable().check(reps.isBiggerOrEqualValue(1))();
  RealColumn get weightKg => real().nullable()();

  /// A time set's hold, at least 1 s; `NULL` for a reps set (schema v5,
  /// TIME-4 (sprint 8)). Exactly one of [reps] and this is set.
  IntColumn get durationSeconds =>
      // ignore: recursive_getters
      integer().nullable().check(durationSeconds.isBiggerOrEqualValue(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {entryId, position},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK ((reps IS NULL) <> (duration_seconds IS NULL))',
  ];
}

/// A cardio activity's fields (schema v3, CARDIO-3). A preset row has
/// [presetKey] and no custom columns; a custom row the opposite. Fields are
/// never deleted, only hidden (CARDIO-4).
@DataClassName('CardioFieldRow')
@TableIndex(name: 'cardio_fields_exercise', columns: {#exerciseId, #position})
class CardioFields extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  TextColumn get kind => textEnum<CardioFieldKind>()();
  TextColumn get presetKey => textEnum<CardioPreset>().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get nameKey => text().nullable()();
  TextColumn get unit => text().nullable()();
  RealColumn get step => real().nullable()();
  IntColumn get position => integer()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();

  // ---- schema v6 (sprint 8, Y6): added by the v5 to v6 migration; keep
  // last.

  /// How a custom field counts (INT-6): `interval` or `session`; `NULL`
  /// for presets (their scope is the catalog's) and reads as `interval`.
  TextColumn get scope => textEnum<CardioScope>().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  // SQLite treats NULLs as distinct, so each key only binds the rows of
  // its own kind.
  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {exerciseId, presetKey},
    {exerciseId, nameKey},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK ((kind = 'preset' AND preset_key IS NOT NULL AND name IS NULL "
        'AND name_key IS NULL AND unit IS NULL AND step IS NULL) OR '
        "(kind = 'custom' AND preset_key IS NULL AND name IS NOT NULL "
        'AND name_key IS NOT NULL AND step IS NOT NULL))',
  ];
}

/// One value of a cardio session (schema v3, CARDIO-6). A missing row means
/// no value.
@DataClassName('CardioValueRow')
class CardioValues extends Table {
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  TextColumn get fieldId =>
      text().references(CardioFields, #id, onDelete: KeyAction.restrict)();
  RealColumn get value => real()();

  @override
  Set<Column<Object>> get primaryKey => {entryId, fieldId};
}

/// One interval of a cardio session (schema v6, INT-1): its position (1..n)
/// and duration. A session saved before v6 has none and reads as one
/// interval (INT-12). The session total stays on `entries.duration_seconds`.
@DataClassName('CardioSessionIntervalRow')
@TableIndex(name: 'cardio_session_intervals_entry', columns: {#entryId})
class CardioSessionIntervals extends Table {
  @override
  String get tableName => 'cardio_session_intervals';

  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  IntColumn get durationSeconds =>
      // ignore: recursive_getters
      integer().check(durationSeconds.isBiggerOrEqualValue(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {entryId, position},
  ];
}

/// One per-interval value of an interval (schema v6, INT-1). A missing row
/// means no value.
@DataClassName('CardioIntervalValueRow')
class CardioIntervalValues extends Table {
  @override
  String get tableName => 'cardio_interval_values';

  TextColumn get intervalId => text().references(
    CardioSessionIntervals,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get fieldId =>
      text().references(CardioFields, #id, onDelete: KeyAction.restrict)();
  RealColumn get value => real()();

  @override
  Set<Column<Object>> get primaryKey => {intervalId, fieldId};
}

/// A finished routine run with at least one exercise done (schema v3,
/// ROUT-16). Keeps the routine's name as it was.
@DataClassName('RoutineCompletionRow')
@TableIndex(name: 'routine_completions_finished', columns: {#finishedAt})
class RoutineCompletions extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().nullable().references(
    Routines,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get routineName => text()();
  IntColumn get startedAt => integer()();
  IntColumn get finishedAt => integer()();

  /// The offset at [finishedAt] (its local date).
  IntColumn get utcOffsetMinutes => integer()();

  // ---- schema v4 (sprint 8): added by the v3 to v4 migration; keep last.

  /// The finished run's id, the one its entries carry in
  /// [Entries.runId] (HOME-1 (sprint 8)); `NULL` for completions saved
  /// before v4.
  TextColumn get runId => text().nullable()();

  // ---- schema v8 (sprint 9): added by the v7 to v8 migration; keep last.

  /// The rating of this finished run, 1 to 5 stars (RATE-5); `NULL` is
  /// unrated, never 0.
  IntColumn get rating => integer().nullable().check(
    // ignore: recursive_getters
    rating.isBetweenValues(1, 5),
  )();

  /// The note of the rating (RATE-5), trimmed; `NULL` for none.
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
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

  // ---- schema v7 (sprint 8): added by the v6 to v7 migration; keep last.

  /// Linked with the next item as a superset (SSET-1).
  BoolColumn get linkedNext => boolean().withDefault(const Constant(false))();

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

  // ---- schema v7 (sprint 8): added by the v6 to v7 migration; keep last.

  /// Linked with the next item as a superset (SSET-1), copied from the
  /// routine when the run starts.
  BoolColumn get linkedNext => boolean().withDefault(const Constant(false))();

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
