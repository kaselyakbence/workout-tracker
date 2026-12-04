import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/calendar_rules.dart';
import 'package:workoutlog/domain/home_summary.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/streaks.dart';

import '../helpers/test_db.dart';

/// Sprint 8, phase Y7: superset links and keys on SQLite (SSET-1, SSET-7,
/// SSET-8).
void main() {
  late TestRepos r;
  late Map<String, Exercise> ex;
  final start = at(2026, 10, 12, 15, 0, 120); // 17:00 local
  const set = SetData(reps: 8, weightKg: 60);

  setUp(() async {
    r = TestRepos(now: DateTime.utc(2026, 10, 12, 15));
    ex = {
      for (final n in ['Bench Press', 'Pull-Up', 'Overhead Press', 'Row'])
        n: await r.exercises.create(name: n),
    };
  });
  tearDown(() => r.db.close());

  String id(String n) => ex[n]!.id;

  test('a routine stores its links; a flag on the last item is '
      'dropped', () async {
    final upper = await r.routines.create(
      name: 'Upper day',
      exerciseIds: [id('Bench Press'), id('Pull-Up'), id('Row')],
      linkedNext: {id('Bench Press'), id('Row')},
    );
    expect(upper.linkedNext, {id('Bench Press')});
    expect((await r.routines.byId(upper.id))!.linkedNext, {id('Bench Press')});

    await r.routines.update(
      upper.id,
      name: 'Upper day',
      exerciseIds: [id('Bench Press'), id('Pull-Up'), id('Row')],
      linkedNext: {id('Pull-Up')},
    );
    expect((await r.routines.byId(upper.id))!.linkedNext, {id('Pull-Up')});
  });

  test('a run copies the links, broken across a hidden exercise', () async {
    final upper = await r.routines.create(
      name: 'Upper day',
      exerciseIds: [id('Bench Press'), id('Pull-Up'), id('Overhead Press')],
      linkedNext: {id('Bench Press'), id('Pull-Up')},
    );
    await r.exercises.setHidden(id('Pull-Up'), hidden: true);
    await r.runs.start(upper.id, at: start);
    final run = (await r.runs.active())!.run;
    expect(
      [for (final i in run.items) (i.exerciseId, i.linkedNext)],
      [(id('Bench Press'), false), (id('Overhead Press'), false)],
    );
  });

  test('Finish and update routine keeps the links it is given', () async {
    final upper = await r.routines.create(
      name: 'Upper day',
      exerciseIds: [id('Bench Press'), id('Pull-Up')],
      linkedNext: {id('Bench Press')},
    );
    await r.runs.start(upper.id, at: start);
    expect((await r.runs.active())!.run.items.first.linkedNext, isTrue);
    await r.runs.finish(
      at: start,
      updateRoutineTo: [id('Bench Press'), id('Pull-Up')],
      updateLinks: {id('Bench Press')},
    );
    expect((await r.routines.byId(upper.id))!.linkedNext, {id('Bench Press')});
  });

  test('Finish superset finishes every member with one shared key and '
      'History names the partners', () async {
    for (final n in ['Bench Press', 'Pull-Up', 'Row']) {
      await r.entries.addDraftSet(
        exerciseId: id(n),
        set: set,
        performedAt: start,
      );
    }
    final drafts = [
      for (final n in ['Bench Press', 'Pull-Up', 'Row'])
        (await r.entries.draftFor(id(n)))!.entry.id,
    ];
    await r.entries.finishSupersetDrafts(drafts);
    final finished = [for (final d in drafts) (await r.entries.byId(d))!];
    expect(finished.every((d) => d.entry.status == EntryStatus.finished), true);
    final keys = {for (final d in finished) d.entry.supersetKey};
    expect(keys.length, 1);
    expect(keys.single, isNotNull);

    final partners = await r.entries
        .watchSupersetPartners(id('Bench Press'))
        .first;
    expect(partners[drafts.first]!.toSet(), {'Pull-Up', 'Row'});
  });

  test('a finished superset counts like ordinary sessions on Home, the '
      'Calendar, the streak and records (SSET-8: unchanged)', () async {
    for (final n in ['Bench Press', 'Pull-Up']) {
      await r.entries.addDraftSet(
        exerciseId: id(n),
        set: set,
        performedAt: start,
      );
    }
    await r.entries.finishSupersetDrafts([
      for (final n in ['Bench Press', 'Pull-Up'])
        (await r.entries.draftFor(id(n)))!.entry.id,
    ]);
    final workout = await r.entries.watchLatestWorkout().first;
    expect(workout, hasLength(2));
    final today = LocalDate(2026, 10, 12);
    expect(HomeSummary.from(workout, today)!.totals.sets, 2);
    final day = CalendarRules.daySummary(today, workout, completions: []);
    expect((day.exerciseCount, day.setCount), (2, 2));
    expect(Workouts.spans(await r.statistics.finishedInstants()), [
      (first: today, last: today),
    ]);
    final sets = await r.entries.watchFinishedStrengthSets().first;
    expect(sets, hasLength(2));
  });

  test('a superset of one gets no key; ordinary sessions have no '
      'partners', () async {
    await r.entries.addDraftSet(
      exerciseId: id('Row'),
      set: set,
      performedAt: start,
    );
    final draft = (await r.entries.draftFor(id('Row')))!.entry.id;
    await r.entries.finishSupersetDrafts([draft]);
    expect((await r.entries.byId(draft))!.entry.supersetKey, isNull);
    expect(await r.entries.watchSupersetPartners(id('Row')).first, isEmpty);
  });
}
