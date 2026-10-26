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
/// sprint 3 (DATA_MODEL.md, "Migrations"). Never edit a shipped version:
/// add a new version with a step instead. `test/fixtures/schema_v1.sql`
/// and `schema_v2.sql` are the exact shipped schemas, used by the
/// migration tests.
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
  int get schemaVersion => 3;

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
          await m.createTable(routineItems);
          await m.createTable(routineRuns);
          await m.createTable(routineRunItems);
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
          await m.createTable(cardioFields);
          await m.createIndex(cardioFieldsExercise);
          await m.createTable(cardioValues);
          await m.createTable(routineCompletions);
          await m.createIndex(routineCompletionsFinished);
          await customStatement('DROP INDEX cardio_intervals_entry');
          await customStatement('DROP TABLE cardio_intervals');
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
const _v2CardioIntervalsIndex =
    'CREATE INDEX cardio_intervals_entry ON cardio_intervals (entry_id);';
