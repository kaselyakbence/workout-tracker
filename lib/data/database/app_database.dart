import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/models.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's SQLite database (DATA_MODEL.md).
///
/// `schemaVersion` 1 is the first release. Never edit a shipped migration:
/// add a new version with a step instead.
@DriftDatabase(
  tables: [
    Categories,
    Exercises,
    Entries,
    WorkoutSets,
    BodyMeasurements,
    BodyMeasurementValues,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The on-device database file.
  factory AppDatabase.open() =>
      AppDatabase(driftDatabase(name: 'workout_tracker'));

  @override
  int get schemaVersion => 1;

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
