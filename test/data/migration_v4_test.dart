import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/data/database/app_database.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;

/// Schema v3 to v4 (sprint 8, phase Y2; DATA_MODEL.md, "v3 to v4"; Q85,
/// Q90 (a)). The v3 database is built from `test/fixtures/schema_v3.sql`,
/// the exact schema the shipped v3 app creates, then opened by the current
/// app, which migrates it.
void main() {
  final v3Schema = File('test/fixtures/schema_v3.sql').readAsStringSync();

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

  /// Every table that holds data, with the awkward cases: own rest times
  /// at both ends of the old range and none, a draft, a cardio session
  /// with a value, an active run and a completion.
  void seedV3(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES ('c1', 'Chest', 'chest', 0, 1000);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1001, 150, 'lb', NULL),
        ('x2', 'Pull Up', 'pull up', 'repsOnly', NULL, 0, 1002, NULL, NULL, NULL),
        ('x3', 'Row', 'row', 'repsWeight', NULL, 1, 1003, 15, NULL, NULL),
        ('x4', 'Curl', 'curl', 'repsWeight', NULL, 0, 1004, 600, 'kg', NULL),
        ('x5', 'Treadmill', 'treadmill', 'cardio', NULL, 0, 1005, NULL, NULL, NULL);
      INSERT INTO entries VALUES
        ('e1', 'x1', 'finished', 1760000000000, 120, 'Felt strong', 1760000000000, 1760000600000, NULL),
        ('e2', 'x2', 'draft', 1760100000000, 60, NULL, 1760100000000, NULL, NULL),
        ('e3', 'x5', 'finished', 1760200000000, 60, NULL, 1760200000000, 1760201800000, 1800);
      INSERT INTO sets VALUES
        ('s1', 'e1', 1, 8, 39.916128),
        ('s2', 'e2', 1, 12, NULL);
      INSERT INTO cardio_fields VALUES
        ('f1', 'x5', 'preset', 'speed', NULL, NULL, NULL, NULL, 1, 0);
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
        ('k1', 'r1', 'Push day', 1759990000000, 1760000700000, 120);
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

  AppDatabase openV3(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v3Schema);
        db.userVersion = 3;
        seed(db);
        if (before != null) {
          for (final t in tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v3 database migrates with every row intact', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV3(seedV3, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 8); // and on to v8 (Z1)
    for (final t in tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
  });

  test('the new columns: past routine sessions linked, rest times '
      'copied', () async {
    final db = openV3(seedV3);
    addTearDown(db.close);
    // e1 (Bench Press, in Push day) finished inside completion k1's
    // window: linked to it. The draft and the Treadmill session are not.
    expect(await dump(db, 'entries', columns: ['id', 'run_id']), [
      {'id': 'e1', 'run_id': 'k1'},
      {'id': 'e2', 'run_id': null},
      {'id': 'e3', 'run_id': null},
    ]);
    expect(await dump(db, 'routine_completions', columns: ['run_id']), [
      {'run_id': 'k1'},
    ]);
    expect(await dump(db, 'exercises', columns: ['id', 'rest_seconds_v4']), [
      {'id': 'x1', 'rest_seconds_v4': 150},
      {'id': 'x2', 'rest_seconds_v4': null},
      {'id': 'x3', 'rest_seconds_v4': 15},
      {'id': 'x4', 'rest_seconds_v4': 600},
      {'id': 'x5', 'rest_seconds_v4': null},
    ]);
  });

  test(
    'the new rest column allows 0 to 3599; the old CHECK still holds',
    () async {
      final db = openV3(seedV3);
      addTearDown(db.close);
      for (final ok in [0, 7, 3599]) {
        await db.customStatement(
          "UPDATE exercises SET rest_seconds_v4 = $ok WHERE id = 'x1'",
        );
      }
      for (final no in [-1, 3600]) {
        await expectLater(
          db.customStatement(
            "UPDATE exercises SET rest_seconds_v4 = $no WHERE id = 'x1'",
          ),
          throwsA(isA<SqliteException>()),
          reason: '$no',
        );
      }
      await expectLater(
        db.customStatement(
          "UPDATE exercises SET rest_seconds = 5 WHERE id = 'x1'",
        ),
        throwsA(isA<SqliteException>()),
      );
    },
  );

  test("the owner's 30 Nov workout (N58), saved before the update: the "
      'migration links it and Home shows the whole workout', () async {
    // Mon 30 Nov 2026, UTC+1: the run from 14:00, six sessions finished
    // 14:17 to 15:07, Incline walking written and saved at 19:28, the run
    // finished at 19:30.
    int t(int h, int m) =>
        DateTime.utc(2026, 11, 30, h - 1, m).millisecondsSinceEpoch;
    final db = openV3((raw) {
      final b = StringBuffer()
        ..write("INSERT INTO routines VALUES ('pull', 'Pull', 'pull', 1);")
        ..write(
          "INSERT INTO exercises VALUES ('walk', 'Incline walking', "
          "'incline walking', 'cardio', NULL, 0, 1, NULL, NULL, NULL), "
          "('other', 'Face Pull', 'face pull', 'repsWeight', NULL, 0, 1, "
          'NULL, NULL, NULL);',
        );
      for (var k = 0; k < 6; k++) {
        b.write(
          "INSERT INTO exercises VALUES ('x$k', 'E$k', 'e$k', 'repsWeight', "
          'NULL, 0, 1, NULL, NULL, NULL);'
          "INSERT INTO routine_items VALUES ('i$k', 'pull', $k, 'x$k');"
          "INSERT INTO entries VALUES ('e$k', 'x$k', 'finished', "
          '${t(14, 8 + 10 * k)}, 60, NULL, ${t(14, 8 + 10 * k)}, '
          '${t(14, 17 + 10 * k)}, NULL);',
        );
        for (var s = 1; s <= 4; s++) {
          b.write("INSERT INTO sets VALUES ('s$k$s', 'e$k', $s, 10, 20);");
        }
      }
      b.write(
        "INSERT INTO routine_items VALUES ('i6', 'pull', 6, 'walk');"
        "INSERT INTO entries VALUES ('w', 'walk', 'finished', ${t(19, 28)}, "
        '60, NULL, ${t(19, 28)}, ${t(19, 28)}, 1200);'
        // A session outside the routine: not linked.
        "INSERT INTO entries VALUES ('f', 'other', 'finished', ${t(14, 30)}, "
        '60, NULL, ${t(14, 30)}, ${t(14, 35)}, NULL);'
        "INSERT INTO sets VALUES ('sf', 'f', 1, 10, 20);"
        "INSERT INTO routine_completions VALUES ('c', 'pull', 'Pull', "
        '${t(14, 0)}, ${t(19, 30)}, 60);',
      );
      raw.execute(b.toString());
    });
    addTearDown(db.close);
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 12, 1, 11)));
    final workout = await r.entries.watchLatestWorkout().first;
    // The 7 Pull sessions by the link, and Face Pull (14:30) by time, as
    // before.
    expect(
      {for (final e in workout.sessions) e.entry.id: e.entry.runId},
      {for (var k = 0; k < 6; k++) 'e$k': 'c', 'w': 'c', 'f': null},
    );
    // The link decides, so Face Pull stands apart though it was finished
    // during the run (RATE-12, Q100).
    final block = workout.runs.single;
    expect(block.run?.routineName, 'Pull');
    expect(block.sessions, hasLength(7));
    expect([for (final e in workout.loose) e.entry.id], ['f']);
  });

  test('a fresh v4 database and one migrated from v3 have the same '
      'structure', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    final migrated = openV3((_) {});
    addTearDown(fresh.close);
    addTearDown(migrated.close);
    expect(
      await schemaStructure(migrated, tables),
      await schemaStructure(fresh, tables),
    );
  });

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v4');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v3.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v3Schema);
    seed.userVersion = 3;
    seedV3(seed);
    seed.close();

    var db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    final rows = await db.customSelect('SELECT COUNT(*) AS n FROM sets').get();
    expect(rows.single.data['n'], 2);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 8); // and on to v8 (Z1)
    await db.close();
  });
}
