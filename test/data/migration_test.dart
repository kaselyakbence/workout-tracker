import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_backup_repository.dart';
import 'package:workoutlog/data/repositories/drift_entry_repository.dart';
import 'package:workoutlog/data/repositories/drift_exercise_repository.dart';
import 'package:workoutlog/data/repositories/drift_routine_repository.dart';
import 'package:workoutlog/data/repositories/drift_run_repository.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

import '../helpers/fake_clock.dart';

/// Schema v1 to v2 (DATA_MODEL.md, "Migrations"; DATA_MODEL_V2 section 8).
/// The v1 database is built from `test/fixtures/schema_v1.sql`, the exact
/// schema the shipped sprint 1 app creates, then opened by the current app,
/// which migrates it.
void main() {
  final v1Schema = File('test/fixtures/schema_v1.sql').readAsStringSync();

  const v1Tables = [
    'categories',
    'exercises',
    'entries',
    'sets',
    'body_measurements',
    'body_measurement_values',
    'settings',
  ];
  const v2Tables = [
    'cardio_intervals',
    'routines',
    'routine_items',
    'routine_runs',
    'routine_run_items',
  ];

  /// Sample v1 data covering every table and the awkward cases (hidden
  /// items, a draft, reps-only, null weights, bodyweight 0, extras).
  void seedV1(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES
        ('c1', 'Chest', 'chest', 0, 1000),
        ('c2', 'Forearm', 'forearm', 1, 1001);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1002),
        ('x2', 'Pull Up', 'pull up', 'repsOnly', NULL, 0, 1003),
        ('x3', 'Wrist Curl', 'wrist curl', 'repsWeight', 'c2', 1, 1004);
      INSERT INTO entries VALUES
        ('e1', 'x1', 'finished', 1760000000000, 120, 'Felt strong', 1760000000000, 1760000600000),
        ('e2', 'x2', 'finished', 1760100000000, 120, NULL, 1760100000000, 1760100000000),
        ('e3', 'x1', 'draft', 1760200000000, 60, NULL, 1760200000000, NULL);
      INSERT INTO sets VALUES
        ('s1', 'e1', 1, 8, 39.916128),
        ('s2', 'e1', 2, 6, 0),
        ('s3', 'e2', 1, 12, NULL),
        ('s4', 'e3', 1, 5, 100);
      INSERT INTO body_measurements VALUES
        ('b1', 1759000000000, 120, 64.2, 13, 'morning');
      INSERT INTO body_measurement_values VALUES
        ('v1', 'b1', 'waist_cm', NULL, NULL, 80),
        ('v2', 'b1', 'custom', 'Neck', 'cm', 38.5);
      INSERT INTO settings VALUES ('weightUnit', 'lb'), ('restSeconds', '120');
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

  /// Opens the current app on a fresh v1 database; [before] receives each
  /// v1 table's rows as they were before the migration.
  AppDatabase openV1(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        db.execute(v1Schema);
        db.userVersion = 1;
        seed(db);
        if (before != null) {
          for (final t in v1Tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v1 database migrates with every row intact', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV1(seedV1, before: before);
    addTearDown(db.close);

    // Opening runs the migration.
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 2);

    for (final t in v1Tables) {
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }

    // New exercise columns are NULL, so every exercise behaves as in v1.
    final extras = await dump(
      db,
      'exercises',
      columns: ['rest_seconds', 'weight_unit', 'cardio_metrics'],
    );
    expect(extras, hasLength(3));
    for (final e in extras) {
      expect(e.values, everyElement(isNull));
    }

    for (final t in v2Tables) {
      expect(await dump(db, t), isEmpty, reason: t);
    }

    final fk = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(fk, isEmpty);
  });

  test('after the migration the draft index and the type trigger still '
      'hold', () async {
    final db = openV1(seedV1);
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    // DRAFT-1: a second draft for Bench Press is refused.
    await expectLater(
      db.customStatement(
        "INSERT INTO entries VALUES ('e9', 'x1', 'draft', 1, 0, NULL, 1, NULL)",
      ),
      throwsA(isA<SqliteException>()),
    );
    // EX-3: the type can't change.
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET type = 'cardio' WHERE id = 'x1'",
      ),
      throwsA(isA<SqliteException>()),
    );
    // v2's rest-time CHECK works on the migrated table.
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET rest_seconds = 5 WHERE id = 'x1'",
      ),
      throwsA(isA<SqliteException>()),
    );
    await db.customStatement(
      "UPDATE exercises SET rest_seconds = 120, weight_unit = 'kg' "
      "WHERE id = 'x1'",
    );
  });

  test(
    'a fresh v2 database and a migrated one have the same structure',
    () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      final migrated = openV1((_) {});
      addTearDown(fresh.close);
      addTearDown(migrated.close);

      Future<Map<String, Object?>> structure(AppDatabase db) async {
        Future<List<Map<String, Object?>>> q(String sql) async => [
          for (final r in await db.customSelect(sql).get()) Map.of(r.data),
        ];
        final objects = await q(
          'SELECT type, name, tbl_name FROM sqlite_master '
          "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
        );
        final out = <String, Object?>{'objects': objects};
        for (final t in [...v1Tables, ...v2Tables]) {
          out['$t.columns'] = await q("PRAGMA table_info('$t')");
          out['$t.fks'] = await q("PRAGMA foreign_key_list('$t')");
          // Creation order differs between fresh and migrated; compare by name.
          final indexes = await q("PRAGMA index_list('$t')")
            ..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'))
            ..forEach((i) => i.remove('seq'));
          out['$t.indexes'] = indexes;
          for (final i in indexes) {
            out['$t.${i['name']}'] = await q(
              "PRAGMA index_info('${i['name']}')",
            );
          }
        }
        return out;
      }

      expect(await structure(migrated), await structure(fresh));
    },
  );

  test(
    'a database the size of five years of training migrates quickly',
    () async {
      final db = openV1((d) {
        d.execute(
          "INSERT INTO exercises VALUES ('x1', 'Bench', 'bench', 'repsWeight', "
          'NULL, 0, 1)',
        );
        final entry = d.prepare(
          "INSERT INTO entries VALUES (?, 'x1', 'finished', ?, 60, NULL, ?, ?)",
        );
        final set = d.prepare('INSERT INTO sets VALUES (?, ?, ?, 8, 40)');
        d.execute('BEGIN');
        for (var i = 0; i < 3000; i++) {
          entry.execute(['e$i', i * 1000, i * 1000, i * 1000]);
          for (var k = 1; k <= 4; k++) {
            set.execute(['s$i-$k', 'e$i', k]);
          }
        }
        d.execute('COMMIT');
        entry.close();
        set.close();
      });
      addTearDown(db.close);
      final watch = Stopwatch()..start();
      await db.customSelect('SELECT 1').get(); // opens and migrates
      watch.stop();
      expect(watch.elapsedMilliseconds, lessThan(2000));
      final sets = await db
          .customSelect('SELECT COUNT(*) AS n FROM sets')
          .get();
      expect(sets.single.data['n'], 12000);
    },
  );

  test('a migrated file database reopens without migrating again', () async {
    final dir = await Directory.systemTemp.createTemp('migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v1.sqlite');
    final seed = raw.sqlite3.open(file.path);
    seed.execute(v1Schema);
    seed.userVersion = 1;
    seedV1(seed);
    seed.close();

    var db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    final rows = await db.customSelect('SELECT COUNT(*) AS n FROM sets').get();
    expect(rows.single.data['n'], 4);
    await db.close();
  });

  // Review 2: the sprint 2 features work on migrated data, not only on a
  // fresh v2 database.
  test('on a migrated v1 database the sprint 2 features work', () async {
    final db = openV1(seedV1);
    addTearDown(db.close);
    final clock = FakeClock(DateTime.utc(2025, 10, 12, 17));
    final exercises = DriftExerciseRepository(db, clock);
    final routines = DriftRoutineRepository(db, clock);
    final runs = DriftRunRepository(db);

    await exercises.setWeightUnit('x1', WeightUnit.kg);
    await exercises.setRestSeconds('x1', 150);
    final bench = (await exercises.byId('x1'))!;
    expect((bench.weightUnit, bench.restSeconds), (WeightUnit.kg, 150));

    // A routine over migrated exercises, hidden x3 included, and a run.
    final routine = await routines.create(
      name: 'Old data day',
      exerciseIds: ['x1', 'x2', 'x3'],
    );
    final run = await runs.start(
      routine.id,
      at: const ZonedInstant(1760300000000, 120),
    );
    expect([for (final i in run.items) i.exerciseId], ['x1', 'x2']);
    // The migrated draft of x1 shows as "in progress".
    final active = (await runs.active())!;
    expect(active.draftSets, {'x1': 1});
    expect(active.done, isEmpty);

    // A backup of the migrated data is version 2 and holds the routine.
    final entries = DriftEntryRepository(db, clock);
    expect(await entries.lastFinishedSets('x1'), hasLength(2));
    final data = await DriftBackupRepository(db).exportData(
      settings: const AppSettings(),
      exportedAt: const ZonedInstant(0, 0),
    );
    final text = BackupCodec.encode(
      data,
      createdAtOffsetMinutes: 0,
      appName: 'Workout Tracker',
      appVersion: '0.1.0',
    );
    // (The fixture's short ids are not UUIDs, so the file is not decoded
    // here; the v2 round trip is in backup_v2_repository_test.)
    expect(text, contains('"schemaVersion": 2'));
    final back = data;
    expect(back.routines.single.name, 'Old data day');
    expect(
      back.exercises.firstWhere((e) => e.id == 'x1').weightUnit,
      WeightUnit.kg,
    );
  });
}
