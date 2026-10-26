import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/cardio.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/validation/exercise_rules.dart';

import '../helpers/test_db.dart';

/// Schema v3 repositories (phase T5): cardio activities and their fields,
/// cardio sessions (duration and values), routine completions and the
/// streak banner key.
void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  final badSettings = throwsA(isA<InvalidExerciseSettingsException>());
  Matcher badField(String reason) => throwsA(
    isA<InvalidCardioFieldException>().having(
      (e) => e.reason,
      'reason',
      reason,
    ),
  );
  Matcher badValue(String reason) => throwsA(
    isA<InvalidCardioValueException>().having(
      (e) => e.reason,
      'reason',
      reason,
    ),
  );

  Future<Exercise> stairmaster() => r.exercises.create(
    name: 'Stairmaster',
    type: ExerciseType.cardio,
    cardioFields: const [
      CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      CardioFieldSpec.preset(CardioPreset.calories),
      CardioFieldSpec.preset(CardioPreset.level),
    ],
  );

  group('cardio activities (CARDIO-1, CARDIO-13)', () {
    test(
      'created with fields: presets in catalog order, then custom',
      () async {
        final x = await stairmaster();
        final fields = await r.cardioFields.fields(x.id);
        expect(
          [for (final f in fields) f.preset ?? f.name],
          [CardioPreset.level, CardioPreset.calories, 'Floors'],
        );
        expect([for (final f in fields) f.position], [1, 2, 3]);
        expect(fields.map((f) => f.hidden), everyElement(isFalse));
        final floors = fields.last;
        expect((floors.unit, floors.step), ('floors', 1.0));
      },
    );

    test('no category, no rest time, no unit', () async {
      final chest = await r.categories.create('Chest');
      await expectLater(
        r.exercises.create(
          name: 'Rower',
          type: ExerciseType.cardio,
          categoryId: chest.id,
        ),
        badSettings,
      );
      final rower = await r.exercises.create(
        name: 'Rower',
        type: ExerciseType.cardio,
      );
      await expectLater(
        r.exercises.update(rower.id, name: 'Rower', categoryId: chest.id),
        badSettings,
      );
      await r.exercises.update(rower.id, name: 'Rowing', categoryId: null);
      expect((await r.exercises.byId(rower.id))!.name, 'Rowing');
    });

    test('strength exercises take no fields', () async {
      await expectLater(
        r.exercises.create(
          name: 'Bench',
          cardioFields: const [CardioFieldSpec.preset(CardioPreset.level)],
        ),
        badSettings,
      );
      final bench = await r.exercises.create(name: 'Bench');
      await expectLater(
        r.cardioFields.setPresetEnabled(
          bench.id,
          CardioPreset.level,
          enabled: true,
        ),
        badSettings,
      );
    });

    test('names are unique across exercises and cardio activities', () async {
      await r.exercises.create(name: 'Stairmaster');
      await expectLater(stairmaster(), throwsA(isA<DuplicateNameException>()));
    });

    test('an invalid custom field rolls the whole activity back', () async {
      await expectLater(
        r.exercises.create(
          name: 'Rower',
          type: ExerciseType.cardio,
          cardioFields: const [
            CardioFieldSpec.custom(name: 'Strokes', step: 1),
            CardioFieldSpec.custom(name: 'strokes', step: 1),
          ],
        ),
        badField('duplicate'),
      );
      expect(await r.db.select(r.db.exercises).get(), isEmpty);
      expect(await r.db.select(r.db.cardioFields).get(), isEmpty);
    });
  });

  group('fields (CARDIO-3, CARDIO-4, CARDIO-10)', () {
    /// The fields as comparable values (CardioField has no `==`).
    List<Object?> snapshot(List<CardioField> fields) => [
      for (final f in fields)
        (f.id, f.preset, f.name, f.unit, f.step, f.position, f.hidden),
    ];

    test('a preset is added once, hidden when off, shown again', () async {
      final x = await stairmaster();
      await r.cardioFields.setPresetEnabled(
        x.id,
        CardioPreset.distance,
        enabled: true,
      );
      var fields = await r.cardioFields.fields(x.id);
      // Distance sorts first by the catalog, though added last.
      expect(fields.first.preset, CardioPreset.distance);
      expect(fields.first.position, 4);
      await r.cardioFields.setPresetEnabled(
        x.id,
        CardioPreset.distance,
        enabled: false,
      );
      await r.cardioFields.setPresetEnabled(
        x.id,
        CardioPreset.distance,
        enabled: false,
      );
      fields = await r.cardioFields.fields(x.id);
      expect(fields, hasLength(4), reason: 'never deleted');
      expect(fields.first.hidden, isTrue);
      await r.cardioFields.setPresetEnabled(
        x.id,
        CardioPreset.distance,
        enabled: true,
      );
      expect((await r.cardioFields.fields(x.id)).first.hidden, isFalse);
      // Turning on a preset that never existed while "off" adds nothing.
      await r.cardioFields.setPresetEnabled(
        x.id,
        CardioPreset.heart,
        enabled: false,
      );
      expect(await r.cardioFields.fields(x.id), hasLength(4));
    });

    test('custom fields: add after the others, edit, unique names', () async {
      final x = await stairmaster();
      final steps = await r.cardioFields.addCustom(
        x.id,
        name: ' Steps ',
        step: 10,
      );
      expect((steps.name, steps.unit, steps.position), ('Steps', null, 4));
      expect((await r.cardioFields.fields(x.id)).last.id, steps.id);
      await expectLater(
        r.cardioFields.addCustom(x.id, name: 'FLOORS', step: 1),
        badField('duplicate'),
      );
      await expectLater(
        r.cardioFields.addCustom(x.id, name: 'Watts', step: 2),
        badField('step'),
      );
      // Renaming to its own name in another case is fine.
      await r.cardioFields.updateCustom(
        steps.id,
        name: 'STEPS',
        unit: 'steps',
        step: 5,
      );
      final updated = (await r.cardioFields.fields(x.id)).last;
      expect(
        (updated.name, updated.unit, updated.step),
        ('STEPS', 'steps', 5.0),
      );
      await expectLater(
        r.cardioFields.updateCustom(steps.id, name: 'floors', step: 1),
        badField('duplicate'),
      );
      final level = (await r.cardioFields.fields(x.id)).first;
      await expectLater(
        r.cardioFields.updateCustom(level.id, name: 'Lvl', step: 1),
        badField('kind'),
      );
    });

    test(
      'applyChanges: names swap between custom fields in one save',
      () async {
        final x = await stairmaster();
        final steps = await r.cardioFields.addCustom(
          x.id,
          name: 'Steps',
          step: 1,
        );
        final floors = (await r.cardioFields.fields(
          x.id,
        )).firstWhere((f) => f.name == 'Floors');
        final level = (await r.cardioFields.fields(
          x.id,
        )).firstWhere((f) => f.preset == CardioPreset.level);
        await r.cardioFields.applyChanges(x.id, [
          UpdateCustomField(floors.id, name: 'Steps', unit: 'floors', step: 1),
          UpdateCustomField(steps.id, name: 'floors', step: 5),
          const SetPresetEnabled(CardioPreset.heart, enabled: true),
          SetFieldHidden(level.id, hidden: true),
          const AddCustomField(name: 'Watts', step: 10),
        ]);
        final byId = {
          for (final f in await r.cardioFields.fields(x.id)) f.id: f,
        };
        expect(byId[floors.id]!.name, 'Steps');
        expect(byId[floors.id]!.unit, 'floors');
        expect((byId[steps.id]!.name, byId[steps.id]!.step), ('floors', 5.0));
        expect(byId[level.id]!.hidden, isTrue);
        expect(
          byId.values.where((f) => f.preset == CardioPreset.heart),
          hasLength(1),
        );
        expect(byId.values.where((f) => f.name == 'Watts'), hasLength(1));
        // The swapped names are taken as they are now.
        await expectLater(
          r.cardioFields.addCustom(x.id, name: 'STEPS', step: 1),
          badField('duplicate'),
        );
        final keys = await r.db
            .customSelect(
              'SELECT name_key FROM cardio_fields WHERE kind = ? '
              'ORDER BY name_key',
              variables: [Variable.withString('custom')],
            )
            .get();
        expect(
          [for (final k in keys) k.read<String>('name_key')],
          ['floors', 'steps', 'watts'],
          reason: 'no placeholder key is left behind',
        );
      },
    );

    test('applyChanges: a failing op rolls every change back', () async {
      final x = await stairmaster();
      final steps = await r.cardioFields.addCustom(
        x.id,
        name: 'Steps',
        step: 1,
      );
      final fields = await r.cardioFields.fields(x.id);
      final floors = fields.firstWhere((f) => f.name == 'Floors');
      final level = fields.firstWhere((f) => f.preset == CardioPreset.level);
      final before = snapshot(fields);
      // Both end up as "Rpm": the second rename is refused.
      await expectLater(
        r.cardioFields.applyChanges(x.id, [
          SetFieldHidden(level.id, hidden: true),
          const SetPresetEnabled(CardioPreset.speed, enabled: true),
          UpdateCustomField(floors.id, name: 'Rpm', step: 1),
          UpdateCustomField(steps.id, name: 'rpm', step: 1),
        ]),
        badField('duplicate'),
      );
      expect(snapshot(await r.cardioFields.fields(x.id)), before);
      // A new field clashing with a renamed one is refused the same way.
      await expectLater(
        r.cardioFields.applyChanges(x.id, [
          UpdateCustomField(floors.id, name: 'Watts', step: 1),
          const AddCustomField(name: 'watts', step: 1),
        ]),
        badField('duplicate'),
      );
      expect(snapshot(await r.cardioFields.fields(x.id)), before);
      // Fields of another activity are refused too.
      final rower = await r.exercises.create(
        name: 'Rower',
        type: ExerciseType.cardio,
        cardioFields: const [CardioFieldSpec.custom(name: 'Strokes', step: 1)],
      );
      final rowerFields = await r.cardioFields.fields(rower.id);
      final strokes = rowerFields.single;
      await expectLater(
        r.cardioFields.applyChanges(x.id, [
          UpdateCustomField(floors.id, name: 'Moved', step: 1),
          UpdateCustomField(strokes.id, name: 'Strokes 2', step: 1),
        ]),
        throwsA(isA<NotFoundException>()),
      );
      expect(snapshot(await r.cardioFields.fields(x.id)), before);
      expect(
        snapshot(await r.cardioFields.fields(rower.id)),
        snapshot(rowerFields),
      );
    });

    test('a field of another activity may share a name', () async {
      await stairmaster();
      final rower = await r.exercises.create(
        name: 'Rower',
        type: ExerciseType.cardio,
      );
      await r.cardioFields.addCustom(rower.id, name: 'Floors', step: 1);
    });

    test('the database refuses a mixed preset/custom row and a second '
        'preset', () async {
      final x = await stairmaster();
      await expectLater(
        r.db.customStatement(
          'INSERT INTO cardio_fields (id, exercise_id, kind, preset_key, name, '
          "name_key, step, position) VALUES ('f1', '${x.id}', 'preset', "
          "'speed', 'Speed', 'speed', 1, 9)",
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        r.db.customStatement(
          'INSERT INTO cardio_fields (id, exercise_id, kind, preset_key, '
          "position) VALUES ('f2', '${x.id}', 'preset', 'level', 9)",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('fields are never deleted while values point at them', () async {
      final x = await stairmaster();
      final level = (await r.cardioFields.fields(x.id)).first;
      final draft = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(durationSeconds: 60, values: {level.id: 6}),
        performedAt: at(2026, 10, 12, 16),
      );
      await expectLater(
        r.db.customStatement(
          "DELETE FROM cardio_fields WHERE id = '${level.id}'",
        ),
        throwsA(isA<SqliteException>()),
      );
      expect(draft.cardioValues, {level.id: 6.0});
    });
  });

  group('cardio sessions (CARDIO-6 to CARDIO-8)', () {
    late Exercise x;
    late List<CardioField> fields;
    String id(Object key) =>
        fields.firstWhere((f) => (f.preset ?? f.name) == key).id;

    setUp(() async {
      x = await stairmaster();
      fields = await r.cardioFields.fields(x.id);
    });

    test('a draft is created, updated in place, and finished', () async {
      final first = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 1,
          values: {id(CardioPreset.level): 6},
        ),
        performedAt: at(2026, 10, 12, 16, 0, 120),
        notes: '  warm-up ',
      );
      expect(first.entry.isDraft, isTrue);
      expect(first.entry.notes, 'warm-up');
      expect(first.sets, isEmpty);
      expect(first.cardioFields.map((f) => f.id), fields.map((f) => f.id));

      r.clock.advance(const Duration(minutes: 20));
      final second = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 1200,
          values: {id(CardioPreset.calories): 210, id('Floors'): 40},
        ),
        performedAt: at(2026, 10, 12, 16, 20, 120),
      );
      // The same draft, keeping its own time, notes and createdAt; a value
      // left out is now empty.
      expect(second.entry.id, first.entry.id);
      expect(second.entry.performedAt, first.entry.performedAt);
      expect(second.entry.notes, 'warm-up');
      expect(second.entry.createdAtMillis, first.entry.createdAtMillis);
      expect(
        second.cardio,
        CardioData(
          durationSeconds: 1200,
          values: {id(CardioPreset.calories): 210, id('Floors'): 40},
        ),
      );
      expect(await r.db.select(r.db.entries).get(), hasLength(1));

      await r.entries.finishDraft(second.entry.id);
      final done = (await r.entries.byId(second.entry.id))!;
      expect(done.entry.status, EntryStatus.finished);
      expect(done.entry.durationSeconds, 1200);
    });

    test('rules: duration, ranges, own fields, cardio only', () async {
      Future<void> save(CardioData d) => r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: d,
        performedAt: at(2026, 10, 12, 16),
      );
      await expectLater(
        save(const CardioData(durationSeconds: 0)),
        badValue('duration'),
      );
      await expectLater(
        save(CardioData(durationSeconds: 5, values: {id('Floors'): -1})),
        badValue('range'),
      );
      await expectLater(
        save(const CardioData(durationSeconds: 5, values: {'other': 1})),
        badValue('field'),
      );
      expect(await r.entries.draftFor(x.id), isNull);
      final bench = await r.exercises.create(name: 'Bench');
      await expectLater(
        r.entries.saveCardioDraft(
          exerciseId: bench.id,
          data: const CardioData(durationSeconds: 5),
          performedAt: at(2026, 10, 12, 16),
        ),
        badValue('type'),
      );
      await expectLater(
        r.entries.addDraftSet(
          exerciseId: x.id,
          set: const SetData(reps: 5),
          performedAt: at(2026, 10, 12, 16),
        ),
        throwsA(isA<InvalidSetException>()),
      );
    });

    test('the database refuses a duration under 1 second', () async {
      final draft = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: const CardioData(durationSeconds: 5),
        performedAt: at(2026, 10, 12, 16),
      );
      await expectLater(
        r.db.customStatement(
          'UPDATE entries SET duration_seconds = 0 '
          "WHERE id = '${draft.entry.id}'",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test(
      'prefill comes from the last finished session; drafts never count',
      () async {
        expect(await r.entries.lastFinishedCardio(x.id), isNull);
        Future<String> log(DateTime when, CardioData d) async {
          final draft = await r.entries.saveCardioDraft(
            exerciseId: x.id,
            data: d,
            performedAt: ZonedInstant(when.millisecondsSinceEpoch, 0),
          );
          await r.entries.finishDraft(draft.entry.id);
          return draft.entry.id;
        }

        final older = CardioData(
          durationSeconds: 600,
          values: {id(CardioPreset.level): 5},
        );
        final newer = CardioData(
          durationSeconds: 1500,
          values: {id(CardioPreset.level): 8, id('Floors'): 52},
        );
        await log(DateTime.utc(2026, 10, 10, 9), newer);
        // Logged later but performed earlier: it is not the most recent.
        await log(DateTime.utc(2026, 10, 9, 9), older);
        await r.entries.saveCardioDraft(
          exerciseId: x.id,
          data: const CardioData(durationSeconds: 99),
          performedAt: at(2026, 10, 12, 16),
        );
        expect(await r.entries.lastFinishedCardio(x.id), newer);
      },
    );

    test('edit and delete a finished session', () async {
      final draft = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 600,
          values: {id(CardioPreset.level): 5},
        ),
        performedAt: at(2026, 10, 12, 16),
      );
      await r.entries.finishDraft(draft.entry.id);
      final edited = CardioData(
        durationSeconds: 900,
        values: {id('Floors'): 30},
      );
      await r.entries.updateFinishedCardio(
        draft.entry.id,
        performedAt: at(2026, 10, 12, 15, 30, 60),
        notes: 'edited',
        data: edited,
      );
      final read = (await r.entries.byId(draft.entry.id))!;
      expect(read.cardio, edited);
      expect(read.entry.notes, 'edited');
      expect(read.entry.performedAt, at(2026, 10, 12, 15, 30, 60));
      // A strength edit can't be applied to a cardio session.
      await expectLater(
        r.entries.updateFinished(
          draft.entry.id,
          performedAt: at(2026, 10, 12, 16),
          notes: null,
          sets: const [SetData(reps: 5)],
        ),
        throwsA(isA<InvalidSetException>()),
      );
      await r.entries.deleteEntry(draft.entry.id);
      expect(await r.db.select(r.db.cardioValues).get(), isEmpty);
    });

    test('discarding or expiring a draft removes its values', () async {
      final draft = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 60,
          values: {id(CardioPreset.level): 5},
        ),
        performedAt: at(2026, 10, 12, 16),
      );
      await r.entries.discardDraft(draft.entry.id);
      expect(await r.db.select(r.db.cardioValues).get(), isEmpty);
      await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 60,
          values: {id(CardioPreset.level): 5},
        ),
        performedAt: at(2026, 10, 12, 16),
      );
      r.clock.advance(const Duration(days: 8));
      expect(await r.entries.purgeExpiredDrafts(retentionDays: 7), 1);
      expect(await r.db.select(r.db.cardioValues).get(), isEmpty);
    });

    test('a hidden field keeps its values in history', () async {
      final draft = await r.entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(
          durationSeconds: 60,
          values: {id(CardioPreset.level): 5},
        ),
        performedAt: at(2026, 10, 12, 16),
      );
      await r.entries.finishDraft(draft.entry.id);
      await r.cardioFields.setHidden(id(CardioPreset.level), hidden: true);
      final read = (await r.entries.byId(draft.entry.id))!;
      expect(read.cardioValues, {id(CardioPreset.level): 5.0});
      expect(read.cardioFields.first.hidden, isTrue);
    });

    test('strength entries load as before, with no cardio data', () async {
      final bench = await r.exercises.create(name: 'Bench');
      final d = await r.entries.addDraftSet(
        exerciseId: bench.id,
        set: const SetData(reps: 5, weightKg: 60),
        performedAt: at(2026, 10, 12, 16),
      );
      expect(d.entry.durationSeconds, isNull);
      expect(d.cardio, isNull);
      expect(d.cardioFields, isEmpty);
    });
  });

  group('routine completions (ROUT-16)', () {
    test('stored with the name as it was; the routine may go', () async {
      final bench = await r.exercises.create(name: 'Bench');
      final routine = await r.routines.create(
        name: 'Push day',
        exerciseIds: [bench.id],
      );
      final c = await r.completions.add(
        routineId: routine.id,
        routineName: 'Push day',
        startedAtMillis: at(2026, 10, 12, 8).utcMillis,
        finishedAt: at(2026, 10, 12, 9, 0, 120),
      );
      await r.routines.update(
        routine.id,
        name: 'Push day v2',
        exerciseIds: [bench.id],
      );
      var read = (await r.completions.latestContaining(
        at(2026, 10, 12, 8, 30).utcMillis,
      ))!;
      expect(
        (read.id, read.routineId, read.routineName),
        (c.id, routine.id, 'Push day'),
      );
      await r.routines.delete(routine.id);
      read = (await r.completions.latestContaining(
        at(2026, 10, 12, 8, 30).utcMillis,
      ))!;
      expect((read.routineId, read.routineName), (null, 'Push day'));
    });

    test('the window includes both ends; the most recent wins', () async {
      Future<RoutineCompletion> add(String name, int startH, int endH) =>
          r.completions.add(
            routineId: null,
            routineName: name,
            startedAtMillis: at(2026, 10, 12, startH).utcMillis,
            finishedAt: at(2026, 10, 12, endH),
          );
      await add('Morning', 6, 8);
      await add('Long', 5, 10);
      Future<String?> at_(int h, [int m = 0]) async =>
          (await r.completions.latestContaining(
            at(2026, 10, 12, h, m).utcMillis,
          ))?.routineName;
      expect(await at_(6), 'Long');
      expect(await at_(10), 'Long');
      expect(await at_(4, 59), isNull);
      expect(await at_(10, 1), isNull);
    });

    test('by local finish date, newest first, live', () async {
      // 23:30 UTC on the 11th is 01:30 on the 12th at +2 h.
      await r.completions.add(
        routineId: null,
        routineName: 'Late',
        startedAtMillis: at(2026, 10, 11, 22).utcMillis,
        finishedAt: at(2026, 10, 11, 23, 30, 120),
      );
      await r.completions.add(
        routineId: null,
        routineName: 'Day before',
        startedAtMillis: at(2026, 10, 11, 8).utcMillis,
        finishedAt: at(2026, 10, 11, 9, 0, 120),
      );
      final stream = r.completions.watchForLocalDates(
        LocalDate(2026, 10, 12),
        LocalDate(2026, 10, 12),
      );
      final emissions = <List<String>>[];
      final sub = stream.listen(
        (l) => emissions.add([for (final c in l) c.routineName]),
      );
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await r.completions.add(
        routineId: null,
        routineName: 'Evening',
        startedAtMillis: at(2026, 10, 12, 17).utcMillis,
        finishedAt: at(2026, 10, 12, 18, 0, 120),
      );
      await pumpEventQueue();
      expect(emissions.first, ['Late']);
      expect(emissions.last, ['Evening', 'Late']);
    });

    test('the latest containing an instant, live (HOME-2\')', () async {
      final anchor = at(2026, 10, 12, 9).utcMillis;
      final emissions = <String?>[];
      final sub = r.completions
          .watchLatestContaining(anchor)
          .listen((c) => emissions.add(c?.routineName));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await r.completions.add(
        routineId: null,
        routineName: 'Core day',
        startedAtMillis: at(2026, 10, 12, 8).utcMillis,
        finishedAt: at(2026, 10, 12, 10),
      );
      await pumpEventQueue();
      expect(emissions, [null, 'Core day']);
    });
  });

  group('week start (STREAK-14, STREAK-15)', () {
    test('Saturday is stored under the same key and read back', () async {
      await r.settings.setWeekStart(WeekStart.sat);
      expect((await r.settings.load()).weekStart, WeekStart.sat);
      final row = await (r.db.select(
        r.db.settings,
      )..where((s) => s.key.equals('weekStart'))).getSingle();
      expect(row.value, 'sat');
    });

    test('a sprint 3 streakBannerWeek key left behind is ignored', () async {
      // The banner is gone (STREAK-16); its stored week stays harmless.
      await r.db
          .into(r.db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'streakBannerWeek',
              value: '2026-10-12',
            ),
          );
      expect((await r.settings.load()).weekStart, WeekStart.defaultValue);
    });
  });
}
