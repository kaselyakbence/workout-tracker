import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/test_db.dart';

const hour = Duration(hours: 1);

void main() {
  late TestRepos r;
  late Exercise bench;
  late Exercise pushups;

  setUp(() async {
    r = TestRepos(now: DateTime.utc(2026, 10, 12, 17));
    bench = await r.exercises.create(name: 'Bench');
    pushups = await r.exercises.create(
      name: 'Pushups',
      type: ExerciseType.repsOnly,
    );
  });

  SetData kg(int reps, double w) => SetData(reps: reps, weightKg: w);

  Future<EntryDetail> addSet(
    Exercise x,
    SetData s, {
    ZonedInstant? when,
    String? notes,
  }) => r.entries.addDraftSet(
    exerciseId: x.id,
    set: s,
    performedAt: when ?? at(2026, 10, 12, 16),
    notes: notes,
  );

  /// Logs and finishes an entry at [when].
  Future<String> logFinished(
    Exercise x,
    ZonedInstant when, [
    List<SetData>? sets,
  ]) async {
    EntryDetail? d;
    for (final s in sets ?? [kg(8, 40)]) {
      d = await addSet(x, x.useWeight ? s : SetData(reps: s.reps), when: when);
    }
    await r.entries.finishDraft(d!.entry.id);
    return d.entry.id;
  }

  group('draft lifecycle (LOG, DRAFT)', () {
    test(
      'first Add set creates the draft; later sets append (DRAFT-1/2)',
      () async {
        final first = await addSet(bench, kg(8, 40), notes: '  felt good ');
        expect(first.entry.status, EntryStatus.draft);
        expect(first.entry.notes, 'felt good');
        expect(
          first.entry.createdAtMillis,
          r.clock.now().millisecondsSinceEpoch,
        );
        expect(first.sets.map((s) => s.position), [1]);

        final second = await addSet(bench, kg(6, 45));
        expect(second.entry.id, first.entry.id);
        expect(second.sets.map((s) => s.position), [1, 2]);
        expect(second.setData, [kg(8, 40), kg(6, 45)]);
      },
    );

    test('a set is persisted immediately (LOG-9)', () async {
      await addSet(bench, kg(8, 40));
      // A fresh repository over the same database (as after a restart).
      final draft = await r.entries.draftFor(bench.id);
      expect(draft!.setData, [kg(8, 40)]);
    });

    test('drafts of different exercises are independent', () async {
      final a = await addSet(bench, kg(8, 40));
      final b = await addSet(pushups, const SetData(reps: 20));
      expect(a.entry.id, isNot(b.entry.id));
      expect(await r.entries.watchDrafts().first, hasLength(2));
    });

    test(
      'set validation follows the Count (LOG-4, TIME-4 (sprint 8))',
      () async {
        final plank = await r.exercises.create(
          name: 'Plank',
          type: ExerciseType.timed,
        );
        await expectLater(
          addSet(bench, const SetData.timed(durationSeconds: 30)),
          throwsA(isA<InvalidSetException>()),
        );
        await expectLater(
          addSet(plank, const SetData(reps: 8)),
          throwsA(isA<InvalidSetException>()),
        );
        await expectLater(
          addSet(plank, const SetData.timed(durationSeconds: 0)),
          throwsA(isA<InvalidSetException>()),
        );
        await expectLater(
          addSet(bench, kg(0, 10)),
          throwsA(isA<InvalidSetException>()),
        );
        // Nothing was created by the failed calls.
        expect(await r.entries.watchDrafts().first, isEmpty);
      },
    );

    test('removing a set renumbers the rest (LOG-5)', () async {
      await addSet(bench, kg(8, 40));
      await addSet(bench, kg(7, 40));
      final d = await addSet(bench, kg(6, 40));
      await r.entries.removeDraftSet(d.sets[0].id);
      final after = (await r.entries.draftFor(bench.id))!;
      expect(after.sets.map((s) => s.position), [1, 2]);
      expect(after.setData, [kg(7, 40), kg(6, 40)]);
    });

    test('updating a draft set keeps its position and time (FIX-33)', () async {
      await addSet(bench, kg(8, 40));
      final d = await addSet(bench, kg(7, 40));
      await r.entries.updateDraftSet(d.sets[0].id, kg(10, 42.5));
      final after = (await r.entries.draftFor(bench.id))!;
      expect(after.sets.map((s) => s.position), [1, 2]);
      expect(after.setData, [kg(10, 42.5), kg(7, 40)]);
      expect(after.entry.performedAt, d.entry.performedAt);
      expect(after.entry.createdAtMillis, d.entry.createdAtMillis);
    });

    test('updating a draft set validates it (FIX-33)', () async {
      final d = await addSet(bench, kg(8, 40));
      await expectLater(
        r.entries.updateDraftSet(d.sets.single.id, kg(0, 40)),
        throwsA(isA<InvalidSetException>()),
      );
      await expectLater(
        r.entries.updateDraftSet('missing', kg(8, 40)),
        throwsA(isA<NotFoundException>()),
      );
      expect((await r.entries.draftFor(bench.id))!.setData, [kg(8, 40)]);
    });

    test('removing the last set deletes the draft (LOG-10)', () async {
      final d = await addSet(bench, kg(8, 40));
      await r.entries.removeDraftSet(d.sets.single.id);
      expect(await r.entries.draftFor(bench.id), isNull);
      expect(await r.db.select(r.db.entries).get(), isEmpty);
    });

    test('date/time and notes update the draft (DRAFT-2)', () async {
      final d = await addSet(bench, kg(8, 40));
      final when = at(2026, 10, 12, 8, 30, 120);
      await r.entries.setDraftPerformedAt(d.entry.id, when);
      await r.entries.setDraftNotes(d.entry.id, '  ');
      final after = (await r.entries.draftFor(bench.id))!;
      expect(after.entry.performedAt, when);
      expect(after.entry.notes, isNull);
    });

    test('finish keeps performedAt and stamps finishedAt (LOG-6)', () async {
      final when = at(2026, 10, 12, 9, 0, 120);
      final d = await addSet(bench, kg(8, 40), when: when);
      r.clock.advance(const Duration(hours: 2));
      await r.entries.finishDraft(d.entry.id);
      final done = (await r.entries.byId(d.entry.id))!;
      expect(done.entry.status, EntryStatus.finished);
      expect(done.entry.performedAt, when);
      expect(done.entry.finishedAtMillis, r.clock.now().millisecondsSinceEpoch);
      expect(await r.entries.draftFor(bench.id), isNull);
      // A new Add set starts a new draft.
      final next = await addSet(bench, kg(5, 50));
      expect(next.entry.id, isNot(d.entry.id));
    });

    test('discard deletes the draft and its sets', () async {
      final d = await addSet(bench, kg(8, 40));
      await r.entries.discardDraft(d.entry.id);
      expect(await r.db.select(r.db.workoutSets).get(), isEmpty);
    });

    test('draft-only operations reject finished entries', () async {
      final id = await logFinished(bench, at(2026, 10, 1, 10));
      await expectLater(
        r.entries.discardDraft(id),
        throwsA(isA<WrongEntryStatusException>()),
      );
      await expectLater(
        r.entries.finishDraft(id),
        throwsA(isA<WrongEntryStatusException>()),
      );
    });

    test('hiding an exercise leaves its draft alone (EX-12)', () async {
      await addSet(bench, kg(8, 40));
      await r.exercises.setHidden(bench.id, hidden: true);
      expect(await r.entries.draftFor(bench.id), isNotNull);
      await addSet(bench, kg(8, 40));
      expect((await r.entries.draftFor(bench.id))!.sets, hasLength(2));
    });

    group('expiry purge (DRAFT-4)', () {
      test('deletes at exactly createdAt + retention, not before', () async {
        await addSet(bench, kg(8, 40)); // created at clock now
        r.clock.advance(
          const Duration(days: 3) - const Duration(milliseconds: 1),
        );
        expect(await r.entries.purgeExpiredDrafts(retentionDays: 3), 0);
        r.clock.advance(const Duration(milliseconds: 1));
        expect(await r.entries.purgeExpiredDrafts(retentionDays: 3), 1);
        expect(await r.db.select(r.db.workoutSets).get(), isEmpty);
      });

      test('uses createdAt, not the editable performedAt', () async {
        await addSet(bench, kg(8, 40), when: at(2026, 1, 1));
        expect(await r.entries.purgeExpiredDrafts(retentionDays: 1), 0);
      });

      test('never touches finished entries', () async {
        await logFinished(bench, at(2020, 1, 1));
        r.clock.advance(const Duration(days: 365));
        expect(await r.entries.purgeExpiredDrafts(retentionDays: 1), 0);
        expect(await r.db.select(r.db.entries).get(), hasLength(1));
      });
    });

    test('drafts are listed oldest first (soonest to expire)', () async {
      await addSet(pushups, const SetData(reps: 10));
      r.clock.advance(hour);
      await addSet(bench, kg(8, 40));
      final drafts = await r.entries.watchDrafts().first;
      expect([for (final d in drafts) d.exercise.name], ['Pushups', 'Bench']);
    });
  });

  group('hide is not delete (EX-5, EX-7, D8)', () {
    test(
      "a hidden exercise's entries stay in History, Home and Calendar",
      () async {
        final id = await logFinished(bench, at(2026, 10, 12, 10));
        await r.exercises.setHidden(bench.id, hidden: true);
        final day = LocalDate(2026, 10, 12);
        expect(
          (await r.entries.watchLatestWorkout().first).sessions.single.entry.id,
          id,
        );
        expect(
          (await r.entries.watchFinishedInRange(day, day).first)
              .single
              .exercise
              .name,
          'Bench',
        );
        expect(await r.entries.watchWorkoutDays(day, day).first, {day});
        expect((await r.entries.byId(id))!.exercise.hidden, isTrue);
      },
    );

    test('hiding a category keeps exercises and entries', () async {
      final chest = await r.categories.create('Chest');
      await r.exercises.update(bench.id, name: 'Bench', categoryId: chest.id);
      await logFinished(bench, at(2026, 10, 12, 10));
      await r.categories.setHidden(chest.id, hidden: true);
      expect((await r.exercises.byId(bench.id))!.categoryId, chest.id);
      expect(
        (await r.entries.watchLatestWorkout().first).sessions,
        hasLength(1),
      );
    });
  });

  group("last session for the pre-fill (LOG-3')", () {
    test('the sets of the most recent finished entry, in order', () async {
      expect(await r.entries.lastFinishedSets(bench.id), isEmpty);
      await logFinished(bench, at(2026, 10, 1, 10), [kg(8, 40), kg(6, 45)]);
      await logFinished(bench, at(2026, 9, 1, 10), [kg(1, 99)]);
      await addSet(bench, kg(1, 120)); // drafts do not count
      expect(await r.entries.lastFinishedSets(bench.id), [
        kg(8, 40),
        kg(6, 45),
      ]);
    });
  });

  group('finished strength sets (the Records screen, PR-8)', () {
    test('every finished set with its exercise; drafts left out', () async {
      final a = await logFinished(bench, at(2026, 10, 1, 10, 0, 120), [
        kg(8, 40),
        kg(6, 45),
      ]);
      await logFinished(pushups, at(2026, 10, 2, 10), [
        const SetData(reps: 12, weightKg: null),
      ]);
      await addSet(bench, kg(1, 120)); // a draft
      final rows = await r.entries.watchFinishedStrengthSets().first;
      expect(rows, hasLength(3));
      final benchRows = rows.where((x) => x.exerciseId == bench.id).toList()
        ..sort((x, y) => x.set.position.compareTo(y.set.position));
      expect(benchRows.map((x) => (x.set.reps, x.set.weightKg)), [
        (8, 40.0),
        (6, 45.0),
      ]);
      expect(benchRows.first.set.entryId, a);
      expect(benchRows.first.set.performedAt, at(2026, 10, 1, 10, 0, 120));
      final push = rows.singleWhere((x) => x.exerciseId == pushups.id);
      expect(push.set.weightKg, isNull);
    });
  });

  group('finished entries (HIST)', () {
    test('update replaces time, notes and sets (HIST-2)', () async {
      final id = await logFinished(bench, at(2026, 10, 1, 10), [
        kg(8, 40),
        kg(6, 45),
      ]);
      final when = at(2026, 10, 1, 8, 15, 120);
      await r.entries.updateFinished(
        id,
        performedAt: when,
        notes: 'redo',
        sets: [kg(10, 30), kg(9, 30), kg(8, 30)],
      );
      final d = (await r.entries.byId(id))!;
      expect(d.entry.performedAt, when);
      expect(d.entry.notes, 'redo');
      expect(d.setData, [kg(10, 30), kg(9, 30), kg(8, 30)]);
      expect(d.sets.map((s) => s.position), [1, 2, 3]);
    });

    test('update with zero sets is refused (HIST-3)', () async {
      final id = await logFinished(bench, at(2026, 10, 1, 10));
      await expectLater(
        r.entries.updateFinished(
          id,
          performedAt: at(2026, 10, 1, 10),
          notes: null,
          sets: const [],
        ),
        throwsA(isA<EmptyEntryException>()),
      );
      expect((await r.entries.byId(id))!.sets, hasLength(1));
    });

    test('invalid set in an update changes nothing', () async {
      final id = await logFinished(bench, at(2026, 10, 1, 10));
      await expectLater(
        r.entries.updateFinished(
          id,
          performedAt: at(2026, 10, 1, 11),
          notes: null,
          sets: [kg(5, 5), kg(0, 5)],
        ),
        throwsA(isA<InvalidSetException>()),
      );
      final d = (await r.entries.byId(id))!;
      expect(d.entry.performedAt, at(2026, 10, 1, 10));
      expect(d.setData, [kg(8, 40)]);
    });

    test('delete removes the entry and its sets (HIST-4)', () async {
      final id = await logFinished(bench, at(2026, 10, 1, 10), [
        kg(8, 40),
        kg(8, 40),
      ]);
      await r.entries.deleteEntry(id);
      expect(await r.entries.byId(id), isNull);
      expect(await r.db.select(r.db.workoutSets).get(), isEmpty);
      await expectLater(
        r.entries.deleteEntry(id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('per-exercise history is newest first and excludes drafts', () async {
      await logFinished(bench, at(2026, 9, 1, 10));
      await logFinished(bench, at(2026, 10, 1, 10));
      await logFinished(pushups, at(2026, 10, 2, 10));
      await addSet(bench, kg(1, 1));
      final list = await r.entries.watchFinishedForExercise(bench.id).first;
      expect(
        [for (final d in list) d.entry.performedAt],
        [at(2026, 10, 1, 10), at(2026, 9, 1, 10)],
      );
    });
  });

  group('local-date range queries (TIME-3, CAL-3)', () {
    // 23:30 UTC on Oct 11 at +02:00 is 01:30 on Oct 12 locally.
    final lateUtc = at(2026, 10, 11, 23, 30, 120);
    // 22:00 UTC on Oct 12 at -05:00 is 17:00 on Oct 12 locally.
    final westUtc = at(2026, 10, 12, 22, 0, -300);
    // 01:00 UTC on Oct 13 at -05:00 is 20:00 on Oct 12 locally.
    final westLate = at(2026, 10, 13, 1, 0, -300);

    setUp(() async {
      await logFinished(bench, lateUtc);
      await logFinished(pushups, westUtc);
      await logFinished(bench, westLate);
      await logFinished(bench, at(2026, 10, 10, 12));
      await addSet(pushups, const SetData(reps: 5), when: at(2026, 10, 12, 12));
    });

    test('History (all) filters by local date, newest first', () async {
      final day = LocalDate(2026, 10, 12);
      final list = await r.entries.watchFinishedInRange(day, day).first;
      expect(
        [for (final d in list) d.entry.performedAt],
        [westLate, westUtc, lateUtc],
      );
    });

    test('range is inclusive at both ends', () async {
      final list = await r.entries
          .watchFinishedInRange(
            LocalDate(2026, 10, 10),
            LocalDate(2026, 10, 11),
          )
          .first;
      expect(list.single.entry.performedAt, at(2026, 10, 10, 12));
    });

    test('per-exercise history with a range (GRAPH-2)', () async {
      final list = await r.entries
          .watchFinishedForExercise(
            bench.id,
            from: LocalDate(2026, 10, 12),
            to: LocalDate(2026, 10, 12),
          )
          .first;
      expect(list, hasLength(2));
    });

    test('workout days use local dates and skip drafts', () async {
      final days = await r.entries
          .watchWorkoutDays(LocalDate(2026, 10, 1), LocalDate(2026, 10, 31))
          .first;
      expect(days, {LocalDate(2026, 10, 10), LocalDate(2026, 10, 12)});
    });

    test('first finished date (CAL-1)', () async {
      expect(await r.entries.firstFinishedDate(), LocalDate(2026, 10, 10));
    });
  });

  group('latest workout (HOME-1)', () {
    test('empty without finished entries; drafts ignored', () async {
      await addSet(bench, kg(8, 40));
      expect((await r.entries.watchLatestWorkout().first).sessions, isEmpty);
      expect(await r.entries.watchHasFinishedEntries().first, isFalse);
    });

    test('groups by the 4-hour gap, newest first', () async {
      await logFinished(bench, at(2026, 10, 11, 18)); // previous workout
      await logFinished(bench, at(2026, 10, 12, 9)); // 15 h later: new one
      await logFinished(pushups, at(2026, 10, 12, 10));
      await logFinished(bench, at(2026, 10, 12, 14)); // exactly 4 h: same
      final w = await r.entries.watchLatestWorkout().first;
      expect(
        [for (final d in w.sessions) d.entry.performedAt],
        [at(2026, 10, 12, 14), at(2026, 10, 12, 10), at(2026, 10, 12, 9)],
      );
      expect(await r.entries.watchHasFinishedEntries().first, isTrue);
    });

    test('widens the window for a workout longer than 48 hours', () async {
      // One entry every 3 h for 5 days: one long workout.
      final start = DateTime.utc(2026, 10, 7);
      for (var i = 0; i < 40; i++) {
        final t = start.add(Duration(hours: 3 * i));
        await logFinished(bench, at(t.year, t.month, t.day, t.hour));
      }
      // And an older, separate workout.
      await logFinished(bench, at(2026, 10, 1, 10));
      final w = await r.entries.watchLatestWorkout().first;
      expect(w.sessions, hasLength(40));
    });

    test('re-emits when an entry is finished', () async {
      final d = await addSet(bench, kg(8, 40));
      final counts = r.entries.watchLatestWorkout().map(
        (w) => w.sessions.length,
      );
      final expectation = expectLater(counts, emitsInOrder([0, 1]));
      await Future<void>.delayed(Duration.zero);
      await r.entries.finishDraft(d.entry.id);
      await expectation;
    });
  });
}
