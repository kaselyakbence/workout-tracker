import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_test.dart' show fixture;
import '../domain/backup_v2_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 2 against the database (EXPORT_FORMAT v2 "Properties
/// that MUST hold").
void main() {
  test('the version 2 fixture imports with everything intact', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV2()));

    final b = (await r.exercises.byId(bench))!;
    expect((b.restSeconds, b.weightUnit), (120, WeightUnit.lb));
    final s = (await r.exercises.byId(stairs))!;
    expect(s.type, ExerciseType.cardio);
    expect(s.cardioMetrics, [CardioMetric.level, CardioMetric.calories]);

    final cardio = (await r.entries.byId(
      '7a2d0c6e-1b4e-4a0e-9d57-3f1f4b6a0202',
    ))!;
    expect(cardio.sets, isEmpty);
    expect(
      [for (final i in cardio.intervals) i.data.durationSeconds],
      [1200, 300],
    );
    expect(cardio.intervals.last.data.heartRateBpm, 142);

    final routine = (await r.routines.byId(push))!;
    expect(routine.name, 'Push day');
    expect(routine.exerciseIds, [bench, stairs]);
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

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV2()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await exportText(b), text);
  });

  test('a merge by name never overwrites rest time, unit or metrics', () async {
    final r = TestRepos();
    final mine = await r.exercises.create(
      name: 'bench press',
      restSeconds: 60,
      weightUnit: WeightUnit.kg,
    );
    final rower = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioMetrics: const [CardioMetric.distance],
    );
    await r.backup.apply(await planFor(r, fixtureV2()));
    final b = (await r.exercises.byId(mine.id))!;
    expect((b.restSeconds, b.weightUnit), (60, WeightUnit.kg));
    expect((await r.exercises.byId(rower.id))!.cardioMetrics, [
      CardioMetric.distance,
    ]);
    // The routine points at the merged exercises.
    expect((await r.routines.byId(push))!.exerciseIds, [mine.id, rower.id]);
  });

  test('a version 1 export imports into a version 2 database', () async {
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
