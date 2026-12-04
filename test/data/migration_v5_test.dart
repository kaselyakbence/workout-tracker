import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;

/// Schema v4 to v5 (sprint 8, phase Y4; DATA_MODEL.md, "v4 to v5"):
/// `exercises.use_weight` and `time_goal_seconds`, and `sets` rebuilt so a
/// set holds reps or a time (TIME-1, TIME-2, TIME-4 (sprint 8)). The v4
/// database is built from `test/fixtures/schema_v4.sql`, the exact schema
/// the shipped v4 app creates, then opened by the current app.
void main() {
  final v4Schema = File('test/fixtures/schema_v4.sql').readAsStringSync();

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
  ];

  /// Every table that holds data: Reps and weight, Reps only (one hidden),
  /// cardio, a draft, sets with and without a weight, a run and a
  /// completion with the run link.
  void seedV4(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES ('c1', 'Chest', 'chest', 0, 1000);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1001, 150, 'lb', NULL, 90),
        ('x2', 'Pull Up', 'pull up', 'repsOnly', NULL, 0, 1002, NULL, NULL, NULL, NULL),
        ('x3', 'Dip', 'dip', 'repsOnly', NULL, 1, 1003, NULL, NULL, NULL, 0),
        ('x4', 'Treadmill', 'treadmill', 'cardio', NULL, 0, 1004, NULL, NULL, NULL, NULL);
      INSERT INTO entries VALUES
        ('e1', 'x1', 'finished', 1760000000000, 120, 'Felt strong', 1760000000000, 1760000600000, NULL, 'k1'),
        ('e2', 'x2', 'draft', 1760100000000, 60, NULL, 1760100000000, NULL, NULL, NULL),
        ('e3', 'x4', 'finished', 1760200000000, 60, NULL, 1760200000000, 1760201800000, 1800, NULL),
        ('e4', 'x3', 'finished', 1760300000000, 60, NULL, 1760300000000, 1760300600000, NULL, NULL);
      INSERT INTO sets VALUES
        ('s1', 'e1', 1, 8, 39.916128),
        ('s2', 'e1', 2, 6, 0),
        ('s3', 'e2', 1, 12, NULL),
        ('s4', 'e4', 1, 9999, NULL);
      INSERT INTO cardio_fields VALUES
        ('f1', 'x4', 'preset', 'speed', NULL, NULL, NULL, NULL, 1, 0);
      INSERT INTO cardio_values VALUES ('e3', 'f1', 8.5);
      INSERT INTO body_measurements VALUES
        ('b1', 1759000000000, 120, 64.2, 13, 'morning');
      INSERT INTO body_measurement_values VALUES
        ('v1', 'b1', 'waist_cm', NULL, NULL, 80);
      INSERT INTO settings VALUES ('weightUnit', 'kg'), ('restSeconds', '120');
      INSERT INTO routines VALUES ('r1', 'Push day', 'push day', 1006);
      INSERT INTO routine_items VALUES ('ri1', 'r1', 1, 'x1');
      INSERT INTO routine_runs VALUES ('run1', 'r1', 1760190000000, 60);
      INSERT INTO routine_run_items VALUES
        ('rr1', 'run1', 1, 'x1', NULL, 'routine', 0);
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
    String order = 'rowid',
  }) async {
    final select = columns == null ? '*' : columns.join(', ');
    final rows = await db
        .customSelect('SELECT $select FROM $table ORDER BY $order')
        .get();
    return [for (final r in rows) Map.of(r.data)];
  }

  AppDatabase openV4(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v4Schema);
        db.userVersion = 4;
        seed(db);
        if (before != null) {
          for (final t in tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v4 database migrates with every row intact (no set is '
      'rewritten, TIME-2)', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV4(seedV4, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 6); // and on to v6 (Y6)
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      // The rebuilt sets table gets new rowids: compare it by id.
      expect(
        await dump(
          db,
          t,
          columns: columns,
          order: t == 'sets' ? 'id' : 'rowid',
        ),
        before[t],
        reason: t,
      );
    }
    expect(await dump(db, 'sets', columns: ['duration_seconds']), [
      for (var i = 0; i < 4; i++) {'duration_seconds': null},
    ]);
  });

  test('Use weight follows the old type; no exercise has a time goal '
      '(TIME-2)', () async {
    final db = openV4(seedV4);
    addTearDown(db.close);
    expect(
      await dump(
        db,
        'exercises',
        columns: ['id', 'type', 'use_weight', 'time_goal_seconds'],
      ),
      [
        {
          'id': 'x1',
          'type': 'repsWeight',
          'use_weight': 1,
          'time_goal_seconds': null,
        },
        {
          'id': 'x2',
          'type': 'repsOnly',
          'use_weight': 0,
          'time_goal_seconds': null,
        },
        {
          'id': 'x3',
          'type': 'repsOnly',
          'use_weight': 0,
          'time_goal_seconds': null,
        },
        {
          'id': 'x4',
          'type': 'cardio',
          'use_weight': 0,
          'time_goal_seconds': null,
        },
      ],
    );
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 12, 1, 11)));
    final bench = (await r.exercises.byId('x1'))!;
    final pull = (await r.exercises.byId('x2'))!;
    expect((bench.useWeight, bench.isTimed), (true, false));
    expect((pull.useWeight, pull.isTimed), (false, false));
    final e1 = (await r.entries.byId('e1'))!;
    expect(e1.setData, const [
      SetData(reps: 8, weightKg: 39.916128),
      SetData(reps: 6, weightKg: 0),
    ]);
  });

  test('a set holds reps or a time, never both or neither', () async {
    final db = openV4(seedV4);
    addTearDown(db.close);
    Future<void> insert(String id, String reps, String seconds) =>
        db.customStatement(
          "INSERT INTO sets VALUES ('$id', 'e2', ${id.hashCode % 1000 + 10}, "
          '$reps, NULL, $seconds)',
        );
    await insert('t1', 'NULL', '45');
    await insert('t2', '8', 'NULL');
    for (final (reps, seconds) in [
      ('NULL', 'NULL'),
      ('8', '45'),
      ('0', 'NULL'),
      ('NULL', '0'),
    ]) {
      await expectLater(
        insert('bad$reps$seconds', reps, seconds),
        throwsA(isA<SqliteException>()),
        reason: '$reps, $seconds',
      );
    }
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET time_goal_seconds = 3600 WHERE id = 'x1'",
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting an entry still deletes its sets (the rebuilt foreign '
      'key)', () async {
    final db = openV4(seedV4);
    addTearDown(db.close);
    await db.customStatement('PRAGMA foreign_keys = ON');
    await db.customStatement("DELETE FROM entries WHERE id = 'e1'");
    expect(await dump(db, 'sets', columns: ['id'], order: 'id'), [
      {'id': 's3'},
      {'id': 's4'},
    ]);
  });

  test('a fresh v5 database and one migrated from v4 have the same '
      'structure', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    final migrated = openV4((_) {});
    addTearDown(fresh.close);
    addTearDown(migrated.close);
    expect(
      await schemaStructure(migrated, tables),
      await schemaStructure(fresh, tables),
    );
  });

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v5');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v4.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v4Schema);
    seed.userVersion = 4;
    seedV4(seed);
    seed.close();

    var db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    final rows = await db.customSelect('SELECT COUNT(*) AS n FROM sets').get();
    expect(rows.single.data['n'], 4);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 6); // and on to v6 (Y6)
    await db.close();
  });
}
