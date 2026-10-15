import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'backup_test.dart' show encode, fixtureJson;

String fixtureV2() => File('test/fixtures/backup_v2.json').readAsStringSync();

Map<String, Object?> v2Json() =>
    jsonDecode(fixtureV2()) as Map<String, Object?>;

const bench = '7a2d0c6e-1b4e-4a0e-9d57-3f1f4b6a0101';
const pullUp = '7a2d0c6e-1b4e-4a0e-9d57-3f1f4b6a0102';
const stairs = '7a2d0c6e-1b4e-4a0e-9d57-3f1f4b6a0103';
const push = '7a2d0c6e-1b4e-4a0e-9d57-3f1f4b6a0401';

List<String> problemsOf(Map<String, Object?> json) {
  try {
    BackupCodec.decode(jsonEncode(json));
    return const [];
  } on InvalidBackupException catch (e) {
    return e.problems;
  }
}

List<Map<String, Object?>> listOf(Map<String, Object?> json, String key) =>
    (json[key]! as List).cast<Map<String, Object?>>();

void main() {
  group('decode version 2 (EXPORT_FORMAT v2)', () {
    test('per-exercise settings, cardio intervals and routines', () {
      final d = BackupCodec.decode(fixtureV2());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[bench]!.restSeconds, 120);
      expect(byId[bench]!.weightUnit, WeightUnit.lb);
      expect(byId[bench]!.cardioMetrics, isNull);
      expect(byId[stairs]!.type, ExerciseType.cardio);
      expect(byId[stairs]!.cardioMetrics, [
        CardioMetric.level,
        CardioMetric.calories,
      ]);
      final cardio = d.entries.singleWhere((e) => e.exerciseId == stairs);
      expect(cardio.sets, isEmpty);
      expect(cardio.intervals, const [
        IntervalData(durationSeconds: 1200, level: 6, caloriesKcal: 210),
        IntervalData(
          durationSeconds: 300,
          level: 8,
          heartRateBpm: 142,
          caloriesKcal: 70,
        ),
      ]);
      expect(d.routines.single.name, 'Push day');
      expect(d.routines.single.exerciseIds, [bench, stairs]);
      expect(d.settings!.distanceUnit, DistanceUnit.mi);
      expect(d.settings!.autoStartRestTimer, isFalse);
    });

    test('absent new fields read as null (optional on import)', () {
      final json = v2Json();
      final x = listOf(json, 'exercises').first
        ..remove('restSeconds')
        ..remove('weightUnit')
        ..remove('cardioMetrics');
      expect(x['name'], 'Bench Press');
      final d = BackupCodec.decode(jsonEncode(json));
      expect(d.exercises.first.restSeconds, isNull);
      expect(d.exercises.first.weightUnit, isNull);
    });

    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV2());
      final again = BackupCodec.decode(encode(d));
      expect(
        again.exercises.map((x) => (x.restSeconds, x.weightUnit)),
        d.exercises.map((x) => (x.restSeconds, x.weightUnit)),
      );
      expect(
        again.exercises.last.cardioMetrics,
        d.exercises.last.cardioMetrics,
      );
      expect(again.entries.last.intervals, d.entries.last.intervals);
      expect(again.entries.first.sets, d.entries.first.sets);
      expect(again.routines.single.exerciseIds, d.routines.single.exerciseIds);
    });

    test('a cardio entry is written with intervals, never sets', () {
      final out =
          jsonDecode(encode(BackupCodec.decode(fixtureV2())))
              as Map<String, Object?>;
      final entries = listOf(out, 'entries');
      expect(entries.last.containsKey('sets'), isFalse);
      expect(entries.last['intervals'], hasLength(2));
      expect(entries.first.containsKey('intervals'), isFalse);
      expect(out['routines'], hasLength(1));
    });
  });

  group('version 1 files still import (D42)', () {
    test('no cardio in version 1', () {
      final json = fixtureJson();
      listOf(json, 'exercises').first['type'] = 'cardio';
      expect(
        problemsOf(json),
        contains('exercises[0].type: must be repsWeight or repsOnly'),
      );
    });

    test('version 2 fields in a version 1 file are ignored', () {
      final json = fixtureJson();
      listOf(json, 'exercises').first['restSeconds'] = 5; // would be invalid
      json['routines'] = 'not even a list';
      final d = BackupCodec.decode(jsonEncode(json));
      expect(d.exercises.first.restSeconds, isNull);
      expect(d.routines, isEmpty);
    });
  });

  group('version 2 validation', () {
    test('exercise settings', () {
      final json = v2Json();
      final xs = listOf(json, 'exercises');
      xs[0]['restSeconds'] = 5;
      xs[1]['weightUnit'] = 'stone';
      xs[1]['cardioMetrics'] = ['level'];
      xs[2]['weightUnit'] = 'kg';
      xs[2]['restSeconds'] = 60;
      xs[2]['cardioMetrics'] = ['level', 'floors'];
      expect(
        problemsOf(json),
        containsAll([
          'exercises[0].restSeconds: must be null or 15 to 600 seconds',
          'exercises[1].weightUnit: must be null, kg or lb',
          'exercises[1].cardioMetrics: must be null for a strength exercise',
          'exercises[2].restSeconds: must be null for a cardio exercise',
          'exercises[2].weightUnit: must be null for a cardio exercise',
          'exercises[2].cardioMetrics: has an unknown metric: floors',
        ]),
      );
    });

    test('cardio metrics must be a list for cardio', () {
      final json = v2Json();
      listOf(json, 'exercises')[2]['cardioMetrics'] = null;
      expect(
        problemsOf(json),
        contains(
          'exercises[2].cardioMetrics: must be a list for a cardio '
          'exercise',
        ),
      );
    });

    test('sets xor intervals, by the exercise type (CARD-3)', () {
      final json = v2Json();
      final es = listOf(json, 'entries');
      es[0]['intervals'] = [
        {'durationSeconds': 60},
      ];
      es[1]['sets'] = [
        {'reps': 1, 'weightKg': 1},
      ];
      expect(
        problemsOf(json),
        containsAll([
          'entries[0].intervals: must be absent for a strength exercise',
          'entries[1].sets: must be absent for a cardio exercise',
        ]),
      );
    });

    test('interval values', () {
      final json = v2Json();
      listOf(json, 'entries')[1]['intervals'] = [
        {'durationSeconds': 0, 'distanceM': -1, 'heartRateBpm': 1.5},
      ];
      expect(
        problemsOf(json),
        containsAll([
          'entries[1].intervals[0].durationSeconds: must be a whole number '
              'from 1 to 86400',
          'entries[1].intervals[0].distanceM: must be between 0 and 1000000',
          'entries[1].intervals[0].heartRateBpm: must be null or a whole '
              'number from 0 to 9999',
        ]),
      );
      listOf(json, 'entries')[1]['intervals'] = <Object?>[];
      expect(
        problemsOf(json),
        contains('entries[1].intervals: must list at least one interval'),
      );
    });

    test('routines', () {
      var json = v2Json()..remove('routines');
      expect(problemsOf(json), contains('routines: must be a list'));

      json = v2Json();
      final routine = listOf(json, 'routines').single;
      routine['exerciseIds'] = [
        bench,
        bench,
        '7a2d0c6e-0000-4a0e-9d57-000000000000',
      ];
      routine['name'] = '';
      expect(
        problemsOf(json),
        containsAll([
          'routines[0].exerciseIds: must not name an exercise twice',
          'routines[0].exerciseIds: must only name exercises in this file',
          'routines[0].name: must be 1 to 40 characters',
        ]),
      );
      routine['exerciseIds'] = <Object?>[];
      expect(
        problemsOf(json),
        contains('routines[0].exerciseIds: must list at least one exercise'),
      );
    });
  });

  group('planning (EXPORT_FORMAT v2 import steps 4–5)', () {
    final file = BackupCodec.decode(fixtureV2());

    test('counts intervals and routines; routines are items', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      expect(plan.intervalCount, (total: 2, fresh: 2));
      expect(plan.routineCount, (total: 1, fresh: 1));
      expect(plan.setCount, (total: 2, fresh: 2));
      // 2 categories + 3 exercises + 2 sessions + 1 measurement + 1 routine.
      expect(plan.newItems, 9);
    });

    test('a routine with a known id is skipped; a name clash gets (2)', () {
      expect(
        ImportPlanner.plan(
          file,
          const ExistingData(routines: [(id: push, name: 'Other')]),
        ).routines,
        isEmpty,
      );
      final renamed = ImportPlanner.plan(
        file,
        const ExistingData(routines: [(id: 'r-mine', name: 'PUSH DAY')]),
      );
      expect(renamed.routines.single.name, 'Push day (2)');
    });

    test('routine exercises follow the exercise merge (D23)', () {
      final plan = ImportPlanner.plan(
        file,
        const ExistingData(
          exercises: [
            (
              id: 'mine-bench',
              name: 'bench press',
              type: ExerciseType.repsWeight,
            ),
          ],
        ),
      );
      expect(plan.routines.single.exerciseIds, ['mine-bench', stairs]);
      // The merged exercise is not inserted again.
      expect(plan.exercises.map((x) => x.id), [pullUp, stairs]);
    });

    test('new exercises keep their own settings from the file', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      final x = plan.exercises.firstWhere((x) => x.id == bench);
      expect((x.restSeconds, x.weightUnit), (120, WeightUnit.lb));
      expect(
        plan.exercises.firstWhere((x) => x.id == stairs).cardioMetrics,
        hasLength(2),
      );
    });
  });
}
