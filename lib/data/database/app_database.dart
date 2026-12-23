import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/units.dart';
import '../../domain/models/models.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's SQLite database (DATA_MODEL.md).
///
/// `schemaVersion` 1 is the first release (sprint 1); 2 is sprint 2; 3 is
/// sprint 3; 4 to 7 are sprint 8 (DATA_MODEL.md, "Migrations"). Never
/// edit a shipped version: add a new version with a step instead.
/// `test/fixtures/schema_v1.sql` to `schema_v6.sql` are the exact shipped
/// schemas, used by the migration tests.
@DriftDatabase(
  tables: [
    Categories,
    Exercises,
    Entries,
    WorkoutSets,
    BodyMeasurements,
    BodyMeasurementValues,
    Settings,
    // schema v2 (its `cardio_intervals` table is dropped in v3)
    Routines,
    RoutineItems,
    RoutineRuns,
    RoutineRunItems,
    // schema v3
    CardioFields,
    CardioValues,
    RoutineCompletions,
    // schema v6
    CardioSessionIntervals,
    CardioIntervalValues,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The on-device database file.
  factory AppDatabase.open() =>
      AppDatabase(driftDatabase(name: 'workout_tracker'));

  /// Whether this open created the database file's schema (a fresh
  /// install). Set before the first query returns; the first-run flow
  /// tells a fresh install from an upgrade by it (A63).
  bool get wasCreated => _wasCreated;
  bool _wasCreated = false;

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // EX-3: an exercise's type can never change.
      await customStatement('''
        CREATE TRIGGER exercises_type_immutable
        BEFORE UPDATE OF type ON exercises
        WHEN NEW.type IS NOT OLD.type
        BEGIN
          SELECT RAISE(ABORT, 'exercise type is immutable');
        END
      ''');
    },
    onUpgrade: (m, from, to) async {
      // One transaction for every step: a failure leaves the database as
      // it was, at its old version (SQLite DDL is transactional).
      await transaction(() async {
        // v1 to v2 (sprint 2), additive only: no v1 column changes and no
        // row is rewritten. v1's `type` has no CHECK (verified against the
        // v1 schema), so `cardio` needs no table rebuild and the type
        // trigger stays.
        if (from < 2) {
          await m.addColumn(exercises, exercises.restSeconds);
          await m.addColumn(exercises, exercises.weightUnit);
          await m.addColumn(exercises, exercises.cardioMetrics);
          // The table class is gone since v3; its shipped v2 definition is
          // frozen here so this step never changes.
          await customStatement(_v2CardioIntervalsTable);
          await customStatement(_v2CardioIntervalsIndex);
          await m.createTable(routines);
          // Frozen as shipped (schema_v2.sql): the table classes have
          // grown since (v7).
          await customStatement(_v2RoutineItemsTable);
          await m.createTable(routineRuns);
          await customStatement(_v2RoutineRunItemsTable);
        }
        // v2 to v3 (sprint 3): one new column, three new tables, and the
        // never-used `cardio_intervals` dropped only if it is empty.
        if (from < 3) {
          final intervals = await customSelect(
            'SELECT COUNT(*) AS n FROM cardio_intervals',
          ).getSingle();
          final n = intervals.read<int>('n');
          if (n > 0) {
            throw CardioIntervalsNotEmptyException(n);
          }
          await m.addColumn(entries, entries.durationSeconds);
          // Frozen as shipped (schema_v3.sql): the table class has grown
          // since (v6's scope), and this step must not change.
          await customStatement(_v3CardioFieldsTable);
          await m.createIndex(cardioFieldsExercise);
          await m.createTable(cardioValues);
          // Frozen as shipped (schema_v3.sql): the table class has grown
          // since (v4's run_id), and this step must not change.
          await customStatement(_v3RoutineCompletionsTable);
          await m.createIndex(routineCompletionsFinished);
          await customStatement('DROP INDEX cardio_intervals_entry');
          await customStatement('DROP TABLE cardio_intervals');
        }
        // v3 to v4 (sprint 8, phase Y2; Q85, Q90 (a)), additive only: the
        // run link on entries and completions (HOME-1 (sprint 8)) and a
        // rest time column that allows 0 to 59:59. The old `rest_seconds`
        // stays, unused; its values are copied.
        if (from < 4) {
          await m.addColumn(entries, entries.runId);
          await m.createIndex(entriesRun);
          await m.addColumn(routineCompletions, routineCompletions.runId);
          await m.addColumn(exercises, exercises.restSecondsV4);
          await customStatement(
            'UPDATE exercises SET rest_seconds_v4 = rest_seconds',
          );
          // Past routine workouts get their link back (the owner's answer
          // in Y2): a finished session of one of the routine's exercises,
          // finished inside a completion's window (the rule the run used
          // for Done), takes that completion's id as its run id, and the
          // completion takes it too. Exercises swapped or added during an
          // old run are not in the routine and keep the time rule.
          await customStatement(_v4LinkPastSessions);
          await customStatement(_v4LinkPastCompletions);
        }
        // v4 to v5 (sprint 8, phase Y4; D166): Count and Use weight
        // (TIME-1, TIME-2 (sprint 8)) and time sets (TIME-4). Exercises get
        // two columns; `repsWeight` ones use weight, every other one not.
        // `sets` is rebuilt (its v1 `reps NOT NULL` cannot be relaxed by
        // ALTER): every row is copied with its id and values unchanged.
        if (from < 5) {
          await m.addColumn(exercises, exercises.useWeight);
          await m.addColumn(exercises, exercises.timeGoalSeconds);
          await customStatement(
            "UPDATE exercises SET use_weight = 1 WHERE type = 'repsWeight'",
          );
          await customStatement(_v5SetsTable);
          await customStatement(
            'INSERT INTO sets_v5 (id, entry_id, position, reps, weight_kg, '
            'duration_seconds) SELECT id, entry_id, position, reps, '
            'weight_kg, NULL FROM sets',
          );
          await customStatement('DROP INDEX sets_entry');
          await customStatement('DROP TABLE sets');
          await customStatement('ALTER TABLE sets_v5 RENAME TO sets');
          await customStatement(_v5SetsIndex);
        }
        // v5 to v6 (sprint 8, phase Y6; D166, schema plan item 3), additive
        // only: a custom field's scope (INT-6; existing custom fields count
        // per interval) and the interval tables (INT-1). Old sessions get
        // no intervals and read as one (INT-12): no row is rewritten.
        if (from < 6) {
          await m.addColumn(cardioFields, cardioFields.scope);
          await customStatement(
            "UPDATE cardio_fields SET scope = 'interval' WHERE kind = 'custom'",
          );
          await m.createTable(cardioSessionIntervals);
          await m.createIndex(cardioSessionIntervalsEntry);
          await m.createTable(cardioIntervalValues);
        }
        // v6 to v7 (sprint 8, Y7), additive only: superset links on routine
        // and run items (SSET-1) and the shared key of a superset's member
        // sessions (SSET-8). Nothing is rewritten: nothing is linked.
        if (from < 7) {
          await m.addColumn(routineItems, routineItems.linkedNext);
          await m.addColumn(routineRunItems, routineRunItems.linkedNext);
          await m.addColumn(entries, entries.supersetKey);
        }
        // v7 to v8 (sprint 9, Z1), additive only: the rating and the note
        // of a finished run (RATE-5). No row is rewritten: old completions
        // are unrated.
        if (from < 8) {
          await m.addColumn(routineCompletions, routineCompletions.rating);
          await m.addColumn(routineCompletions, routineCompletions.note);
        }
      });
    },
    beforeOpen: (details) async {
      _wasCreated = details.wasCreated;
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Emits [load]'s result now and again after every committed write to any
  /// of [tables]. Reloads are coalesced: if writes arrive while a load runs,
  /// one more load follows. (Like a React Query `useQuery` that
  /// auto-invalidates on table changes.)
  ///
  /// All repository streams use this instead of drift's `.watch()`, which
  /// leaves a timer behind on cancel; that breaks widget tests whenever a
  /// screen's auto-disposed provider unsubscribes.
  Stream<T> watchTables<T>(
    Iterable<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() load,
  ) {
    late final StreamController<T> controller;
    StreamSubscription<Set<TableUpdate>>? updates;
    var running = false;
    var dirty = false;

    Future<void> refresh() async {
      if (running) {
        dirty = true;
        return;
      }
      running = true;
      do {
        dirty = false;
        try {
          final value = await load();
          if (!controller.isClosed) controller.add(value);
        } catch (e, s) {
          if (!controller.isClosed) controller.addError(e, s);
        }
      } while (dirty && !controller.isClosed);
      running = false;
    }

    controller = StreamController<T>(
      onListen: () {
        updates = tableUpdates(
          TableUpdateQuery.onAllTables(tables),
        ).listen((_) => refresh());
        unawaited(refresh());
      },
      onCancel: () => updates?.cancel(),
    );
    return controller.stream;
  }
}

/// The v2 to v3 migration refused to drop `cardio_intervals` because it
/// holds rows (DATA_MODEL.md, v2 to v3 step 3). Nothing was changed.
final class CardioIntervalsNotEmptyException implements Exception {
  const CardioIntervalsNotEmptyException(this.rows);
  final int rows;

  @override
  String toString() =>
      'CardioIntervalsNotEmptyException: cardio_intervals has $rows rows; '
      'the v3 migration will not drop them';
}

// The shipped v2 definition of `cardio_intervals` (test/fixtures/
// schema_v2.sql). Never edit.
const _v2CardioIntervalsTable =
    'CREATE TABLE "cardio_intervals" ("id" TEXT NOT NULL, "entry_id" TEXT '
    'NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER '
    'NOT NULL, "duration_seconds" INTEGER NOT NULL CHECK("duration_seconds" '
    '>= 1), "distance_m" REAL NULL, "speed_kmh" REAL NULL, "incline_percent" '
    'REAL NULL, "level" REAL NULL, "heart_rate_bpm" INTEGER NULL, '
    '"calories_kcal" REAL NULL, PRIMARY KEY ("id"), UNIQUE ("entry_id", '
    '"position"));';

/// The v3 to v4 backfill of the run link (HOME-1 (sprint 8), Y2).
const _v4LinkPastSessions = """
  UPDATE entries SET run_id = (
    SELECT c.id FROM routine_completions c
    JOIN routine_items i ON i.routine_id = c.routine_id
    WHERE i.exercise_id = entries.exercise_id
      AND entries.finished_at >= c.started_at
      AND entries.finished_at <= c.finished_at
    ORDER BY c.finished_at DESC, c.id DESC
    LIMIT 1
  )
  WHERE status = 'finished' AND run_id IS NULL
""";
const _v4LinkPastCompletions = '''
  UPDATE routine_completions SET run_id = id
  WHERE run_id IS NULL
    AND EXISTS (SELECT 1 FROM entries e WHERE e.run_id = routine_completions.id)
''';

/// `routine_items` and `routine_run_items` exactly as the shipped v2 app
/// created them (`test/fixtures/schema_v2.sql`); the v1 to v2 step creates
/// them from here, and the v6 to v7 step adds `linked_next`. Never edit.
const _v2RoutineItemsTable =
    'CREATE TABLE "routine_items" ("id" TEXT NOT NULL, "routine_id" TEXT NOT '
    'NULL REFERENCES routines (id) ON DELETE CASCADE, "position" INTEGER NOT '
    'NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE '
    'RESTRICT, PRIMARY KEY ("id"), UNIQUE ("routine_id", "position"), UNIQUE '
    '("routine_id", "exercise_id"));';
const _v2RoutineRunItemsTable =
    'CREATE TABLE "routine_run_items" ("id" TEXT NOT NULL, "run_id" TEXT NOT '
    'NULL REFERENCES routine_runs (id) ON DELETE CASCADE, "position" INTEGER '
    'NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON '
    'DELETE RESTRICT, "original_exercise_id" TEXT NULL REFERENCES exercises '
    '(id) ON DELETE RESTRICT, "source" TEXT NOT NULL, "skipped" INTEGER NOT '
    'NULL DEFAULT 0 CHECK ("skipped" IN (0, 1)), PRIMARY KEY ("id"), UNIQUE '
    '("run_id", "position"), UNIQUE ("run_id", "exercise_id"));';

/// `routine_completions` exactly as the shipped v3 app created it
/// (`test/fixtures/schema_v3.sql`); the v2 to v3 step creates it from here,
/// and the v3 to v4 step adds `run_id`.
const _v3RoutineCompletionsTable =
    'CREATE TABLE "routine_completions" ("id" TEXT NOT NULL, "routine_id" '
    'TEXT NULL REFERENCES routines (id) ON DELETE SET NULL, "routine_name" '
    'TEXT NOT NULL, "started_at" INTEGER NOT NULL, "finished_at" INTEGER NOT '
    'NULL, "utc_offset_minutes" INTEGER NOT NULL, PRIMARY KEY ("id"));';

/// `cardio_fields` exactly as the shipped v3 app created it
/// (`test/fixtures/schema_v3.sql`); the v2 to v3 step creates it from here,
/// and the v5 to v6 step adds `scope`. Never edit.
const _v3CardioFieldsTable =
    'CREATE TABLE "cardio_fields" ("id" TEXT NOT NULL, "exercise_id" TEXT '
    'NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "kind" TEXT NOT '
    'NULL, "preset_key" TEXT NULL, "name" TEXT NULL, "name_key" TEXT NULL, '
    '"unit" TEXT NULL, "step" REAL NULL, "position" INTEGER NOT NULL, '
    '"hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), PRIMARY '
    'KEY ("id"), UNIQUE ("exercise_id", "preset_key"), UNIQUE '
    '("exercise_id", "name_key"), CHECK ((kind = \'preset\' AND preset_key '
    'IS NOT NULL AND name IS NULL AND name_key IS NULL AND unit IS NULL AND '
    'step IS NULL) OR (kind = \'custom\' AND preset_key IS NULL AND name IS '
    'NOT NULL AND name_key IS NOT NULL AND step IS NOT NULL)));';

/// `sets` as the v5 app creates it (the table class of schema v5), under a
/// temporary name for the rebuild; frozen here so the v4 to v5 step never
/// changes when the class grows. Never edit.
const _v5SetsTable =
    'CREATE TABLE "sets_v5" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL '
    'REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, '
    '"reps" INTEGER NULL CHECK("reps" >= 1), "weight_kg" REAL NULL, '
    '"duration_seconds" INTEGER NULL CHECK("duration_seconds" >= 1), '
    'PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"), CHECK ((reps IS '
    'NULL) <> (duration_seconds IS NULL)));';
const _v5SetsIndex = 'CREATE INDEX sets_entry ON sets (entry_id);';
const _v2CardioIntervalsIndex =
    'CREATE INDEX cardio_intervals_entry ON cardio_intervals (entry_id);';
