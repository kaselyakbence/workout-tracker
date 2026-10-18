import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_v3_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 3 against the database (EXPORT_FORMAT v3 "Properties
/// that MUST hold").
void main() {
  test('the version 3 fixture imports with everything intact', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV3()));

    expect(await counts(r.db), {
      'categories': 2,
      'exercises': 4,
      'entries': 3,
      'sets': 2,
      'body_measurements': 1,
      'body_measurement_values': 1,
      'routines': 1,
      'routine_items': 2,
      'cardio_fields': 8,
      'cardio_values': 7,
      'routine_completions': 3,
    });

    final fields = await r.cardioFields.fields(stairs);
    expect(
      [for (final f in fields) f.preset ?? f.name],
      [CardioPreset.level, CardioPreset.heart, CardioPreset.calories, 'Floors'],
    );
    expect(fields[1].hidden, isTrue);

    final session = (await r.entries.byId(v3(202)))!;
    expect(session.sets, isEmpty);
    expect(
      session.cardio,
      CardioData(
        durationSeconds: 1500,
        values: {level: 8, heart: 142, calories: 280, floors: 52},
      ),
    );
    expect(session.cardioFields.map((f) => f.id), [
      level,
      heart,
      calories,
      floors,
    ]);
    expect((await r.exercises.byId(treadmill))!.hidden, isTrue);

    final completions = await r.completions
        .watchForLocalDates(LocalDate(2026, 9, 1), LocalDate(2026, 10, 31))
        .first;
    expect(
      [for (final c in completions) (c.routineName, c.routineId)],
      [('Core day', coreDay), ('Old legs', null), ('Deleted day', null)],
    );
  });

  test(
    'importing the same file twice changes nothing the second time',
    () async {
      final r = TestRepos();
      await r.backup.apply(await planFor(r, fixtureV3()));
      final before = await counts(r.db);
      final again = await planFor(r, fixtureV3());
      expect(again.isEmpty, isTrue);
      expect(again.cardioFields, isEmpty);
      expect(again.skippedItems, 14);
      await r.backup.apply(again);
      expect(await counts(r.db), before);
    },
  );

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV3()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await exportText(b), text);
  });

  test('data made in the app round-trips: fields, sessions, completions, '
      'drafts left out', () async {
    final a = TestRepos();
    final rower = await a.exercises.create(
      name: 'Rower',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.calories),
        CardioFieldSpec.custom(name: 'Strokes', unit: 'spm', step: 1),
        CardioFieldSpec.preset(CardioPreset.distance),
      ],
    );
    final fields = await a.cardioFields.fields(rower.id);
    await a.cardioFields.setPresetEnabled(
      rower.id,
      CardioPreset.calories,
      enabled: false,
    );
    final data = CardioData(
      durationSeconds: 754,
      values: {fields[0].id: 2000.5, fields[2].id: 24},
    );
    final draft = await a.entries.saveCardioDraft(
      exerciseId: rower.id,
      data: data,
      performedAt: at(2026, 10, 12, 15, 0, 120),
    );
    await a.entries.finishDraft(draft.entry.id);
    // A new draft is never exported.
    await a.entries.saveCardioDraft(
      exerciseId: rower.id,
      data: const CardioData(durationSeconds: 5),
      performedAt: at(2026, 10, 12, 16, 0, 120),
    );
    final routine = await a.routines.create(
      name: 'Row day',
      exerciseIds: [rower.id],
    );
    await a.completions.add(
      routineId: routine.id,
      routineName: 'Row day',
      startedAtMillis: at(2026, 10, 12, 14, 55).utcMillis,
      finishedAt: at(2026, 10, 12, 15, 30, 120),
    );

    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    final session = (await b.entries.byId(draft.entry.id))!;
    expect(session.entry.status, EntryStatus.finished);
    expect(session.cardio, data);
    final fieldsB = await b.cardioFields.fields(rower.id);
    expect(
      [for (final f in fieldsB) (f.id, f.preset, f.name, f.unit, f.hidden)],
      [
        for (final f in await a.cardioFields.fields(rower.id))
          (f.id, f.preset, f.name, f.unit, f.hidden),
      ],
    );
    expect(await b.entries.draftFor(rower.id), isNull);
    final completion = (await b.completions.latestContaining(
      at(2026, 10, 12, 15, 10).utcMillis,
    ))!;
    expect(
      (completion.routineId, completion.routineName),
      (routine.id, 'Row day'),
    );
    expect(await exportText(b), text);
  });

  test('merging never overwrites an existing activity\'s fields; missing '
      'fields are added hidden and keep their values', () async {
    final r = TestRepos();
    final mine = await r.exercises.create(
      name: 'stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.custom(name: 'FLOORS', unit: 'fl', step: 5),
      ],
    );
    final before = await r.cardioFields.fields(mine.id);
    await r.backup.apply(await planFor(r, fixtureV3()));

    final after = await r.cardioFields.fields(mine.id);
    expect(after.take(1).single.id, before[0].id);
    final floorsField = after.firstWhere((f) => f.isCustom);
    // The existing custom field keeps its own name, unit and step.
    expect(
      (floorsField.id, floorsField.name, floorsField.unit, floorsField.step),
      (before[1].id, 'FLOORS', 'fl', 5.0),
    );
    expect(after.where((f) => f.hidden).map((f) => f.preset), [
      CardioPreset.heart,
      CardioPreset.calories,
    ]);
    // The imported session belongs to my activity, every value kept.
    final session = (await r.entries.byId(v3(202)))!;
    expect(session.exercise.id, mine.id);
    expect(session.cardioValues, {
      before[0].id: 8.0,
      heart: 142.0,
      calories: 280.0,
      before[1].id: 52.0,
    });
    expect(await r.db.select(r.db.exercises).get(), hasLength(4));
  });

  test('a failed import leaves the database unchanged', () async {
    final r = TestRepos();
    await r.exercises.create(name: 'Squat');
    final before = await counts(r.db);
    final good = await planFor(r, fixtureV3());
    // Drop the fields: the cardio values then break their foreign key at
    // the end of the transaction.
    final broken = ImportPlan(
      categories: good.categories,
      exercises: good.exercises,
      entries: good.entries,
      measurements: good.measurements,
      categoryCount: good.categoryCount,
      exerciseCount: good.exerciseCount,
      entryCount: good.entryCount,
      setCount: good.setCount,
      measurementCount: good.measurementCount,
      renamed: good.renamed,
      routines: good.routines,
      completions: good.completions,
    );
    await expectLater(r.backup.apply(broken), throwsA(anything));
    expect(await counts(r.db), before);
  });
}
