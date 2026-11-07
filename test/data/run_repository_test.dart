import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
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
    await r.runs.finish(at: at(2026, 10, 12, 15, 10, 120));
    expect(await r.runs.active(), isNull);
    expect((await r.routines.byId(push.id))!.exerciseIds, push.exerciseIds);
    expect(await r.entries.lastFinishedSets(id('bench')), [set]);
  });

  test('finish and update replaces the routine list (ROUT-9)', () async {
    await r.runs.start(push.id, at: start);
    await r.runs.finish(at: start, updateRoutineTo: [id('dips'), id('bench')]);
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
    await finished(r, ex['bench']!, start, [set]);
    // Nothing to update, and no name left to record (DECISIONS, T6).
    expect(
      await r.runs.finish(at: start, updateRoutineTo: [id('bench')]),
      isNull,
    );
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

  group('an expired run records a completion (RC-1, RC-2)', () {
    const h = 3600 * 1000;

    test('dated the day of the last finished exercise', () async {
      await r.runs.start(push.id, at: start);
      r.clock.advance(const Duration(minutes: 20));
      await finished(r, ex['bench']!, at(2026, 10, 12, 15, 20, 120), [set]);
      r.clock.advance(const Duration(minutes: 40));
      await finished(r, ex['fly']!, at(2026, 10, 12, 16, 0, 120), [set]);
      // 06:00 local the next morning.
      final last = DateTime.utc(2026, 10, 12, 16).millisecondsSinceEpoch;
      expect(await r.runs.discardIfExpired(nowMillis: last + 12 * h), isTrue);
      expect(await r.runs.active(), isNull);

      final c = (await r.completions.latestContaining(last))!;
      expect(
        (c.routineId, c.routineName, c.startedAtMillis, c.finishedAt),
        (push.id, 'Push day', start.utcMillis, ZonedInstant(last, 120)),
      );
      final days = r.completions.watchForLocalDates;
      expect(
        await days(LocalDate(2026, 10, 12), LocalDate(2026, 10, 12)).first,
        hasLength(1),
      );
      expect(
        await days(LocalDate(2026, 10, 13), LocalDate(2026, 10, 13)).first,
        isEmpty,
      );
    });

    test('nothing finished: nothing recorded', () async {
      await r.runs.start(push.id, at: start);
      // A draft is not a finished exercise.
      await r.entries.addDraftSet(
        exerciseId: id('bench'),
        set: set,
        performedAt: start,
      );
      expect(
        await r.runs.discardIfExpired(nowMillis: start.utcMillis + 12 * h),
        isTrue,
      );
      expect(
        await r.completions
            .watchForLocalDates(LocalDate(2026, 1, 1), LocalDate(2026, 12, 31))
            .first,
        isEmpty,
      );
    });

    test('a routine deleted during the run records nothing', () async {
      await r.runs.start(push.id, at: start);
      await finished(r, ex['bench']!, start, [set]);
      await r.routines.delete(push.id);
      expect(
        await r.runs.discardIfExpired(nowMillis: start.utcMillis + 12 * h),
        isTrue,
      );
      expect(await r.completions.latestContaining(start.utcMillis), isNull);
    });

    test('not expired: no completion, the run stays', () async {
      await r.runs.start(push.id, at: start);
      await finished(r, ex['bench']!, start, [set]);
      expect(
        await r.runs.discardIfExpired(nowMillis: start.utcMillis + 12 * h - 1),
        isFalse,
      );
      expect(await r.completions.latestContaining(start.utcMillis), isNull);
      expect(await r.runs.active(), isNotNull);
    });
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

  group('completions (ROUT-16)', () {
    Future<List<String>> onDays(int from, int to) async => [
      for (final c
          in await r.completions
              .watchForLocalDates(
                LocalDate(2026, 10, from),
                LocalDate(2026, 10, to),
              )
              .first)
        c.routineName,
    ];
    Future<String?> owner(int h, int m) async =>
        (await r.completions.latestContaining(
          DateTime.utc(2026, 10, 12, h, m).millisecondsSinceEpoch,
        ))?.routineName;

    test('one exercise done (another skipped): name, start, finish', () async {
      await r.runs.start(push.id, at: start);
      r.clock.advance(const Duration(minutes: 30));
      await finished(r, ex['bench']!, at(2026, 10, 12, 15, 30, 120), [set]);
      final items = (await r.runs.active())!.run.items;
      await r.runs.setSkipped(items[1].id, skipped: true);
      final end = at(2026, 10, 12, 15, 40, 120);
      final c = (await r.runs.finish(at: end))!;
      expect(
        (c.routineId, c.routineName, c.startedAtMillis, c.finishedAt),
        (push.id, 'Push day', start.utcMillis, end),
      );
      expect(await onDays(1, 31), ['Push day']);
    });

    test('Finish and update records it too', () async {
      await r.runs.start(push.id, at: start);
      await finished(r, ex['bench']!, start, [set]);
      final c = await r.runs.finish(at: start, updateRoutineTo: [id('bench')]);
      expect(c?.routineName, 'Push day');
      expect((await r.routines.byId(push.id))!.exerciseIds, [id('bench')]);
    });

    test('nothing done: nothing recorded (skips, drafts)', () async {
      await r.runs.start(push.id, at: start);
      final items = (await r.runs.active())!.run.items;
      await r.runs.setSkipped(items[0].id, skipped: true);
      await r.entries.addDraftSet(
        exerciseId: id('incline'),
        set: set,
        performedAt: start,
      );
      expect(await r.runs.finish(at: start), isNull);
      expect(await onDays(1, 31), isEmpty);
    });

    test('an entry finished before the start is not done', () async {
      r.clock.set(DateTime.utc(2026, 10, 12, 14, 30));
      await finished(r, ex['bench']!, at(2026, 10, 12, 14, 30, 120), [set]);
      r.clock.set(DateTime.utc(2026, 10, 12, 15));
      await r.runs.start(push.id, at: start);
      expect(await r.runs.finish(at: start), isNull);
    });

    test('renamed during the run, then renamed and deleted: the name at '
        'the finish stays', () async {
      await r.runs.start(push.id, at: start);
      await finished(r, ex['bench']!, start, [set]);
      await r.routines.update(
        push.id,
        name: 'Chest day',
        exerciseIds: push.exerciseIds,
      );
      final c = (await r.runs.finish(at: start))!;
      await r.routines.update(
        push.id,
        name: 'Renamed later',
        exerciseIds: push.exerciseIds,
      );
      await r.routines.delete(push.id);
      final stored = (await r.completions.latestContaining(start.utcMillis))!;
      expect(
        (stored.id, stored.routineId, stored.routineName),
        (c.id, null, 'Chest day'),
      );
    });

    test('"Finish it and start" (ROUT-4) records the first run', () async {
      final legs = await r.routines.create(
        name: 'Legs',
        exerciseIds: [id('pec')],
      );
      await r.runs.start(push.id, at: start);
      await finished(r, ex['bench']!, start, [set]);
      // What `startRoutine` does after "Finish it and start".
      await r.runs.finish(at: start);
      await r.runs.start(legs.id, at: start);
      expect(await onDays(1, 31), ['Push day']);
    });

    // A44: the completion a workout's latest finish time falls in, and
    // the day the Calendar shows it on (its local finish date).
    test('a run past midnight: matched by instant, shown on the finish '
        'day', () async {
      r.clock.set(DateTime.utc(2026, 10, 12, 21, 30)); // 23:30 local
      await r.runs.start(push.id, at: at(2026, 10, 12, 21, 30, 120));
      r.clock.set(DateTime.utc(2026, 10, 12, 22, 20)); // 00:20 on the 13th
      await finished(r, ex['bench']!, at(2026, 10, 12, 22, 0, 120), [set]);
      await r.runs.finish(at: at(2026, 10, 12, 22, 40, 120));
      expect(await owner(22, 20), 'Push day');
      expect(await onDays(12, 12), isEmpty);
      expect(await onDays(13, 13), ['Push day']);
    });

    test('two runs in a day: each owns its own window', () async {
      final legs = await r.routines.create(
        name: 'Legs',
        exerciseIds: [id('pec')],
      );
      await r.runs.start(push.id, at: start); // 15:00 UTC
      r.clock.set(DateTime.utc(2026, 10, 12, 15, 20));
      await finished(r, ex['bench']!, start, [set]);
      await r.runs.finish(at: at(2026, 10, 12, 15, 30, 120));
      await r.runs.start(legs.id, at: at(2026, 10, 12, 16, 0, 120));
      r.clock.set(DateTime.utc(2026, 10, 12, 16, 20));
      await finished(r, ex['pec']!, at(2026, 10, 12, 16, 0, 120), [set]);
      await r.runs.finish(at: at(2026, 10, 12, 16, 30, 120));
      expect(await owner(15, 20), 'Push day');
      expect(await owner(15, 45), isNull); // between the runs
      expect(await owner(16, 20), 'Legs');
      expect(await onDays(12, 12), ['Legs', 'Push day']);
    });
  });

  group('discard (ROUT-17)', () {
    test('an untouched run goes; nothing recorded; routine kept', () async {
      await r.runs.start(push.id, at: start);
      final items = (await r.runs.active())!.run.items;
      await r.runs.setSkipped(items[2].id, skipped: true);
      await r.runs.swap(items[1].id, id('dips'));
      expect(await r.runs.discard(), isTrue);
      expect(await r.runs.active(), isNull);
      expect((await r.routines.byId(push.id))!.exerciseIds, push.exerciseIds);
      expect(await r.completions.latestContaining(start.utcMillis), isNull);
    });

    test('refused once anything is in progress or done', () async {
      await r.runs.start(push.id, at: start);
      final draft = await r.entries.addDraftSet(
        exerciseId: id('incline'),
        set: set,
        performedAt: start,
      );
      expect(await r.runs.discard(), isFalse);
      await r.entries.discardDraft(draft.entry.id);
      await finished(r, ex['bench']!, start, [set]);
      expect(await r.runs.discard(), isFalse);
      expect(await r.runs.active(), isNotNull);
    });

    test('a draft of an exercise outside the run does not count', () async {
      await r.runs.start(push.id, at: start);
      await r.entries.addDraftSet(
        exerciseId: id('pec'),
        set: set,
        performedAt: start,
      );
      expect(await r.runs.discard(), isTrue);
    });

    test('no run: nothing to discard', () async {
      expect(await r.runs.discard(), isFalse);
    });
  });

  group('sprint 3 edge cases (ROUT-16, ROUT-17)', () {
    test('routine deleted during the run, then Finish with something done: '
        'no completion is recorded (DECISIONS T6, Q24)', () async {
      await r.runs.start(push.id, at: start);
      r.clock.advance(const Duration(minutes: 10));
      await finished(r, ex['bench']!, at(2026, 10, 12, 15, 10, 120), [set]);
      await r.routines.delete(push.id);
      expect((await r.runs.active())!.done, {id('bench')});
      expect(await r.runs.finish(at: at(2026, 10, 12, 15, 20, 120)), isNull);
      expect(await r.runs.active(), isNull);
      expect(
        await r.completions
            .watchForLocalDates(LocalDate(2026, 1, 1), LocalDate(2026, 12, 31))
            .first,
        isEmpty,
      );
      expect(
        await r.completions.latestContaining(
          DateTime.utc(2026, 10, 12, 15, 10).millisecondsSinceEpoch,
        ),
        isNull,
      );
      // The entry itself stays.
      expect(await r.entries.lastFinishedSets(id('bench')), [set]);
    });

    test('a draft of a run exercise created before the start counts as in '
        'progress: discard refuses, the run stays', () async {
      r.clock.set(DateTime.utc(2026, 10, 12, 14));
      await r.entries.addDraftSet(
        exerciseId: id('incline'),
        set: set,
        performedAt: at(2026, 10, 12, 14, 0, 120),
      );
      r.clock.set(DateTime.utc(2026, 10, 12, 15));
      await r.runs.start(push.id, at: start);
      expect((await r.runs.active())!.draftSets, {id('incline'): 1});
      expect(await r.runs.discard(), isFalse);
      expect(await r.runs.active(), isNotNull);
    });
  });

  group('reopen a done exercise (sprint 7, RUN-14, RUN-16, Q78)', () {
    Future<String> doneBench() async {
      await r.runs.start(push.id, at: start);
      r.clock.advance(const Duration(minutes: 10));
      return finished(r, ex['bench']!, at(2026, 10, 12, 15, 5), [set, set]);
    }

    test('the run knows the entry to reopen; reopening makes it a draft '
        'with its sets and the item is to do again', () async {
      final entryId = await doneBench();
      var a = (await r.runs.active())!;
      expect(a.doneEntryIds, {id('bench'): entryId});
      expect(a.hasDraft(id('bench')), isFalse);

      r.clock.advance(const Duration(minutes: 5));
      expect(await r.entries.reopen(entryId), isTrue);
      a = (await r.runs.active())!;
      expect(a.done, isEmpty);
      expect(a.doneEntryIds, isEmpty);
      expect(a.draftSets, {id('bench'): 2});
      expect(a.hasDraft(id('bench')), isTrue);
      final draft = (await r.entries.draftFor(id('bench')))!;
      expect(draft.entry.id, entryId);
      expect(draft.entry.status, EntryStatus.draft);
      expect(draft.entry.finishedAtMillis, isNull);
      expect(draft.entry.performedAt, at(2026, 10, 12, 15, 5));
      expect([for (final s in draft.sets) s.data], [set, set]);
    });

    test('derived views drop the session while reopened and get it back '
        'on Finish (History, History all, Calendar, streak)', () async {
      final day = LocalDate(2026, 10, 12);
      Future<Set<LocalDate>> calendar() =>
          r.entries.watchWorkoutDays(day, day).first;
      Future<int> historyAll() async =>
          (await r.entries.watchFinishedInRange(day, day).first).length;

      final entryId = await doneBench();
      expect(await r.statistics.finishedInstants(), hasLength(1));
      expect(await calendar(), {day});
      expect(await historyAll(), 1);
      await r.entries.reopen(entryId);
      expect(await r.statistics.finishedInstants(), isEmpty);
      expect(await r.entries.lastFinishedSets(id('bench')), isEmpty);
      expect(await calendar(), isEmpty);
      expect(await historyAll(), 0);
      r.clock.advance(const Duration(minutes: 5));
      await r.entries.finishDraft(entryId);
      expect(await r.statistics.finishedInstants(), hasLength(1));
      expect(await calendar(), {day});
      expect(await historyAll(), 1);
      expect((await r.runs.active())!.done, {id('bench')});
    });

    test('with a draft of the exercise already, reopen changes nothing '
        '(Q78a)', () async {
      final entryId = await doneBench();
      await r.entries.addDraftSet(
        exerciseId: id('bench'),
        set: set,
        performedAt: at(2026, 10, 12, 15, 20),
      );
      expect(await r.entries.reopen(entryId), isFalse);
      final a = (await r.runs.active())!;
      expect(a.done, {id('bench')});
      expect(a.hasDraft(id('bench')), isTrue);
      expect(
        (await r.entries.byId(entryId))!.entry.status,
        EntryStatus.finished,
      );
    });

    test('draft expiry counts from the reopen (Q78b)', () async {
      // A back-dated session, finished in the run.
      await r.runs.start(push.id, at: start);
      final entryId = await finished(r, ex['bench']!, at(2026, 10, 1, 9), [
        set,
      ]);
      await r.entries.reopen(entryId);
      expect(await r.entries.purgeExpiredDrafts(retentionDays: 1), 0);
      r.clock.advance(const Duration(days: 1, minutes: 1));
      expect(await r.entries.purgeExpiredDrafts(retentionDays: 1), 1);
    });

    test('only a finished entry can be reopened', () async {
      final d = await r.entries.addDraftSet(
        exerciseId: id('bench'),
        set: set,
        performedAt: at(2026, 10, 12, 15, 5),
      );
      expect(
        () => r.entries.reopen(d.entry.id),
        throwsA(isA<WrongEntryStatusException>()),
      );
      expect(() => r.entries.reopen('nope'), throwsA(isA<NotFoundException>()));
    });
  });
}
