import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/cardio_intervals.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;

/// Schema v5 to v6 (sprint 8, phase Y6; DATA_MODEL.md, "v5 to v6"): a
/// custom cardio field's scope and the interval tables (INT-1, INT-6,
/// INT-12). The v5 database is built from `test/fixtures/schema_v5.sql`,
/// the exact schema the shipped v5 app creates, then opened by the current
/// app.
void main() {
  final v5Schema = File('test/fixtures/schema_v5.sql').readAsStringSync();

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

  /// Every table that holds data, with the Stairmaster's old session
  /// (Level per interval, Calories and a custom Floors) and a draft.
  void seedV5(raw.Database db) {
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
        ('f1', 'x4', 'preset', 'level', NULL, NULL, NULL, NULL, 1, 0),
        ('f2', 'x4', 'preset', 'calories', NULL, NULL, NULL, NULL, 2, 0),
        ('f3', 'x4', 'custom', NULL, 'Floors', 'floors', 'floors', 1, 3, 0);
      INSERT INTO cardio_values VALUES
        ('e3', 'f1', 8), ('e3', 'f2', 280), ('e3', 'f3', 52), ('e4', 'f1', 6);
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
  }) async {
    final select = columns == null ? '*' : columns.join(', ');
    final rows = await db
        .customSelect('SELECT $select FROM $table ORDER BY rowid')
        .get();
    return [for (final r in rows) Map.of(r.data)];
  }

  AppDatabase openV5(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v5Schema);
        db.userVersion = 5;
        seed(db);
        if (before != null) {
          for (final t in tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v5 database migrates with every row intact (INT-12: nothing is '
      'rewritten)', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV5(seedV5, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 7); // and on to v7 (Y7)
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
    expect(await dump(db, 'cardio_session_intervals'), isEmpty);
    expect(await dump(db, 'cardio_interval_values'), isEmpty);
  });

  test('custom fields count per interval; presets have no stored scope '
      '(INT-6)', () async {
    final db = openV5(seedV5);
    addTearDown(db.close);
    expect(await dump(db, 'cardio_fields', columns: ['id', 'scope']), [
      {'id': 'f1', 'scope': null},
      {'id': 'f2', 'scope': null},
      {'id': 'f3', 'scope': 'interval'},
    ]);
  });

  test('an old session reads as one interval with its values '
      '(INT-12)', () async {
    final db = openV5(seedV5);
    addTearDown(db.close);
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 12, 1, 11)));
    final e3 = (await r.entries.byId('e3'))!;
    final data = e3.cardio!;
    expect(data.intervals, isEmpty);
    expect(data.durationSeconds, 1500);
    // Floors was per interval (the migrated default), Calories per session.
    expect(CardioSummary.intervalsOf(data, e3.cardioFields), const [
      CardioInterval(durationSeconds: 1500, values: {'f1': 8, 'f3': 52}),
    ]);
    expect(CardioSummary.sessionValuesOf(data, e3.cardioFields), {'f2': 280});
    expect(CardioSummary.values(data, e3.cardioFields), {
      'f1': 8,
      'f2': 280,
      'f3': 52,
    });
    // The draft keeps its values and stays a draft (INT-10).
    final draft = (await r.entries.draftFor('x4'))!;
    expect(
      draft.cardio,
      const CardioData(durationSeconds: 600, values: {'f1': 6}),
    );
  });

  test('intervals are checked and cascade with their session', () async {
    final db = openV5(seedV5);
    addTearDown(db.close);
    await db.customStatement('PRAGMA foreign_keys = ON');
    await db.customStatement(
      "INSERT INTO cardio_session_intervals VALUES ('i1', 'e3', 1, 60)",
    );
    await db.customStatement(
      "INSERT INTO cardio_interval_values VALUES ('i1', 'f1', 6)",
    );
    await expectLater(
      db.customStatement(
        "INSERT INTO cardio_session_intervals VALUES ('i2', 'e3', 2, 0)",
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement(
        "INSERT INTO cardio_session_intervals VALUES ('i3', 'e3', 1, 30)",
      ),
      throwsA(isA<SqliteException>()),
    );
    await db.customStatement("DELETE FROM entries WHERE id = 'e3'");
    expect(await dump(db, 'cardio_session_intervals'), isEmpty);
    expect(await dump(db, 'cardio_interval_values'), isEmpty);
  });

  test('a fresh v6 database and one migrated from v5 have the same '
      'structure', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    final migrated = openV5((_) {});
    addTearDown(fresh.close);
    addTearDown(migrated.close);
    const all = [
      ...tables,
      'cardio_session_intervals',
      'cardio_interval_values',
    ];
    expect(
      await schemaStructure(migrated, all),
      await schemaStructure(fresh, all),
    );
  });

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v5.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v5Schema);
    seed.userVersion = 5;
    seedV5(seed);
    seed.close();

    var db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    final rows = await db
        .customSelect('SELECT COUNT(*) AS n FROM cardio_values')
        .get();
    expect(rows.single.data['n'], 4);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 7); // and on to v7 (Y7)
    await db.close();
  });
}
