import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show listOf, problemsOf;

String fixtureV3() => File('test/fixtures/backup_v3.json').readAsStringSync();

Map<String, Object?> v3Json() =>
    jsonDecode(fixtureV3()) as Map<String, Object?>;

String v3(int n) =>
    '8b3e1d7f-2c5f-4b1f-8e68-4a2a5c7b${n.toString().padLeft(4, '0')}';

final bench = v3(101);
final stairs = v3(103);
final treadmill = v3(104);
final level = v3(501);
final heart = v3(502);
final calories = v3(503);
final floors = v3(504);
final coreDay = v3(401);

void main() {
  group('decode version 3 (EXPORT_FORMAT v3)', () {
    test('cardio activities with preset and custom fields', () {
      final d = BackupCodec.decode(fixtureV3());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[stairs]!.type, ExerciseType.cardio);
      expect(byId[stairs]!.categoryId, isNull);
      expect(byId[treadmill]!.hidden, isTrue);
      final fields = d.cardioFields.where((f) => f.exerciseId == stairs);
      expect(
        [for (final f in fields) f.preset],
        [CardioPreset.level, CardioPreset.heart, CardioPreset.calories, null],
      );
      final custom = fields.last;
      expect(
        (custom.name, custom.unit, custom.step, custom.position),
        ('Floors', 'floors', 1.0, 4),
      );
      expect(fields.firstWhere((f) => f.id == heart).hidden, isTrue);
      final effort = d.cardioFields.singleWhere((f) => f.name == 'Effort');
      expect((effort.unit, effort.step), (null, 0.1));
    });

    test('a cardio session has a duration and values, no sets', () {
      final d = BackupCodec.decode(fixtureV3());
      final session = d.entries.singleWhere((e) => e.exerciseId == stairs);
      expect(session.sets, isEmpty);
      expect(session.durationSeconds, 1500);
      expect(session.values, {
        level: 8.0,
        heart: 142.0,
        calories: 280.0,
        floors: 52.0,
      });
      final strength = d.entries.singleWhere((e) => e.exerciseId == bench);
      expect(strength.isCardio, isFalse);
      expect(strength.values, isEmpty);
    });

    test('routine completions', () {
      final d = BackupCodec.decode(fixtureV3());
      expect(d.routineCompletions, hasLength(3));
      final first = d.routineCompletions.first;
      expect(first.routineId, coreDay);
      expect(first.routineName, 'Core day');
      expect(first.finishedAt.offsetMinutes, 120);
      expect(
        first.finishedAt.utcMillis - first.startedAtMillis,
        const Duration(minutes: 50).inMilliseconds,
      );
      expect(d.routineCompletions[1].routineId, isNull);
    });

    test('a newer version is refused', () {
      final json = v3Json()..['schemaVersion'] = BackupCodec.schemaVersion + 1;
      expect(
        () => BackupCodec.decode(jsonEncode(json)),
        throwsA(isA<NewerBackupException>()),
      );
    });
  });

  group('encode version 3 data (written as version 4 since sprint 8)', () {
    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV3());
      final text = encode(d);
      expect(text, contains('"schemaVersion": 7'));
      expect(text, isNot(contains('cardioMetrics')));
      expect(text, isNot(contains('intervals')));
      final again = BackupCodec.decode(text);
      List<Object?> fieldsOf(BackupData x) => [
        for (final f in x.cardioFields)
          (
            f.id,
            f.exerciseId,
            f.preset,
            f.name,
            f.unit,
            f.step,
            f.position,
            f.hidden,
          ),
      ];
      expect(fieldsOf(again), fieldsOf(d));
      // Lists, not records: `equals` compares nested lists and maps deeply.
      List<Object?> entriesOf(BackupData x) => [
        for (final e in x.entries)
          [e.id, e.durationSeconds, e.values, e.sets, e.notes],
      ];
      expect(entriesOf(again), entriesOf(d));
      List<Object?> completionsOf(BackupData x) => [
        for (final c in x.routineCompletions)
          (
            c.id,
            c.routineId,
            c.routineName,
            c.startedAtMillis,
            c.finishedAt.utcMillis,
            c.finishedAt.offsetMinutes,
          ),
      ];
      expect(completionsOf(again), completionsOf(d));
      // Exporting what was read gives the same file again.
      expect(encode(again), text);
    });

    test('a cardio entry is written with duration and values, never sets', () {
      final out =
          jsonDecode(encode(BackupCodec.decode(fixtureV3())))
              as Map<String, Object?>;
      final entries = listOf(out, 'entries');
      final cardio = entries.firstWhere((e) => e['exerciseId'] == stairs);
      expect(cardio.containsKey('sets'), isFalse);
      expect(cardio['durationSeconds'], 1500);
      // Values in the activity's field order; strength has neither key.
      expect(
        [for (final v in cardio['values']! as List) (v as Map)['fieldId']],
        [level, heart, calories, floors],
      );
      final strength = entries.firstWhere((e) => e['exerciseId'] == bench);
      expect(strength.containsKey('durationSeconds'), isFalse);
      expect(strength.containsKey('values'), isFalse);
      final exercises = listOf(out, 'exercises');
      expect(exercises.first['cardioFields'], isEmpty);
    });
  });

  group('version 3 validation', () {
    test('cardio activities: no category, a fields list, no strength '
        'settings', () {
      final json = v3Json();
      final x = listOf(json, 'exercises')[2];
      x['categoryId'] = v3(1);
      x['restSeconds'] = 60;
      listOf(json, 'exercises')[3]['cardioFields'] = null;
      listOf(json, 'exercises')[0]['cardioFields'] = [
        {'id': v3(999)},
      ];
      expect(
        problemsOf(json),
        containsAll([
          'exercises[2].categoryId: must be null for a cardio activity',
          'exercises[2].restSeconds: must be null for a cardio activity',
          'exercises[3].cardioFields: must be a list for a cardio activity',
          'exercises[0].cardioFields: must be empty for a strength exercise',
        ]),
      );
    });

    test('fields: kind, preset key, custom name, unit and step', () {
      final json = v3Json();
      final fields = (listOf(json, 'exercises')[2]['cardioFields']! as List)
          .cast<Map<String, Object?>>();
      fields[0]['presetKey'] = 'floors';
      fields[1]['presetKey'] = 'calories'; // twice with fields[2]
      fields[2]['name'] = 'Kcal';
      fields[3]['step'] = 2;
      fields[3]['unit'] = 'x' * 13;
      fields.add({
        'id': v3(509),
        'kind': 'custom',
        'presetKey': null,
        'name': 'FLOORS',
        'unit': null,
        'step': 1,
        'position': 5,
        'hidden': false,
      });
      fields.add({
        'id': v3(510),
        'kind': 'other',
        'position': 'x',
        'hidden': false,
      });
      expect(
        problemsOf(json),
        containsAll([
          'exercises[2].cardioFields[0].presetKey: is not a known preset',
          'exercises[2].cardioFields[2].presetKey: is used twice in this '
              'activity',
          'exercises[2].cardioFields[2].name: must be null for a preset',
          'exercises[2].cardioFields[3].unit: must be at most 12 characters',
          'exercises[2].cardioFields[5].kind: must be preset or custom',
          'exercises[2].cardioFields[5].position: must be a whole number',
        ]),
      );
      fields[3]['unit'] = null;
      expect(
        problemsOf(json),
        contains('exercises[2].cardioFields[3].step: must be 0.1, 1, 5 or 10'),
      );
      // Once Floors is valid, FLOORS clashes with it.
      fields[3]['step'] = 1;
      expect(
        problemsOf(json),
        contains(
          'exercises[2].cardioFields[4].name: is used twice in this activity',
        ),
      );
    });

    test('field ids are unique across the file', () {
      final json = v3Json();
      final fields = (listOf(json, 'exercises')[3]['cardioFields']! as List)
          .cast<Map<String, Object?>>();
      fields[0]['id'] = level;
      expect(
        problemsOf(json),
        contains('exercises[3].cardioFields[0].id: is used twice'),
      );
    });

    test('cardio sessions: duration, values of own fields, ranges', () {
      final json = v3Json();
      final e = listOf(json, 'entries')[1];
      e['durationSeconds'] = 0;
      e['values'] = [
        {'fieldId': level, 'value': -1},
        {'fieldId': heart, 'value': 142.5},
        {'fieldId': v3(511), 'value': 1}, // the treadmill's distance
        {'fieldId': calories, 'value': 'a lot'},
        {'fieldId': floors, 'value': 1},
        {'fieldId': floors, 'value': 2},
      ];
      e['sets'] = [
        {'reps': 1},
      ];
      expect(
        problemsOf(json),
        containsAll([
          'entries[1].durationSeconds: must be a whole number from 1 to '
              '86400',
          'entries[1].values[0].value: must be between 0 and 9999',
          'entries[1].values[1].value: must be a whole number',
          "entries[1].values[2].fieldId: must be one of the activity's "
              'fields',
          'entries[1].values[3].value: must be a number',
          'entries[1].values[5].fieldId: is used twice in this session',
          'entries[1].sets: must be absent for a cardio activity',
        ]),
      );
      e
        ..remove('values')
        ..remove('sets')
        ..['durationSeconds'] = 60;
      expect(problemsOf(json), ['entries[1].values: must be a list']);
    });

    test('strength sessions have no duration or values', () {
      final json = v3Json();
      listOf(json, 'entries')[0]['values'] = <Object?>[];
      expect(problemsOf(json), [
        'entries[0].values: must be absent for a strength exercise',
      ]);
    });

    test('routine completions', () {
      var json = v3Json()..remove('routineCompletions');
      expect(problemsOf(json), ['routineCompletions: must be a list']);
      json = v3Json();
      final c = listOf(json, 'routineCompletions')[0];
      c['routineId'] = 'nope';
      c['routineName'] = ' ';
      c['startedAt'] = '2026-10-12T11:00:00+02:00';
      expect(
        problemsOf(json),
        containsAll([
          'routineCompletions[0].routineId: must be null or a UUID',
          'routineCompletions[0].routineName: must be 1 to 40 characters',
          'routineCompletions[0].finishedAt: must not be before startedAt',
        ]),
      );
    });
  });

  group('planning (EXPORT_FORMAT v3 import steps 4–5)', () {
    final file = BackupCodec.decode(fixtureV3());

    test('counts: strength and cardio sessions apart, completions', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      expect(plan.entryCount, (total: 1, fresh: 1));
      expect(plan.setCount, (total: 2, fresh: 2));
      expect(plan.cardioCount, (total: 2, fresh: 2));
      expect(plan.routineCount, (total: 1, fresh: 1));
      expect(plan.completionCount, (total: 3, fresh: 3));
      // 2 categories + 4 exercises + 3 sessions + 1 measurement
      // + 1 routine + 3 completions.
      expect(plan.newItems, 14);
      // New activities bring every field as it is.
      expect(plan.cardioFields, hasLength(8));
      expect(plan.cardioFields.firstWhere((f) => f.id == heart).hidden, true);
      expect(plan.cardioFields.firstWhere((f) => f.id == level).hidden, false);
    });

    test('a completion of a routine in neither the file nor the app gets no '
        'routine', () {
      final plan = ImportPlanner.plan(file, const ExistingData());
      expect(
        [for (final c in plan.completions) c.routineId],
        [coreDay, null, null],
      );
      // ...but keeps it when the app has that routine.
      final withRoutine = ImportPlanner.plan(
        file,
        ExistingData(routines: [(id: v3(499), name: 'Deleted day')]),
      );
      expect(withRoutine.completions.last.routineId, v3(499));
    });

    test('known completion ids are skipped', () {
      final plan = ImportPlanner.plan(
        file,
        ExistingData(completionIds: {v3(601), v3(602)}),
      );
      expect([for (final c in plan.completions) c.id], [v3(603)]);
      expect(plan.completionCount, (total: 3, fresh: 1));
    });

    test('a merged activity maps fields by preset and custom name; the ones '
        'it lacks are added hidden', () {
      const mine = 'mine-stairs';
      final plan = ImportPlanner.plan(
        file,
        const ExistingData(
          exercises: [
            (id: mine, name: 'STAIRMASTER', type: ExerciseType.cardio),
          ],
          cardioFields: [
            (
              id: 'mine-level',
              exerciseId: mine,
              preset: CardioPreset.level,
              name: null,
              position: 1,
            ),
            (
              id: 'mine-floors',
              exerciseId: mine,
              preset: null,
              name: 'floors',
              position: 2,
            ),
          ],
        ),
      );
      expect(plan.exercises.map((x) => x.id), isNot(contains(stairs)));
      final session = plan.entries.singleWhere((e) => e.exerciseId == mine);
      expect(session.values, {
        'mine-level': 8.0,
        heart: 142.0,
        calories: 280.0,
        'mine-floors': 52.0,
      });
      final added = plan.cardioFields.where((f) => f.exerciseId == mine);
      expect(
        [for (final f in added) (f.id, f.preset, f.hidden, f.position)],
        [
          (heart, CardioPreset.heart, true, 3),
          (calories, CardioPreset.calories, true, 4),
        ],
      );
    });

    test('an activity known by id: fields known by id map to themselves', () {
      final plan = ImportPlanner.plan(
        file,
        ExistingData(
          exercises: [
            (id: stairs, name: 'Stairmaster', type: ExerciseType.cardio),
          ],
          cardioFields: [
            (
              id: level,
              exerciseId: stairs,
              preset: CardioPreset.level,
              name: null,
              position: 1,
            ),
          ],
        ),
      );
      final added = plan.cardioFields.where((f) => f.exerciseId == stairs);
      expect([for (final f in added) f.id], [heart, calories, floors]);
      expect(added.every((f) => f.hidden), isTrue);
      expect(
        plan.entries.singleWhere((e) => e.exerciseId == stairs).values[level],
        8,
      );
    });

    test('a field id used by another activity of the app is refused', () {
      expect(
        () => ImportPlanner.plan(
          file,
          ExistingData(
            exercises: const [
              (id: 'rower', name: 'Rower', type: ExerciseType.cardio),
            ],
            cardioFields: [
              (
                id: level,
                exerciseId: 'rower',
                preset: CardioPreset.level,
                name: null,
                position: 1,
              ),
            ],
          ),
        ),
        throwsA(isA<InvalidBackupException>()),
      );
    });

    test('a strength exercise named like an activity is not merged', () {
      final plan = ImportPlanner.plan(
        file,
        const ExistingData(
          exercises: [
            (id: 'mine', name: 'Stairmaster', type: ExerciseType.repsWeight),
          ],
        ),
      );
      expect(plan.renamed, [(from: 'Stairmaster', to: 'Stairmaster (2)')]);
      expect(
        plan.cardioFields.where((f) => f.exerciseId == stairs),
        hasLength(4),
      );
    });
  });
}
