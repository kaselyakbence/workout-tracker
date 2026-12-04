import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_v3_test.dart' show v3;
import '../domain/backup_v5_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 5 against the database (sprint 8, Y4): timed exercises,
/// Use weight, the time goal and time sets survive an import and an export.
void main() {
  test('the version 5 fixture imports with Count, Use weight, the goal and '
      'the time sets', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV5()));

    final p = (await r.exercises.byId(plank))!;
    final w = (await r.exercises.byId(weightedPlank))!;
    final u = (await r.exercises.byId(pullUp))!;
    expect(
      (p.type, p.useWeight, p.timeGoalSeconds),
      (ExerciseType.timed, false, 60),
    );
    expect(
      (w.type, w.useWeight, w.timeGoalSeconds),
      (ExerciseType.timed, true, 0),
    );
    expect((u.type, u.useWeight), (ExerciseType.repsOnly, true));

    final held = (await r.entries.byId(v3(212)))!;
    expect(held.setData, const [
      SetData.timed(durationSeconds: 40, weightKg: 10),
      SetData.timed(durationSeconds: 30, weightKg: 12.5),
      SetData.timed(durationSeconds: 50),
    ]);
    expect([for (final s in held.sets) s.durationSeconds], [40, 30, 50]);
  });

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV5()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await exportText(b), text);
  });

  test(
    'importing the same file twice changes nothing the second time',
    () async {
      final r = TestRepos();
      await r.backup.apply(await planFor(r, fixtureV5()));
      final before = await counts(r.db);
      final again = await planFor(r, fixtureV5());
      expect(again.isEmpty, isTrue);
      await r.backup.apply(again);
      expect(await counts(r.db), before);
    },
  );

  test('data made in the app round-trips: a timed exercise, its goal and a '
      'weighted hold', () async {
    final a = TestRepos();
    final x = await a.exercises.create(
      name: 'Weighted Plank',
      type: ExerciseType.timed,
      useWeight: true,
      timeGoalSeconds: 45,
    );
    await a.exercises.setTimeGoal(x.id, 50);
    final d = await a.entries.addDraftSet(
      exerciseId: x.id,
      set: const SetData.timed(durationSeconds: 47, weightKg: 7.5),
      performedAt: at(2026, 10, 12, 15, 0, 120),
    );
    await a.entries.finishDraft(d.entry.id);
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    final copy = (await b.exercises.byId(x.id))!;
    expect(
      (copy.type, copy.useWeight, copy.timeGoalSeconds),
      (ExerciseType.timed, true, 50),
    );
    expect((await b.entries.byId(d.entry.id))!.setData, const [
      SetData.timed(durationSeconds: 47, weightKg: 7.5),
    ]);
  });
}
