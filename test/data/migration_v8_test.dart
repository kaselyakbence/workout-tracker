import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/data/database/app_database.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;

/// Schema v7 to v8 (sprint 9, phase Z1; DATA_MODEL.md, "v7 to v8"): the
/// rating and the note of a finished run (RATE-5). The v7 database is built
/// from `test/fixtures/schema_v7.sql`, the exact schema the shipped v7 app
/// creates, then opened by the current app.
void main() {
  final v7Schema = File('test/fixtures/schema_v7.sql').readAsStringSync();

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

  /// Every table that holds data: a superset, a session with two
  /// intervals, a run in progress, and completions with and without a link.
  void seedV7(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES ('c1', 'Chest', 'chest', 0, 1000);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1001, 150, 'lb', NULL, 90, 1, NULL),
        ('x2', 'Plank', 'plank', 'timed', NULL, 0, 1002, NULL, NULL, NULL, NULL, 0, 60),
        ('x4', 'Stairmaster', 'stairmaster', 'cardio', NULL, 0, 1004, NULL, NULL, NULL, NULL, 0, NULL);
      INSERT INTO entries VALUES
        ('e1', 'x1', 'finished', 1760000000000, 120, 'Felt strong', 1760000000000, 1760000600000, NULL, 'k1', 'g1'),
        ('e2', 'x2', 'finished', 1760100000000, 60, NULL, 1760100000000, 1760100100000, NULL, NULL, 'g1'),
        ('e3', 'x4', 'finished', 1760200000000, 60, NULL, 1760200000000, 1760201800000, 1500, NULL, NULL),
        ('e4', 'x4', 'draft', 1760300000000, 60, NULL, 1760300000000, NULL, 600, NULL, NULL);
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
      INSERT INTO routine_items VALUES ('ri1', 'r1', 1, 'x1', 1), ('ri2', 'r1', 2, 'x2', 0);
      INSERT INTO routine_runs VALUES ('run1', 'r1', 1760190000000, 60);
      INSERT INTO routine_run_items VALUES
        ('rr1', 'run1', 1, 'x1', NULL, 'routine', 0, 0);
      INSERT INTO cardio_session_intervals VALUES
        ('i1', 'e3', 1, 900), ('i2', 'e3', 2, 600);
      INSERT INTO cardio_interval_values VALUES ('i1', 'f1', 8), ('i2', 'f1', 10);
      INSERT INTO routine_completions VALUES
        ('k1', 'r1', 'Push day', 1759990000000, 1760000700000, 120, 'k1'),
        ('k0', NULL, 'Old day', 1758990000000, 1759000700000, 120, NULL);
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

  AppDatabase openV7(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v7Schema);
        db.userVersion = 7;
        seed(db);
        if (before != null) {
          for (final t in tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v7 database migrates with every row intact and its completions '
      'unrated', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV7(seedV7, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 8);
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
    expect(
      await dump(db, 'routine_completions', columns: ['id', 'rating', 'note']),
      [
        {'id': 'k1', 'rating': null, 'note': null},
        {'id': 'k0', 'rating': null, 'note': null},
      ],
    );
  });

  test('a migrated completion can be rated; the database refuses 0 and '
      '6', () async {
    final db = openV7(seedV7);
    addTearDown(db.close);
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 12, 23, 11)));
    expect((await r.completions.watchById('k0').first)!.rating, isNull);
    await r.completions.rate('k0', rating: 4, note: ' Good. ');
    final rated = (await r.completions.watchById('k0').first)!;
    expect((rated.rating, rated.note), (4, 'Good.'));
    for (final bad in [0, 6]) {
      await expectLater(
        db.customStatement('UPDATE routine_completions SET rating = $bad'),
        throwsA(anything),
      );
    }
  });

  test('a fresh v8 database and one migrated from v7 have the same '
      'structure', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    final migrated = openV7((_) {});
    addTearDown(fresh.close);
    addTearDown(migrated.close);
    expect(
      await schemaStructure(migrated, tables),
      await schemaStructure(fresh, tables),
    );
  });

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v8');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v7.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v7Schema);
    seed.userVersion = 7;
    seedV7(seed);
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
    expect(version.data.values.single, 8);
    await db.close();
  });
}
