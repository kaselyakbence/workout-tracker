import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_cardio_field_repository.dart';
import 'package:workoutlog/data/repositories/drift_entry_repository.dart';
import 'package:workoutlog/data/repositories/drift_exercise_repository.dart';
import 'package:workoutlog/data/repositories/drift_routine_completion_repository.dart';
import 'package:workoutlog/data/repositories/drift_run_repository.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/schema_structure.dart';
import '../helpers/test_db.dart' show TestRepos;
import 'backup_repository_test.dart' show exportText, planFor;

/// Schema v2 to v3 (DATA_MODEL.md, "v2 to v3"; DATA_MODEL_V3 section 9).
/// The v2 database is built from `test/fixtures/schema_v2.sql`, the exact
/// schema the shipped sprint 2 app creates, then opened by the current app,
/// which migrates it.
void main() {
  final v2Schema = File('test/fixtures/schema_v2.sql').readAsStringSync();

  const v2Tables = [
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
  ];
  const v3Tables = ['cardio_fields', 'cardio_values', 'routine_completions'];

  /// Sample v2 data covering every table that holds data and the awkward
  /// cases: hidden items, a draft, reps-only, bodyweight 0, own rest time
  /// and unit, extras, an active run with a swap, a skip and an added item.
  void seedV2(raw.Database db) {
    db.execute('''
      INSERT INTO categories VALUES
        ('c1', 'Chest', 'chest', 0, 1000),
        ('c2', 'Forearm', 'forearm', 1, 1001);
      INSERT INTO exercises VALUES
        ('x1', 'Bench Press', 'bench press', 'repsWeight', 'c1', 0, 1002, 150, 'lb', NULL),
        ('x2', 'Pull Up', 'pull up', 'repsOnly', NULL, 0, 1003, NULL, NULL, NULL),
        ('x3', 'Wrist Curl', 'wrist curl', 'repsWeight', 'c2', 1, 1004, NULL, 'kg', NULL),
        ('x4', 'Incline Press', 'incline press', 'repsWeight', 'c1', 0, 1005, 90, NULL, NULL);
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
      INSERT INTO settings VALUES
        ('weightUnit', 'lb'), ('restSeconds', '120'),
        ('distanceUnit', 'mi'), ('autoStartRestTimer', 'false');
      INSERT INTO routines VALUES
        ('r1', 'Push day', 'push day', 1006),
        ('r2', 'Pull day', 'pull day', 1007);
      INSERT INTO routine_items VALUES
        ('ri1', 'r1', 1, 'x1'), ('ri2', 'r1', 2, 'x3'), ('ri3', 'r2', 1, 'x2');
      INSERT INTO routine_runs VALUES ('run1', 'r1', 1760190000000, 60);
      INSERT INTO routine_run_items VALUES
        ('rr1', 'run1', 1, 'x4', 'x1', 'routine', 0),
        ('rr2', 'run1', 2, 'x3', NULL, 'routine', 1),
        ('rr3', 'run1', 3, 'x2', NULL, 'added', 0);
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

  void createV2(raw.Database db) {
    db.execute(v2Schema);
    db.userVersion = 2;
  }

  /// Opens the current app on a fresh v2 database; [before] receives each
  /// v2 table's rows as they were before the migration.
  AppDatabase openV2(
    void Function(raw.Database db) seed, {
    Map<String, List<Map<String, Object?>>>? before,
  }) => AppDatabase(
    NativeDatabase.memory(
      setup: (db) {
        createV2(db);
        seed(db);
        if (before != null) {
          for (final t in v2Tables) {
            before[t] = dumpRaw(db, t);
          }
        }
      },
    ),
  );

  test('a v2 database migrates with every row intact', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV2(seedV2, before: before);
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 6); // and on to v6 (sprint 8)

    for (final t in v2Tables) {
      expect(before[t], isNotEmpty, reason: 'the seed covers $t');
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
    final durations = await dump(db, 'entries', columns: ['duration_seconds']);
    expect(durations, hasLength(3));
    expect(durations.map((d) => d['duration_seconds']), everyElement(isNull));
    for (final t in v3Tables) {
      expect(await dump(db, t), isEmpty, reason: t);
    }
    final dropped = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name IN ('cardio_intervals', 'cardio_intervals_entry')",
        )
        .get();
    expect(dropped, isEmpty);
    // The deprecated column stays, unused.
    final metrics = await dump(db, 'exercises', columns: ['cardio_metrics']);
    expect(metrics.map((m) => m['cardio_metrics']), everyElement(isNull));

    final fk = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(fk, isEmpty);
  });

  test('after the migration the old rules and the new CHECK hold', () async {
    final db = openV2(seedV2);
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    final throwsSqlite = throwsA(isA<SqliteException>());
    // DRAFT-1: a second draft for Bench Press is refused.
    await expectLater(
      db.customStatement(
        'INSERT INTO entries (id, exercise_id, status, performed_at, '
        'utc_offset_minutes, created_at) '
        "VALUES ('e9', 'x1', 'draft', 1, 0, 1)",
      ),
      throwsSqlite,
    );
    // EX-3: the type can't change.
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET type = 'cardio' WHERE id = 'x1'",
      ),
      throwsSqlite,
    );
    // v2's rest-time CHECK.
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET rest_seconds = 5 WHERE id = 'x1'",
      ),
      throwsSqlite,
    );
    // v3's duration CHECK, added by ALTER TABLE.
    await expectLater(
      db.customStatement(
        "UPDATE entries SET duration_seconds = 0 WHERE id = 'e1'",
      ),
      throwsSqlite,
    );
    await db.customStatement(
      "UPDATE entries SET duration_seconds = 1 WHERE id = 'e1'",
    );
  });

  test(
    'a fresh v3 database and one migrated from v2 have the same structure',
    () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      final migrated = openV2((_) {});
      addTearDown(fresh.close);
      addTearDown(migrated.close);
      const tables = [...v2Tables, ...v3Tables];
      expect(
        await schemaStructure(migrated, tables),
        await schemaStructure(fresh, tables),
      );
    },
  );

  test('a non-empty cardio_intervals stops the migration and nothing '
      'changes', () async {
    final dir = await Directory.systemTemp.createTemp('migration_v3');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v2.sqlite');
    final seed = raw.sqlite3.open(file.path);
    createV2(seed);
    seedV2(seed);
    seed.execute(
      "INSERT INTO entries VALUES ('e8', 'x2', 'finished', 1, 0, NULL, 1, 1);"
      "INSERT INTO cardio_intervals VALUES ('i1', 'e8', 1, 600, NULL, NULL, "
      'NULL, 6, NULL, NULL);',
    );
    final schemaBefore = seed
        .select('SELECT sql FROM sqlite_master ORDER BY name')
        .map((r) => r['sql'])
        .toList();
    seed.close();

    final db = AppDatabase(NativeDatabase(file));
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(isA<CardioIntervalsNotEmptyException>()),
    );
    await db.close();

    final after = raw.sqlite3.open(file.path);
    addTearDown(after.close);
    expect(after.userVersion, 2);
    expect(after.select('SELECT * FROM cardio_intervals'), hasLength(1));
    expect(
      after
          .select('SELECT sql FROM sqlite_master ORDER BY name')
          .map((r) => r['sql'])
          .toList(),
      schemaBefore,
    );
  });

  test(
    'a database the size of five years of training migrates quickly',
    () async {
      final db = openV2((d) {
        d.execute(
          "INSERT INTO exercises VALUES ('x1', 'Bench', 'bench', 'repsWeight', "
          'NULL, 0, 1, NULL, NULL, NULL)',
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
    final dir = await Directory.systemTemp.createTemp('migration_v3');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v2.sqlite');
    final seed = raw.sqlite3.open(file.path);
    createV2(seed);
    seedV2(seed);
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

  test('on a migrated v2 database the sprint 3 storage works', () async {
    final db = openV2(seedV2);
    addTearDown(db.close);
    final clock = FakeClock(DateTime.utc(2025, 10, 12, 17));
    final exercises = DriftExerciseRepository(db, clock);
    final entries = DriftEntryRepository(db, clock);
    final fields = DriftCardioFieldRepository(db);
    final completions = DriftRoutineCompletionRepository(db);
    final runs = DriftRunRepository(db);

    // The migrated run and draft still read as before.
    final active = (await runs.active())!;
    expect(active.routineName, 'Push day');
    expect(
      [for (final i in active.run.items) i.exerciseId],
      ['x4', 'x3', 'x2'],
    );
    expect(active.run.items.first.originalExerciseId, 'x1');
    expect(active.draftSets, isEmpty, reason: 'x1 was swapped out');
    expect((await entries.draftFor('x1'))!.setData, hasLength(1));

    // A cardio activity, a session and a completion on old data.
    final stairs = await exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [CardioFieldSpec.preset(CardioPreset.level)],
    );
    final level = (await fields.fields(stairs.id)).single;
    final draft = await entries.saveCardioDraft(
      exerciseId: stairs.id,
      data: CardioData(durationSeconds: 1500, values: {level.id: 8}),
      performedAt: const ZonedInstant(1760300000000, 120),
    );
    await entries.finishDraft(draft.entry.id);
    expect(
      await entries.lastFinishedCardio(stairs.id),
      CardioData(durationSeconds: 1500, values: {level.id: 8}),
    );
    await completions.add(
      routineId: 'r1',
      routineName: 'Push day',
      startedAtMillis: 1760190000000,
      finishedAt: const ZonedInstant(1760200000000, 60),
    );
    expect(
      (await completions.latestContaining(1760195000000))!.routineId,
      'r1',
    );
    final fk = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(fk, isEmpty);
  });

  // A sprint 2 cardio exercise as only a hand-made v2 backup could create
  // it (D45): a category, `cardio_metrics`, and a finished entry with no
  // sets (sprint 2 stored cardio in intervals, none here).
  const legacyCategory = '11111111-1111-4111-8111-111111111111';
  const legacyExercise = '22222222-2222-4222-8222-222222222222';
  const legacyEntry = '33333333-3333-4333-8333-333333333333';
  void seedLegacyCardio(raw.Database d) => d.execute('''
    INSERT INTO categories VALUES
      ('$legacyCategory', 'Cardio', 'cardio', 0, 1000);
    INSERT INTO exercises VALUES
      ('$legacyExercise', 'Stairmaster', 'stairmaster', 'cardio',
       '$legacyCategory', 0, 1001, NULL, NULL, '["level","calories"]');
    INSERT INTO entries VALUES
      ('$legacyEntry', '$legacyExercise', 'finished', 1760000000000, 120,
       'old', 1760000000000, 1760000600000);
  ''');

  test('legacy cardio: a v2 cardio exercise (category, cardio_metrics) and '
      'its finished entry with no sets migrate intact', () async {
    final before = <String, List<Map<String, Object?>>>{};
    final db = openV2(seedLegacyCardio, before: before);
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get(); // opens and migrates

    for (final t in ['categories', 'exercises', 'entries']) {
      final columns = before[t]!.first.keys.toList();
      expect(await dump(db, t, columns: columns), before[t], reason: t);
    }
    // The deprecated column keeps its legacy value; nothing clears it.
    final metrics = await dump(db, 'exercises', columns: ['cardio_metrics']);
    expect(metrics.single['cardio_metrics'], '["level","calories"]');
    expect(await dump(db, 'sets'), isEmpty);
    expect(await dump(db, 'cardio_fields'), isEmpty);
    expect(await dump(db, 'cardio_values'), isEmpty);
    final duration = await dump(db, 'entries', columns: ['duration_seconds']);
    expect(duration.single['duration_seconds'], isNull);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  // KNOWN GAP (reported, lib not changed here): the app exports a legacy
  // cardio row as it is (category kept, `"sets": []`, no duration), and
  // the same app refuses that file on import. The assertions pin the
  // current behaviour; when the gap is fixed this test must change.
  test('legacy cardio: the app exports it but refuses its own file '
      '(current behaviour, known gap)', () async {
    final db = openV2(seedLegacyCardio);
    addTearDown(db.close);
    final r = TestRepos.over(db, FakeClock(DateTime.utc(2026, 10, 12, 17)));

    final text = await exportText(r);
    final json = jsonDecode(text) as Map<String, Object?>;
    final exercise = (json['exercises']! as List).single as Map;
    expect(
      (exercise['type'], exercise['categoryId']),
      ('cardio', legacyCategory),
    );
    expect(exercise['cardioFields'], isEmpty);
    final entry = (json['entries']! as List).single as Map;
    expect(entry['sets'], isEmpty);
    expect(entry.containsKey('durationSeconds'), isFalse);

    expect(
      () => BackupCodec.decode(text),
      throwsA(
        isA<InvalidBackupException>().having((e) => e.problems, 'problems', [
          'exercises[0].categoryId: must be null for a cardio activity',
          'entries[0].sets: must be absent for a cardio activity',
          'entries[0].durationSeconds: must be a whole number from 1 to 86400',
          'entries[0].values: must be a list',
        ]),
      ),
    );
    // So an import into an empty app fails the same way, writing nothing.
    final target = TestRepos();
    await expectLater(
      planFor(target, text),
      throwsA(isA<InvalidBackupException>()),
    );
  });
}
