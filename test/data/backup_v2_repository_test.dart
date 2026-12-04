import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_test.dart' show fixture;
import '../domain/backup_v2_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Version 2 backups against the version 3 database (EXPORT_FORMAT v3:
/// version 1 and 2 files keep importing).
void main() {
  test('the sprint 2 export imports into a v3 database intact', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV2()));

    final b = (await r.exercises.byId(bench))!;
    expect((b.restSeconds, b.weightUnit), (150, WeightUnit.lb));
    expect((await r.exercises.byId(wrist))!.hidden, isTrue);
    final c = await counts(r.db);
    expect(c, {
      'categories': 2,
      'exercises': 3,
      'entries': 3,
      'sets': 5,
      'body_measurements': 1,
      'body_measurement_values': 2,
      'routines': 1,
      'routine_items': 3,
      'cardio_fields': 0,
      'cardio_values': 0,
      'routine_completions': 0,
      'cardio_session_intervals': 0,
      'cardio_interval_values': 0,
    });
    final session =
        (await r.entries.watchFinishedForExercise(bench).first).single;
    expect(session.entry.notes, 'Felt strong');
    expect(session.entry.durationSeconds, isNull);
    expect(session.setData, const [
      SetData(reps: 8, weightKg: 39.916128),
      SetData(reps: 6, weightKg: 0),
    ]);

    final routine = (await r.routines.byId(push))!;
    expect(routine.name, 'Push day');
    expect(routine.exerciseIds, [bench, pullUp, wrist]);
  });

  test('the sprint 2 cardio fixture is refused and nothing is written', () {
    expect(
      () => BackupCodec.decode(fixtureV2Cardio()),
      throwsA(isA<InvalidBackupException>()),
    );
  });

  test(
    'importing the same file twice changes nothing the second time',
    () async {
      final r = TestRepos();
      await r.backup.apply(await planFor(r, fixtureV2()));
      final before = await counts(r.db);
      final again = await planFor(r, fixtureV2());
      expect(again.isEmpty, isTrue);
      await r.backup.apply(again);
      expect(await counts(r.db), before);
    },
  );

  test('a v2 file exported again (now as v4) round-trips', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV2()));
    final text = await exportText(a);
    expect(text, contains('"schemaVersion": 6'));
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await exportText(b), text);
  });

  test('a merge by name never overwrites rest time or unit', () async {
    final r = TestRepos();
    final mine = await r.exercises.create(
      name: 'bench press',
      restSeconds: 60,
      weightUnit: WeightUnit.kg,
    );
    await r.backup.apply(await planFor(r, fixtureV2()));
    final b = (await r.exercises.byId(mine.id))!;
    expect((b.restSeconds, b.weightUnit), (60, WeightUnit.kg));
    // The routine points at the merged exercise.
    expect((await r.routines.byId(push))!.exerciseIds, [
      mine.id,
      pullUp,
      wrist,
    ]);
  });

  test('a version 1 export imports into a version 3 database', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixture()));
    final all = await r.db.select(r.db.exercises).get();
    expect(all, hasLength(3));
    for (final x in all) {
      expect(
        (x.restSeconds, x.weightUnit, x.cardioMetrics),
        (null, null, null),
      );
    }
    expect(await r.db.select(r.db.routines).get(), isEmpty);
    final entries = await r.db.select(r.db.entries).get();
    expect(entries.map((e) => e.durationSeconds), everyElement(isNull));
  });

  test('a failed import leaves the database unchanged', () async {
    final r = TestRepos();
    await r.exercises.create(name: 'Squat');
    final before = await counts(r.db);
    final good = await planFor(r, fixtureV2());
    // A routine pointing at an exercise that exists nowhere breaks the
    // foreign key at the very end of the transaction.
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
      routines: const [
        Routine(
          id: 'broken',
          name: 'Broken',
          createdAtMillis: 0,
          exerciseIds: ['missing'],
        ),
      ],
    );
    await expectLater(r.backup.apply(broken), throwsA(anything));
    expect(await counts(r.db), before);
  });
}
