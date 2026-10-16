import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../features/history_test.dart' show finished;
import '../helpers/test_db.dart';

/// Phase S8: the active routine run on SQLite (ROUT-4 to ROUT-13).
void main() {
  late TestRepos r;
  late Map<String, Exercise> ex;
  late Routine push;
  final start = at(2026, 10, 12, 15, 0, 120); // 17:00 local
  const set = SetData(reps: 8, weightKg: 40);

  setUp(() async {
    r = TestRepos(now: DateTime.utc(2026, 10, 12, 15));
    ex = {
      for (final n in ['bench', 'incline', 'fly', 'dips', 'pec'])
        n: await r.exercises.create(name: n),
    };
    push = await r.routines.create(
      name: 'Push day',
      exerciseIds: [ex['bench']!.id, ex['incline']!.id, ex['fly']!.id],
    );
  });
  tearDown(() => r.db.close());

  String id(String n) => ex[n]!.id;

  test('start copies the routine in order; no run before', () async {
    expect(await r.runs.active(), isNull);
    await r.runs.start(push.id, at: start);
    final a = (await r.runs.active())!;
    expect(a.routineName, 'Push day');
    expect(
      [for (final i in a.run.items) i.exerciseId],
      [id('bench'), id('incline'), id('fly')],
    );
    expect(a.run.startedAt, start);
    expect(a.done, isEmpty);
  });

  test('at most one run (ROUT-4)', () async {
    await r.runs.start(push.id, at: start);
    expect(
      () => r.runs.start(push.id, at: start),
      throwsA(isA<RunActiveException>()),
    );
  });

  test('hidden exercises are left out at the start (ROUT-3)', () async {
    await r.exercises.setHidden(id('incline'), hidden: true);
    await r.runs.start(push.id, at: start);
    final a = (await r.runs.active())!;
    expect(
      [for (final i in a.run.items) i.exerciseId],
      [id('bench'), id('fly')],
    );
  });

  test('done comes from entries finished since the start; drafts count '
      'their sets', () async {
    // Finished before the run: not done.
    r.clock.set(DateTime.utc(2026, 10, 12, 14));
    await finished(r, ex['incline']!, at(2026, 10, 12, 14), [set]);
    r.clock.set(DateTime.utc(2026, 10, 12, 15));
    await r.runs.start(push.id, at: start);
    r.clock.advance(const Duration(minutes: 10));
    await finished(r, ex['bench']!, at(2026, 10, 12, 15, 5), [set, set]);
    await r.entries.addDraftSet(
      exerciseId: id('fly'),
      set: set,
      performedAt: at(2026, 10, 12, 15, 20),
    );
    final a = (await r.runs.active())!;
    expect(a.done, {id('bench')});
    expect(a.draftSets, {id('fly'): 1});
    expect(a.doneSets, {
      id('bench'): [set, set],
    });
    expect(
      a.lastFinishedAtMillis,
      DateTime.utc(2026, 10, 12, 15, 10).millisecondsSinceEpoch,
    );
  });

  test('skip and undo (ROUT-6)', () async {
    await r.runs.start(push.id, at: start);
    var item = (await r.runs.active())!.run.items[2];
    await r.runs.setSkipped(item.id, skipped: true);
    item = (await r.runs.active())!.run.items[2];
    expect(item.skipped, isTrue);
    await r.runs.setSkipped(item.id, skipped: false);
    expect((await r.runs.active())!.run.items[2].skipped, isFalse);
  });

  test('swap keeps the original; again keeps it; back clears it '
      '(ROUT-7)', () async {
    await r.runs.start(push.id, at: start);
    final item = (await r.runs.active())!.run.items[2]; // fly
    await r.runs.swap(item.id, id('dips'));
    var now = (await r.runs.active())!.run.items[2];
    expect((now.exerciseId, now.originalExerciseId), (id('dips'), id('fly')));
    await r.runs.swap(item.id, id('pec'));
    now = (await r.runs.active())!.run.items[2];
    expect((now.exerciseId, now.originalExerciseId), (id('pec'), id('fly')));
    await r.runs.swap(item.id, id('fly'));
    now = (await r.runs.active())!.run.items[2];
    expect((now.exerciseId, now.swapped), (id('fly'), false));
  });

  test('swap refuses an exercise already in the run and a done item', () async {
    await r.runs.start(push.id, at: start);
    final items = (await r.runs.active())!.run.items;
    expect(
      () => r.runs.swap(items[2].id, id('bench')),
      throwsA(isA<InvalidRunException>()),
    );
    r.clock.advance(const Duration(minutes: 5));
    await finished(r, ex['bench']!, at(2026, 10, 12, 15, 5), [set]);
    expect(
      () => r.runs.swap(items[0].id, id('dips')),
      throwsA(isA<InvalidRunException>()),
    );
  });

  test('add appends a run-only item (ROUT-8)', () async {
    await r.runs.start(push.id, at: start);
    await r.runs.add(id('dips'));
    final last = (await r.runs.active())!.run.items.last;
    expect(
      (last.exerciseId, last.position, last.source),
      (id('dips'), 4, RunItemSource.added),
    );
    expect(() => r.runs.add(id('dips')), throwsA(isA<InvalidRunException>()));
  });

  test('finish ends the run; entries stay; routine as it was', () async {
    await r.runs.start(push.id, at: start);
    r.clock.advance(const Duration(minutes: 5));
    await finished(r, ex['bench']!, at(2026, 10, 12, 15, 5), [set]);
    await r.runs.finish();
    expect(await r.runs.active(), isNull);
    expect((await r.routines.byId(push.id))!.exerciseIds, push.exerciseIds);
    expect(await r.entries.lastFinishedSets(id('bench')), [set]);
  });

  test('finish and update replaces the routine list (ROUT-9)', () async {
    await r.runs.start(push.id, at: start);
    await r.runs.finish(updateRoutineTo: [id('dips'), id('bench')]);
    expect((await r.routines.byId(push.id))!.exerciseIds, [
      id('dips'),
      id('bench'),
    ]);
  });

  test('a routine deleted during the run: the run goes on, nameless', () async {
    await r.runs.start(push.id, at: start);
    await r.routines.delete(push.id);
    final a = (await r.runs.active())!;
    expect((a.run.routineId, a.routineName), (null, null));
    await r.runs.finish(updateRoutineTo: [id('bench')]); // nothing to update
    expect(await r.runs.active(), isNull);
  });

  test('discarded after 12 idle hours, entries kept (ROUT-10)', () async {
    await r.runs.start(push.id, at: start);
    r.clock.advance(const Duration(hours: 1));
    await finished(r, ex['bench']!, at(2026, 10, 12, 16), [set]);
    final last = DateTime.utc(2026, 10, 12, 16).millisecondsSinceEpoch;
    const h = 3600 * 1000;
    expect(
      await r.runs.discardIfExpired(nowMillis: last + 12 * h - 1),
      isFalse,
    );
    expect(await r.runs.active(), isNotNull);
    expect(await r.runs.discardIfExpired(nowMillis: last + 12 * h), isTrue);
    expect(await r.runs.active(), isNull);
    expect(await r.entries.lastFinishedSets(id('bench')), [set]);
  });

  test('watchActive follows skips and finished entries', () async {
    await r.runs.start(push.id, at: start);
    final stream = r.runs.watchActive();
    final first = await stream.first;
    expect(first!.done, isEmpty);
    r.clock.advance(const Duration(minutes: 5));
    await finished(r, ex['bench']!, at(2026, 10, 12, 15, 5), [set]);
    final next = await r.runs.watchActive().first;
    expect(next!.done, {id('bench')});
  });
}
