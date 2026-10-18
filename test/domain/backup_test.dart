import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/backup/iso_time.dart';
import 'package:workoutlog/domain/models/models.dart';

String fixture() => File('test/fixtures/backup_v1.json').readAsStringSync();

/// The fixture as a mutable JSON map, for building broken variants.
Map<String, Object?> fixtureJson() =>
    jsonDecode(fixture()) as Map<String, Object?>;

String encode(BackupData d) => BackupCodec.encode(
  d,
  createdAtOffsetMinutes: 120,
  appName: 'Workout Tracker',
  appVersion: '0.1.0',
);

List<String> problemsOf(Map<String, Object?> json) {
  try {
    BackupCodec.decode(jsonEncode(json));
  } on InvalidBackupException catch (e) {
    return e.problems;
  }
  fail('expected an InvalidBackupException');
}

void main() {
  group('ISO 8601 with offset', () {
    test('format: offset, negative and half-hour offsets, milliseconds', () {
      final at = IsoTime.parse('2025-11-21T11:56:00+01:00')!;
      expect(at.offsetMinutes, 60);
      expect(IsoTime.format(at), '2025-11-21T11:56:00+01:00');
      for (final s in [
        '2026-07-04T07:30:00-05:00',
        '2026-03-01T22:15:00+05:30',
        '2025-11-21T12:20:30.250+01:00',
        '2026-01-01T00:00:00+00:00',
      ]) {
        expect(IsoTime.format(IsoTime.parse(s)!), s);
      }
    });

    test('the instant is right: 11:56 at +01:00 is 10:56 UTC', () {
      final at = IsoTime.parse('2025-11-21T11:56:00+01:00')!;
      expect(
        at.utcMillis,
        DateTime.utc(2025, 11, 21, 10, 56).millisecondsSinceEpoch,
      );
      expect(IsoTime.parse('2025-11-21T10:56:00Z')!.utcMillis, at.utcMillis);
    });

    test('rejects text without an offset or with impossible dates', () {
      for (final s in [
        '2025-11-21T11:56:00',
        '2025-02-30T10:00:00+01:00',
        '21/11/2025',
        42,
        null,
      ]) {
        expect(IsoTime.parse(s), isNull, reason: '$s');
      }
    });
  });

  group('decode (EXPORT_FORMAT import steps 1–3)', () {
    test('reads the v1 fixture', () {
      final d = BackupCodec.decode(fixture());
      expect(d.categories.map((c) => (c.name, c.hidden)), [
        ('Chest', false),
        ('Forearm', true),
      ]);
      expect(d.exercises.map((x) => x.type), [
        ExerciseType.repsWeight,
        ExerciseType.repsOnly,
        ExerciseType.repsWeight,
      ]);
      expect(d.exercises.last.hidden, isTrue);
      final bench = d.entries.first;
      expect(bench.sets.map((s) => s.weightKg), [39.916128, 39.916128, 40]);
      expect(bench.performedAt.offsetMinutes, 60);
      expect(bench.notes, 'Felt strong');
      expect(d.entries[1].sets.every((s) => s.weightKg == null), isTrue);
      expect(d.entries[1].performedAt.offsetMinutes, -300);
      final m = d.bodyMeasurements.first;
      expect(m.values.map((v) => v.kind), [
        MeasurementKind.waistCm,
        MeasurementKind.custom,
      ]);
      expect(m.values.last.name, 'Arm');
      expect(d.settings!.restSeconds, 105);
    });

    test('not JSON, or not our format: "not a backup"', () {
      expect(
        () => BackupCodec.decode('{oops'),
        throwsA(isA<NotABackupException>()),
      );
      expect(
        () => BackupCodec.decode('[1, 2]'),
        throwsA(isA<NotABackupException>()),
      );
      final other = fixtureJson()..['format'] = 'something-else';
      expect(
        () => BackupCodec.decode(jsonEncode(other)),
        throwsA(isA<NotABackupException>()),
      );
    });

    test('a newer schema version is refused (IO-7)', () {
      final newer = fixtureJson()
        ..['schemaVersion'] = BackupCodec.schemaVersion + 1;
      expect(
        () => BackupCodec.decode(jsonEncode(newer)),
        throwsA(isA<NewerBackupException>()),
      );
    });

    test('invalid references, ranges and shapes are all reported', () {
      final j = fixtureJson();
      final exercises = j['exercises']! as List;
      (exercises[0] as Map)['categoryId'] =
          '00000000-0000-4000-8000-000000000000';
      (exercises[1] as Map)['type'] = 'cardio';
      final entries = j['entries']! as List;
      (entries[0] as Map)['exerciseId'] = 'not-a-uuid';
      ((entries[1] as Map)['sets'] as List).first = {'reps': 0};
      (entries[2] as Map)['sets'] = <Object>[];
      final body = j['bodyMeasurements']! as List;
      (body[0] as Map)['weightKg'] = 0;
      ((body[0] as Map)['values'] as List).last = {
        'kind': 'custom',
        'value': 5,
      };
      final problems = problemsOf(j);
      expect(
        problems,
        contains(
          'exercises[0].categoryId: must be null or a '
          'category in this file',
        ),
      );
      expect(
        problems,
        contains(
          'exercises[1].type: must be repsWeight or '
          'repsOnly',
        ),
      );
      expect(
        problems,
        contains(
          'entries[0].exerciseId: must be an exercise '
          'in this file',
        ),
      );
      expect(
        problems,
        contains(
          'entries[1].sets[0].reps: must be a whole '
          'number from 1 to 9999',
        ),
      );
      expect(problems, contains('entries[2].sets: must list at least one set'));
      expect(
        problems,
        contains(
          'bodyMeasurements[0].weightKg: must be '
          'between 0 and 9999',
        ),
      );
      expect(
        problems,
        contains(
          'bodyMeasurements[0].values[1].name: a '
          'custom measurement needs a name',
        ),
      );
    });

    test('weights must match the exercise type', () {
      final j = fixtureJson();
      final entries = j['entries']! as List;
      ((entries[1] as Map)['sets'] as List).first = {'reps': 5, 'weightKg': 10};
      ((entries[0] as Map)['sets'] as List).first = {
        'reps': 5,
        'weightKg': null,
      };
      final problems = problemsOf(j);
      expect(
        problems,
        contains(
          'entries[1].sets[0].weightKg: must be null '
          'for a reps-only exercise',
        ),
      );
      expect(
        problems,
        contains(
          'entries[0].sets[0].weightKg: is required '
          'for a reps & weight exercise',
        ),
      );
    });

    test('duplicate ids, missing collections and missing offsets', () {
      final j = fixtureJson();
      final cats = j['categories']! as List;
      (cats[1] as Map)['id'] = (cats[0] as Map)['id'];
      j.remove('bodyMeasurements');
      ((j['entries']! as List)[0] as Map)['performedAt'] =
          '2025-11-21T11:56:00';
      final problems = problemsOf(j);
      expect(problems, contains('categories[1].id: is used twice'));
      expect(problems, contains('bodyMeasurements: must be a list'));
      expect(
        problems,
        contains(
          'entries[0].performedAt: must be a date and '
          'time with an offset',
        ),
      );
    });
  });

  group('encode', () {
    test('round trip: decode(encode(x)) encodes identically', () {
      final d = BackupCodec.decode(fixture());
      final once = encode(d);
      expect(encode(BackupCodec.decode(once)), once);
    });

    test('kg with up to 6 decimals; whole numbers stay integers', () {
      final d = BackupCodec.decode(fixture());
      final json = jsonDecode(encode(d)) as Map<String, Object?>;
      final sets =
          ((json['entries']! as List).first as Map)['sets'] as List<Object?>;
      expect((sets[0]! as Map)['weightKg'], 39.916128);
      expect((sets[2]! as Map)['weightKg'], isA<int>());
      expect(json['format'], 'workoutlog-backup');
      expect(json['schemaVersion'], 3); // the app writes version 3 (D57)
    });

    test('suggested file name (IO-2)', () {
      expect(
        BackupCodec.fileName(IsoTime.parse('2026-10-12T17:05:00+02:00')!),
        'workoutlog-backup-20261012-1705.json',
      );
    });
  });

  group('import plan (IO-3, IO-4, IO-6, D23, D31)', () {
    final file = BackupCodec.decode(fixture());

    test('into an empty database everything is new', () {
      final p = ImportPlanner.plan(file, const ExistingData());
      expect(p.categoryCount, (total: 2, fresh: 2));
      expect(p.exerciseCount, (total: 3, fresh: 3));
      expect(p.entryCount, (total: 3, fresh: 3));
      expect(p.setCount, (total: 6, fresh: 6));
      expect(p.measurementCount, (total: 2, fresh: 2));
      expect((p.newItems, p.skippedItems), (10, 0));
    });

    test('existing ids are skipped: importing twice is a no-op', () {
      final existing = ExistingData(
        categories: [for (final c in file.categories) (id: c.id, name: c.name)],
        exercises: [
          for (final x in file.exercises)
            (id: x.id, name: x.name, type: x.type),
        ],
        entryIds: {for (final e in file.entries) e.id},
        measurementIds: {for (final m in file.bodyMeasurements) m.id},
      );
      final p = ImportPlanner.plan(file, existing);
      expect(p.isEmpty, isTrue);
      expect(p.skippedItems, 10);
    });

    test('same names with other ids merge; sessions follow (D23)', () {
      const chestId = 'aaaaaaaa-0000-4000-8000-000000000001';
      const benchId = 'aaaaaaaa-0000-4000-8000-000000000101';
      final p = ImportPlanner.plan(
        file,
        const ExistingData(
          categories: [(id: chestId, name: 'chest')],
          exercises: [
            (id: benchId, name: 'BENCH PRESS', type: ExerciseType.repsWeight),
          ],
        ),
      );
      expect(p.categoryCount.fresh, 1, reason: 'only Forearm');
      expect(p.exerciseCount.fresh, 2, reason: 'Pull-up, Wrist Curl');
      final benchEntry = p.entries.firstWhere((e) => e.id.endsWith('0201'));
      expect(benchEntry.exerciseId, benchId);
      expect(p.entryCount.fresh, 3);
    });

    test('a different type keeps the sessions apart with a suffix (D31)', () {
      final p = ImportPlanner.plan(
        file,
        const ExistingData(
          exercises: [
            (
              id: 'bbbbbbbb-0000-4000-8000-000000000001',
              name: 'Pull-up',
              type: ExerciseType.repsWeight,
            ),
            (
              id: 'bbbbbbbb-0000-4000-8000-000000000002',
              name: 'Pull-up (2)',
              type: ExerciseType.repsWeight,
            ),
          ],
        ),
      );
      final pull = p.exercises.firstWhere((x) => x.id.endsWith('0102'));
      expect(pull.name, 'Pull-up (3)');
      expect(p.renamed, [(from: 'Pull-up', to: 'Pull-up (3)')]);
      final pullEntry = p.entries.firstWhere((e) => e.id.endsWith('0202'));
      expect(pullEntry.exerciseId, pull.id);
    });

    test('merged categories carry the new exercises', () {
      const chestId = 'aaaaaaaa-0000-4000-8000-000000000001';
      final p = ImportPlanner.plan(
        file,
        const ExistingData(categories: [(id: chestId, name: 'Chest')]),
      );
      final bench = p.exercises.firstWhere((x) => x.name == 'Bench Press');
      expect(bench.categoryId, chestId);
    });

    test('suffixed names stay within 60 characters', () {
      final long = 'X' * 60;
      final p = ImportPlanner.plan(
        BackupData(
          categories: const [],
          exercises: [
            Exercise(
              id: 'cccccccc-0000-4000-8000-000000000001',
              name: long,
              type: ExerciseType.repsOnly,
              categoryId: null,
              hidden: false,
              createdAtMillis: 0,
            ),
          ],
          entries: const [],
          bodyMeasurements: const [],
        ),
        ExistingData(
          exercises: [
            (
              id: 'dddddddd-0000-4000-8000-000000000001',
              name: long,
              type: ExerciseType.repsWeight,
            ),
          ],
        ),
      );
      expect(p.exercises.single.name.length, 60);
      expect(p.exercises.single.name, endsWith(' (2)'));
    });
  });

  test('ZonedInstant import keeps offsets for display (TIME-2)', () {
    final e = BackupCodec.decode(fixture()).entries[2];
    expect(
      (e.performedAt.wallClock.hour, e.performedAt.wallClock.minute),
      (22, 15),
    );
    expect(e.performedAt.localDate, LocalDate(2026, 3, 1));
  });
}
