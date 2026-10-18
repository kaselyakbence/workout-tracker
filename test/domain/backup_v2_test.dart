import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'backup_test.dart' show fixtureJson;

/// A genuine sprint 2 export: written by the shipped version 2 encoder
/// (commit 292f1b7) from a seeded database, unmodified.
String fixtureV2() =>
    File('test/fixtures/backup_v2_export.json').readAsStringSync();

/// The sprint 2 hand-made fixture with cardio exercises and intervals,
/// which the sprint 2 app could never write. Version 3 refuses it
/// (EXPORT_FORMAT v3 import step 2). Kept unchanged forever.
String fixtureV2Cardio() =>
    File('test/fixtures/backup_v2.json').readAsStringSync();

Map<String, Object?> v2Json() =>
    jsonDecode(fixtureV2()) as Map<String, Object?>;

const bench = 'b1c497c3-b741-4d88-ab76-274d86100998';
const pullUp = '10f8ce39-099a-45a2-85be-9a6262a46c62';
const wrist = '8df8fc5f-3801-43f9-a26c-2db76a0c0064';
const push = '696adb49-4229-4b74-aea8-baa5ea2b4a56';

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
    test('per-exercise settings and routines', () {
      final d = BackupCodec.decode(fixtureV2());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[bench]!.restSeconds, 150);
      expect(byId[bench]!.weightUnit, WeightUnit.lb);
      expect(byId[pullUp]!.restSeconds, isNull);
      expect(byId[wrist]!.hidden, isTrue);
      expect(d.entries.map((e) => e.isCardio), everyElement(isFalse));
      expect(d.cardioFields, isEmpty);
      expect(d.routineCompletions, isEmpty);
      expect(d.routines.single.name, 'Push day');
      expect(d.routines.single.exerciseIds, [bench, pullUp, wrist]);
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

    test("sprint 2's always-null cardioMetrics is ignored", () {
      final json = v2Json();
      listOf(json, 'exercises').first['cardioMetrics'] = ['level'];
      expect(problemsOf(json), isEmpty);
    });
  });

  group('version 2 cardio is refused (EXPORT_FORMAT v3 step 2)', () {
    test('the hand-made sprint 2 cardio fixture does not import', () {
      expect(
        () => BackupCodec.decode(fixtureV2Cardio()),
        throwsA(
          isA<InvalidBackupException>().having(
            (e) => e.problems,
            'problems',
            containsAll([
              'exercises[2].type: cardio from a version 2 backup cannot be '
                  'imported',
              'entries[1].intervals: cardio from a version 2 backup cannot '
                  'be imported',
            ]),
          ),
        ),
      );
    });

    test('intervals alone are refused too', () {
      final json = v2Json();
      listOf(json, 'entries').first['intervals'] = [
        {'durationSeconds': 60},
      ];
      expect(
        problemsOf(json),
        contains(
          'entries[0].intervals: cardio from a version 2 backup cannot be '
          'imported',
        ),
      );
    });

    test('version 2 has no cardio fields, sessions or completions', () {
      final json = v2Json();
      listOf(json, 'exercises').first['cardioFields'] = 'ignored';
      listOf(json, 'entries').first['durationSeconds'] = 'ignored';
      json['routineCompletions'] = 'ignored';
      // durationSeconds on a strength entry is checked in every version.
      expect(problemsOf(json), [
        'entries[0].durationSeconds: must be absent for a strength exercise',
      ]);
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
      expect(
        problemsOf(json),
        containsAll([
          'exercises[0].restSeconds: must be null or 15 to 600 seconds',
          'exercises[1].weightUnit: must be null, kg or lb',
        ]),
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

    test('counts routines; routines are items; no cardio rows', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      expect(plan.routineCount, (total: 1, fresh: 1));
      expect(plan.setCount, (total: 5, fresh: 5));
      expect(plan.cardioCount, (total: 0, fresh: 0));
      expect(plan.completionCount, (total: 0, fresh: 0));
      // 2 categories + 3 exercises + 3 sessions + 1 measurement + 1 routine.
      expect(plan.newItems, 10);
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
      expect(plan.routines.single.exerciseIds, ['mine-bench', pullUp, wrist]);
      // The merged exercise is not inserted again.
      expect(plan.exercises.map((x) => x.id), [pullUp, wrist]);
    });

    test('new exercises keep their own settings from the file', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      final x = plan.exercises.firstWhere((x) => x.id == bench);
      expect((x.restSeconds, x.weightUnit), (150, WeightUnit.lb));
    });
  });
}
