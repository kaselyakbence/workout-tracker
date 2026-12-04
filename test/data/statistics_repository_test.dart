import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/statistics.dart';

import '../helpers/test_db.dart';

/// Statistics queries (phase T7, STATS-4, STATS-6): SQL aggregates over
/// finished entries in a local-date window.
void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

  Future<String> finished(
    Exercise x,
    ZonedInstant when, [
    List<SetData> sets = const [SetData(reps: 8, weightKg: 40)],
  ]) async {
    EntryDetail? e;
    for (final s in sets) {
      e = await r.entries.addDraftSet(
        exerciseId: x.id,
        set: s,
        performedAt: when,
      );
    }
    await r.entries.finishDraft(e!.entry.id);
    return e.entry.id;
  }

  Future<WindowStats> window(LocalDate from, LocalDate to) =>
      r.statistics.watchWindow(from, to).first;

  test('totals: sets, reps and volume in the window only', () async {
    final bench = await r.exercises.create(name: 'Bench Press');
    final dips = await r.exercises.create(
      name: 'Dips',
      type: ExerciseType.repsOnly,
    );
    await finished(bench, at(2026, 10, 12, 10), const [
      SetData(reps: 8, weightKg: 40),
      SetData(reps: 6, weightKg: 45.5),
    ]);
    await finished(dips, at(2026, 10, 12, 11), const [
      SetData(reps: 12),
      SetData(reps: 10),
    ]);
    // Outside the window.
    await finished(bench, at(2026, 9, 1, 10));
    // A draft never counts.
    await r.entries.addDraftSet(
      exerciseId: bench.id,
      set: const SetData(reps: 1, weightKg: 100),
      performedAt: at(2026, 10, 12, 16),
    );

    final w = await window(d(2026, 10, 5), d(2026, 10, 18));
    expect(w.sets, 4);
    expect(w.reps, 36);
    expect(w.volumeKg, closeTo(8 * 40 + 6 * 45.5, 1e-9));
  });

  test('the window uses local dates (TIME-3)', () async {
    final bench = await r.exercises.create(name: 'Bench Press');
    // 23:30 UTC on Sun 4 Oct is Mon 5 Oct at +02:00.
    await finished(bench, at(2026, 10, 4, 23, 30, 120));
    expect((await window(d(2026, 10, 5), d(2026, 10, 5))).sets, 1);
    expect((await window(d(2026, 10, 4), d(2026, 10, 4))).sets, 0);
  });

  test('an empty window is all zeros', () async {
    final w = await window(d(2026, 10, 5), d(2026, 10, 18));
    expect((w.sets, w.reps, w.volumeKg), (0, 0, 0.0));
    expect(w.exercises, isEmpty);
    expect(w.categories, isEmpty);
  });

  test('ranking counts sessions; hidden items count; cardio by name, never '
      'in categories (STATS-6, A43)', () async {
    final abs = await r.categories.create('Abs');
    final chest = await r.categories.create('Chest');
    final ab = await r.exercises.create(name: 'Ab Machine', categoryId: abs.id);
    final halo = await r.exercises.create(
      name: 'Kettlebell Halo',
      categoryId: abs.id,
    );
    final bench = await r.exercises.create(
      name: 'Bench Press',
      categoryId: chest.id,
    );
    final loose = await r.exercises.create(name: 'Farmer Walk');
    final stair = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
    );
    await finished(ab, at(2026, 10, 6, 10));
    await finished(ab, at(2026, 10, 7, 10));
    await finished(halo, at(2026, 10, 7, 10, 20));
    await finished(bench, at(2026, 10, 8, 10));
    await finished(loose, at(2026, 10, 8, 10, 20));
    final draft = await r.entries.saveCardioDraft(
      exerciseId: stair.id,
      data: const CardioData(durationSeconds: 1500),
      performedAt: at(2026, 10, 9, 10),
    );
    await r.entries.finishDraft(draft.entry.id);
    await r.exercises.setHidden(halo.id, hidden: true);
    await r.categories.setHidden(chest.id, hidden: true);

    final w = await window(d(2026, 10, 5), d(2026, 10, 11));
    expect(
      {for (final e in w.exercises) e.name: e.count},
      {
        'Ab Machine': 2,
        'Kettlebell Halo': 1,
        'Bench Press': 1,
        'Farmer Walk': 1,
        'Stairmaster': 1,
      },
    );
    expect(
      {for (final c in w.categories) c.name: c.count},
      {'Abs': 3, 'Chest': 1},
    );
    // Cardio adds no sets.
    expect(w.sets, 5);
  });

  test('instants: finished entries only, oldest first, live', () async {
    final bench = await r.exercises.create(name: 'Bench Press');
    final b = await finished(bench, at(2026, 10, 12, 10));
    final a = await finished(bench, at(2026, 10, 5, 10, 0, 120));
    await r.entries.addDraftSet(
      exerciseId: bench.id,
      set: const SetData(reps: 1, weightKg: 20),
      performedAt: at(2026, 10, 12, 16),
    );
    final list = await r.statistics.finishedInstants();
    expect(list.map((e) => e.id), [a, b]);
    expect(list.first.at, at(2026, 10, 5, 10, 0, 120));
    expect(await r.statistics.watchFinishedInstants().first, list);
  });

  test('a window with only reps-only sets: volume 0, reps counted', () async {
    final dips = await r.exercises.create(
      name: 'Dips',
      type: ExerciseType.repsOnly,
    );
    await finished(dips, at(2026, 10, 12, 10), const [
      SetData(reps: 12),
      SetData(reps: 10),
    ]);
    final w = await window(d(2026, 10, 5), d(2026, 10, 18));
    expect(w.sets, 2);
    expect(w.reps, 22);
    expect(w.volumeKg, isA<double>());
    expect(w.volumeKg, 0.0);
  });

  test('time sets count as sets, with no reps and no volume (PR-17)', () async {
    final bench = await r.exercises.create(name: 'Bench Press');
    final plank = await r.exercises.create(
      name: 'Weighted Plank',
      type: ExerciseType.timed,
      useWeight: true,
    );
    await finished(bench, at(2026, 10, 12, 10));
    await finished(plank, at(2026, 10, 12, 11), const [
      SetData.timed(durationSeconds: 45, weightKg: 10),
      SetData.timed(durationSeconds: 60),
    ]);
    final w = await window(d(2026, 10, 5), d(2026, 10, 18));
    expect(w.sets, 3);
    expect(w.reps, 8);
    expect(w.volumeKg, closeTo(8 * 40, 1e-9));
  });
}
