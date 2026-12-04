import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/data/database/app_database.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;

/// Schema v6 to v7 (sprint 8, phase Y7; DATA_MODEL.md, "v6 to v7"): the
/// superset links on routine and run items (SSET-1) and the shared key of
/// a superset's sessions (SSET-8). The v6 database is built from
/// `test/fixtures/schema_v6.sql`, the exact schema the shipped v6 app
/// creates, then opened by the current app.
void main() {
  final v6Schema = File('test/fixtures/schema_v6.sql').readAsStringSync();

  const tables = [
    'categories',
    'exercises',
    'entries',
    'sets',
    'body_measurements',
    'body_measurement_values',
    'settings',
    'routines',
    'routine_items',
    'routine_runs',
    'routine_run_items',
    'cardio_fields',
    'cardio_values',
    'routine_completions',
    'cardio_session_intervals',
    'cardio_interval_values',
  ];

  /// Every table that holds data, with the Stairmaster's session with
  /// two intervals, a routine of four and a run in progress.
  void seedV6(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES ('c1', 'Chest', 'chest', 0, 1000);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1001, 150, 'lb', NULL, 90, 1, NULL),
        ('x2', 'Plank', 'plank', 'timed', NULL, 0, 1002, NULL, NULL, NULL, NULL, 0, 60),
        ('x4', 'Stairmaster', 'stairmaster', 'cardio', NULL, 0, 1004, NULL, NULL, NULL, NULL, 0, NULL);
      INSERT INTO entries VALUES
        ('e1', 'x1', 'finished', 1760000000000, 120, 'Felt strong', 1760000000000, 1760000600000, NULL, 'k1'),
        ('e2', 'x2', 'finished', 1760100000000, 60, NULL, 1760100000000, 1760100100000, NULL, NULL),
        ('e3', 'x4', 'finished', 1760200000000, 60, NULL, 1760200000000, 1760201800000, 1500, NULL),
        ('e4', 'x4', 'draft', 1760300000000, 60, NULL, 1760300000000, NULL, 600, NULL);
      INSERT INTO sets VALUES
        ('s1', 'e1', 1, 8, 39.916128, NULL),
        ('s2', 'e2', 1, NULL, NULL, 45);
      INSERT INTO cardio_fields VALUES
        ('f1', 'x4', 'preset', 'level', NULL, NULL, NULL, NULL, 1, 0, NULL),
        ('f2', 'x4', 'preset', 'calories', NULL, NULL, NULL, NULL, 2, 0, NULL),
        ('f3', 'x4', 'custom', NULL, 'Floors', 'floors', 'floors', 1, 3, 0, 'session');
      INSERT INTO cardio_values VALUES
        ('e3', 'f1', 8), ('e3', 'f2', 280), ('e3', 'f3', 52), ('e4', 'f1', 6);
      INSERT INTO body_measurements VALUES
        ('b1', 1759000000000, 120, 64.2, 13, 'morning');
      INSERT INTO body_measurement_values VALUES
        ('v1', 'b1', 'waist_cm', NULL, NULL, 80);
      INSERT INTO settings VALUES ('weightUnit', 'kg'), ('restSeconds', '120');
      INSERT INTO routines VALUES ('r1', 'Push day', 'push day', 1006);
      INSERT INTO routine_items VALUES ('ri1', 'r1', 1, 'x1'), ('ri2', 'r1', 2, 'x2');
      INSERT INTO routine_runs VALUES ('run1', 'r1', 1760190000000, 60);
      INSERT INTO routine_run_items VALUES
        ('rr1', 'run1', 1, 'x1', NULL, 'routine', 0);
      INSERT INTO cardio_session_intervals VALUES
        ('i1', 'e3', 1, 900), ('i2', 'e3', 2, 600);
      INSERT INTO cardio_interval_values VALUES ('i1', 'f1', 8), ('i2', 'f1', 10);
      INSERT INTO routine_completions VALUES
        ('k1', 'r1', 'Push day', 1759990000000, 1760000700000, 120, 'k1');
    ''');
  }

  List<Map<String, Object?>> dumpRaw(raw.Database db, String table) => [
    for (final row in db.select('SELECT * FROM $table ORDER BY rowid'))
      Map.of(row),
  ];

  Future<List<Map<String, Object?>>> dump(
    AppDatabase db,
    String table, {
    List<String>? columns,
  }) async {
    final select = columns == null ? '*' : columns.join(', ');
    final rows = await db
        .customSelect('SELECT $select FROM $table ORDER BY rowid')
        .get();
    return [for (final r in rows) Map.of(r.data)];
  }

  AppDatabase openV6(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v6Schema);
        db.userVersion = 6;
        seed(db);
        if (before != null) {
          for (final t in tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v6 database migrates with every row intact and nothing '
      'linked', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV6(seedV6, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 7);
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
    expect(await dump(db, 'routine_items', columns: ['linked_next']), [
      {'linked_next': 0},
      {'linked_next': 0},
    ]);
    expect(await dump(db, 'routine_run_items', columns: ['linked_next']), [
      {'linked_next': 0},
    ]);
    expect(
      {
        for (final r in await dump(db, 'entries', columns: ['superset_key']))
          r['superset_key'],
      },
      {null},
    );
  });

  test('the repositories read the migrated rows', () async {
    final db = openV6(seedV6);
    addTearDown(db.close);
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 12, 1, 11)));
    final routine = (await r.routines.byId('r1'))!;
    expect(routine.exerciseIds, ['x1', 'x2']);
    expect(routine.linkedNext, isEmpty);
    expect((await r.entries.byId('e1'))!.entry.supersetKey, isNull);
  });

  test('a fresh v7 database and one migrated from v6 have the same '
      'structure', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    final migrated = openV6((_) {});
    addTearDown(fresh.close);
    addTearDown(migrated.close);
    expect(
      await schemaStructure(migrated, tables),
      await schemaStructure(fresh, tables),
    );
  });

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v7');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v6.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v6Schema);
    seed.userVersion = 6;
    seedV6(seed);
    seed.close();

    var db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    final rows = await db
        .customSelect('SELECT COUNT(*) AS n FROM routine_items')
        .get();
    expect(rows.single.data['n'], 2);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 7);
    await db.close();
  });
}
