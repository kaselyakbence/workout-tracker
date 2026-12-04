import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show problemsOf;
import 'backup_v3_test.dart' show v3;
import 'backup_v4_test.dart' show fixtureV4, v4Json;

String fixtureV5() => File('test/fixtures/backup_v5.json').readAsStringSync();

Map<String, Object?> v5Json() =>
    jsonDecode(fixtureV5()) as Map<String, Object?>;

/// The fixture's exercises: Pull-up (Reps, weight turned on), Plank (Time
/// only, goal 1:00) and Weighted Plank (Time and weight, no target).
final pullUp = v3(102);
final plank = v3(105);
final weightedPlank = v3(106);

/// Backup version 5 (sprint 8, phase Y4): the type `timed`, `useWeight`,
/// `timeGoalSeconds` and time sets (TIME-1, TIME-2, TIME-4 (sprint 8)).
/// Everything else is version 4.
void main() {
  Map<String, Object?> exercise(Map<String, Object?> json, String id) =>
      (json['exercises']! as List).cast<Map<String, Object?>>().singleWhere(
        (x) => x['id'] == id,
      );
  Map<String, Object?> entryOf(Map<String, Object?> json, String id) =>
      (json['entries']! as List).cast<Map<String, Object?>>().firstWhere(
        (e) => e['exerciseId'] == id,
      );

  group('decode version 5', () {
    test('Count, Use weight and the time goal', () {
      final d = BackupCodec.decode(fixtureV5());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(
        [
          for (final id in [v3(101), pullUp, plank, weightedPlank])
            (byId[id]!.type, byId[id]!.useWeight, byId[id]!.timeGoalSeconds),
        ],
        [
          (ExerciseType.repsWeight, true, null),
          (ExerciseType.repsOnly, true, null),
          (ExerciseType.timed, false, 60),
          (ExerciseType.timed, true, 0),
        ],
      );
    });

    test('time sets, with and without a weight; reps sets with a weight on '
        'a Reps only exercise (TIME-3)', () {
      final d = BackupCodec.decode(fixtureV5());
      List<SetData> setsOf(String id) =>
          d.entries.firstWhere((e) => e.exerciseId == id).sets;
      expect(setsOf(plank), const [
        SetData.timed(durationSeconds: 45),
        SetData.timed(durationSeconds: 3599),
      ]);
      expect(setsOf(weightedPlank), const [
        SetData.timed(durationSeconds: 40, weightKg: 10),
        SetData.timed(durationSeconds: 30, weightKg: 12.5),
        SetData.timed(durationSeconds: 50),
      ]);
      expect(d.entries.where((e) => e.exerciseId == pullUp).single.sets, const [
        SetData(reps: 8, weightKg: 10),
        SetData(reps: 10),
      ]);
    });

    test('a timed set holds a time from 1 s to 59:59 and no reps', () {
      final json = v5Json();
      final sets = (entryOf(json, plank)['sets']! as List)
          .cast<Map<String, Object?>>();
      sets[0]['durationSeconds'] = 0;
      sets[1]['reps'] = 8;
      final weighted = (entryOf(json, weightedPlank)['sets']! as List)
          .cast<Map<String, Object?>>();
      weighted[0]['durationSeconds'] = 3600;
      final problems = problemsOf(json);
      expect(problems, hasLength(3));
      expect(
        problems.where((p) => p.contains('durationSeconds: must be')),
        hasLength(2),
      );
      expect(
        problems.where(
          (p) => p.endsWith(
            'reps: must be absent for a timed '
            'exercise',
          ),
        ),
        hasLength(1),
      );
    });

    test('a reps set has no time', () {
      final json = v5Json();
      ((entryOf(json, pullUp)['sets']! as List).first
              as Map)['durationSeconds'] =
          30;
      final problems = problemsOf(json);
      expect(problems, hasLength(1));
      expect(
        problems.single,
        endsWith('durationSeconds: must be absent for a reps exercise'),
      );
    });

    test('Use weight is a boolean, never on cardio; a goal only on a timed '
        'exercise, 0 to 3599', () {
      final json = v5Json();
      exercise(json, pullUp)['useWeight'] = 'yes';
      exercise(json, v3(103))['useWeight'] = true; // Stairmaster
      exercise(json, v3(101))['timeGoalSeconds'] = 60;
      exercise(json, plank)['timeGoalSeconds'] = 3600;
      expect(
        problemsOf(json),
        [
          'exercises[1].useWeight: must be true or false',
          'exercises[2].useWeight: must be false for a cardio activity',
          'exercises[0].timeGoalSeconds: must be null for this exercise type',
          'exercises[4].timeGoalSeconds: must be null or 0 to 3599 seconds',
        ]..sort(),
      );
    });

    test('a missing useWeight reads by type, as in version 4', () {
      final json = v5Json();
      for (final x
          in (json['exercises']! as List).cast<Map<String, Object?>>()) {
        x.remove('useWeight');
      }
      final d = BackupCodec.decode(jsonEncode(json));
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[v3(101)]!.useWeight, isTrue);
      expect(byId[pullUp]!.useWeight, isFalse);
      expect(byId[weightedPlank]!.useWeight, isFalse);
    });

    test('a newer version is refused', () {
      final json = v5Json()..['schemaVersion'] = BackupCodec.schemaVersion + 1;
      expect(
        () => BackupCodec.decode(jsonEncode(json)),
        throwsA(isA<NewerBackupException>()),
      );
    });
  });

  group('older versions (TIME-2)', () {
    test('version 4 reads Use weight from the type, no goal', () {
      final d = BackupCodec.decode(fixtureV4());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[v3(101)]!.useWeight, isTrue);
      expect(byId[pullUp]!.useWeight, isFalse);
      expect(byId[v3(103)]!.useWeight, isFalse);
      expect(d.exercises.every((x) => x.timeGoalSeconds == null), isTrue);
    });

    test('version 4 knows no timed exercises or time sets', () {
      final json = v4Json();
      ((json['exercises']! as List).first as Map)['type'] = 'timed';
      expect(problemsOf(json), contains(startsWith('exercises[0].type: must')));
    });

    test('version 4 still refuses a weight on a Reps only set and a missing '
        'one on a Reps and weight set', () {
      final json = v4Json();
      final sets = ((json['entries']! as List).first as Map)['sets'] as List;
      (sets.first as Map)['weightKg'] = null;
      expect(
        problemsOf(json),
        contains(endsWith('is required for a reps & weight exercise')),
      );
    });
  });

  group('encode version 5', () {
    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV5());
      final text = encode(d);
      expect(text, contains('"schemaVersion": 6'));
      expect(text, contains('"durationSeconds": 3599'));
      final again = BackupCodec.decode(text);
      expect(
        [
          for (final x in again.exercises)
            (x.type, x.useWeight, x.timeGoalSeconds),
        ],
        [for (final x in d.exercises) (x.type, x.useWeight, x.timeGoalSeconds)],
      );
      expect(
        [for (final e in again.entries) e.sets],
        [for (final e in d.entries) e.sets],
      );
    });

    test('a time set is written without reps', () {
      final text = encode(BackupCodec.decode(fixtureV5()));
      final json = jsonDecode(text) as Map<String, Object?>;
      final sets = (entryOf(json, plank)['sets']! as List)
          .cast<Map<String, Object?>>();
      expect(sets.first, {'durationSeconds': 45, 'weightKg': null});
    });
  });
}
