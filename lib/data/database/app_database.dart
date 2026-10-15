import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/units.dart';
import '../../domain/models/models.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's SQLite database (DATA_MODEL.md).
///
/// `schemaVersion` 1 is the first release (sprint 1); 2 is sprint 2
/// (DATA_MODEL.md, "Migrations"). Never edit a shipped version: add a new
/// version with a step instead. `test/fixtures/schema_v1.sql` is the exact
/// v1 schema, used by the migration tests.
@DriftDatabase(
  tables: [
    Categories,
    Exercises,
    Entries,
    WorkoutSets,
    BodyMeasurements,
    BodyMeasurementValues,
    Settings,
    // schema v2
    CardioIntervals,
    Routines,
    RoutineItems,
    RoutineRuns,
    RoutineRunItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The on-device database file.
  factory AppDatabase.open() =>
      AppDatabase(driftDatabase(name: 'workout_tracker'));

  @override
  int get schemaVersion => 2;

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
      // v1 to v2 (sprint 2), additive only: no v1 column changes and no row
      // is rewritten. v1's `type` has no CHECK (verified against the v1
      // schema), so `cardio` needs no table rebuild and the type trigger
      // stays. One transaction: a failure leaves the v1 database as it was.
      if (from < 2) {
        await transaction(() async {
          await m.addColumn(exercises, exercises.restSeconds);
          await m.addColumn(exercises, exercises.weightUnit);
          await m.addColumn(exercises, exercises.cardioMetrics);
          await m.createTable(cardioIntervals);
          await m.createIndex(cardioIntervalsEntry);
          await m.createTable(routines);
          await m.createTable(routineItems);
          await m.createTable(routineRuns);
          await m.createTable(routineRunItems);
        });
      }
    },
    beforeOpen: (details) async {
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
