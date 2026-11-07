import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/routine_run.dart';

/// Phase S8: the pure rules of a routine run (ROUT-4 to ROUT-15).
void main() {
  const start = 1000000;
  RunItem item(
    int position,
    String exercise, {
    String? original,
    RunItemSource source = RunItemSource.routine,
    bool skipped = false,
  }) => RunItem(
    id: 'i$position',
    position: position,
    exerciseId: exercise,
    originalExerciseId: original,
    source: source,
    skipped: skipped,
  );
  RoutineRun run(List<RunItem> items) => RoutineRun(
    id: 'r',
    routineId: 'push',
    startedAt: const ZonedInstant(start, 120),
    items: items,
  );

  // Push day as in the sample: 2 done, 1 skipped, 2 to do (one swapped).
  final push = run([
    item(1, 'bench'),
    item(2, 'incline'),
    item(3, 'fly', skipped: true),
    item(4, 'rope'),
    item(5, 'dips', original: 'skull'),
  ]);
  const done = {'bench', 'incline'};

  group('item states (ROUT-5)', () {
    test('done is derived from finished entries; skipped otherwise; to do', () {
      expect(
        [for (final i in push.items) RunRules.state(i, done)],
        [
          RunItemState.done,
          RunItemState.done,
          RunItemState.skipped,
          RunItemState.toDo,
          RunItemState.toDo,
        ],
      );
    });

    test('an item logged after it was skipped counts as done', () {
      expect(
        RunRules.state(item(3, 'fly', skipped: true), {'fly'}),
        RunItemState.done,
      );
    });

    test('progress counts', () {
      final p = RunRules.progress(push, done);
      expect((p.done, p.skipped, p.total), (2, 1, 5));
    });

    test('next up is the first item to do', () {
      expect(RunRules.nextUp(push, done)?.exerciseId, 'rope');
      expect(RunRules.nextUp(push, {...done, 'rope', 'dips'}), isNull);
    });
  });

  group('after Finish exercise inside a run (D44)', () {
    test('the next item to do after the current one', () {
      expect(RunRules.nextToDoAfter(push, 'bench', done)?.exerciseId, 'rope');
      expect(
        RunRules.nextToDoAfter(push, 'rope', {...done, 'rope'})?.exerciseId,
        'dips',
      );
    });

    test('else the first earlier item to do', () {
      final r = run([item(1, 'a'), item(2, 'b'), item(3, 'c')]);
      expect(RunRules.nextToDoAfter(r, 'c', {'c'})?.exerciseId, 'a');
    });

    test('nothing left to do: null (back to the run screen)', () {
      expect(
        RunRules.nextToDoAfter(push, 'dips', {...done, 'rope', 'dips'}),
        isNull,
      );
    });

    test('an exercise outside the run starts from the top', () {
      expect(RunRules.nextToDoAfter(push, 'other', done)?.exerciseId, 'rope');
    });
  });

  group('previous and next (ROUT-15)', () {
    test(
      'position, neighbours in run order, a swap counts as its substitute',
      () {
        final n = RunRules.neighbours(push, 'rope')!;
        expect((n.index, n.total), (4, 5));
        expect(n.previous?.exerciseId, 'fly');
        expect(n.next?.exerciseId, 'dips');
        expect(RunRules.neighbours(push, 'skull'), isNull);
      },
    );

    test('none before the first, none after the last', () {
      expect(RunRules.neighbours(push, 'bench')!.previous, isNull);
      expect(RunRules.neighbours(push, 'dips')!.next, isNull);
    });
  });

  group('differences and the updated routine (ROUT-9)', () {
    test('counts skipped, not done, swapped and added items', () {
      final added = run([
        ...push.items,
        item(6, 'pec', source: RunItemSource.added),
      ]);
      final d = RunRules.differences(added, {...done, 'dips', 'pec'});
      expect((d.skipped, d.notDone, d.swapped, d.added), (1, 1, 1, 1));
      expect(d.any, isTrue);
    });

    test('everything done as planned: no difference, no dialog', () {
      final r = run([item(1, 'a'), item(2, 'b')]);
      expect(RunRules.differences(r, {'a', 'b'}).any, isFalse);
    });

    test('items left to do count like skipped ones (A30)', () {
      final r = run([item(1, 'a'), item(2, 'b')]);
      final d = RunRules.differences(r, {'a'});
      expect((d.skipped, d.notDone, d.any), (0, 1, true));
    });

    test('update: done items in order with swaps applied, added last', () {
      final r = run([
        item(1, 'bench'),
        item(2, 'fly', skipped: true),
        item(3, 'dips', original: 'skull'),
        item(4, 'rope'),
        item(5, 'pec', source: RunItemSource.added),
      ]);
      expect(
        RunRules.updatedExerciseIds(
          r,
          {'bench', 'dips', 'pec'},
          routineExerciseIds: ['bench', 'fly', 'skull', 'rope'],
        ),
        ['bench', 'dips', 'pec'],
      );
    });

    test('hidden exercises left out at the start stay in the routine', () {
      final r = run([item(1, 'a'), item(2, 'c')]);
      expect(
        RunRules.updatedExerciseIds(
          r,
          {'a', 'c'},
          routineExerciseIds: ['a', 'hidden', 'c'],
        ),
        ['a', 'c', 'hidden'],
      );
    });

    test('nothing done: no updated list (a routine needs an exercise)', () {
      final r = run([item(1, 'a'), item(2, 'b')]);
      expect(
        RunRules.updatedExerciseIds(r, {}, routineExerciseIds: ['a', 'b']),
        isEmpty,
      );
    });
  });

  group('starting and expiry', () {
    test('a run starts with the routine\'s visible exercises (ROUT-3)', () {
      expect(RunRules.startExerciseIds(['a', 'b', 'c'], hidden: {'b'}), [
        'a',
        'c',
      ]);
    });

    test('12 hours without activity: expired (ROUT-10)', () {
      const h = 3600 * 1000;
      expect(
        RunRules.isExpired(
          push,
          lastFinishedAtMillis: null,
          nowMillis: start + 12 * h - 1,
        ),
        isFalse,
      );
      expect(
        RunRules.isExpired(
          push,
          lastFinishedAtMillis: null,
          nowMillis: start + 12 * h,
        ),
        isTrue,
      );
      // A finished entry keeps the run alive for another 12 hours.
      expect(
        RunRules.isExpired(
          push,
          lastFinishedAtMillis: start + 5 * h,
          nowMillis: start + 16 * h,
        ),
        isFalse,
      );
    });
  });

  group('an expired run (RC-1, RC-2)', () {
    const last = ZonedInstant(start + 5 * 3600 * 1000, 60);

    test('with a finished exercise: completed at the last one', () {
      expect(
        RunRules.expiredCompletionAt(push, done, lastFinished: last),
        last,
      );
      // A swapped item counts under its new exercise.
      expect(
        RunRules.expiredCompletionAt(push, {'dips'}, lastFinished: last),
        last,
      );
    });

    test('nothing finished: no completion', () {
      expect(
        RunRules.expiredCompletionAt(push, const {}, lastFinished: null),
        isNull,
      );
      // Finished exercises outside the run do not count.
      expect(
        RunRules.expiredCompletionAt(push, {'squat'}, lastFinished: last),
        isNull,
      );
    });
  });

  group('completion and discard (ROUT-16, ROUT-17)', () {
    final fresh = run([item(1, 'bench'), item(2, 'dips', original: 'skull')]);

    // (done, drafts in progress) -> (Discard offered, Finish records).
    final cases = <(String, Set<String>, Map<String, int>, bool, bool)>[
      ('nothing done, no draft', {}, {}, true, false),
      ('a run exercise has a draft', {}, {'bench': 2}, false, false),
      ('one exercise done', {'bench'}, {}, false, true),
      ('done and a draft', {'bench'}, {'dips': 1}, false, true),
      ('a swapped item is done', {'dips'}, {}, false, true),
      ('a draft of zero sets is no progress', {}, {'bench': 0}, true, false),
      ('the original of a swap does not count', {'skull'}, {}, true, false),
    ];
    for (final (name, done, drafts, discard, completes) in cases) {
      test(name, () {
        expect(RunRules.canDiscard(fresh, done, drafts), discard);
        expect(RunRules.completes(fresh, done), completes);
      });
    }

    test('skipping is not progress: still Discard, nothing recorded', () {
      final skipped = run([item(1, 'bench', skipped: true), item(2, 'row')]);
      expect(RunRules.canDiscard(skipped, {}, {}), isTrue);
      expect(RunRules.completes(skipped, {}), isFalse);
    });

    test('a done item that was also skipped counts as done', () {
      final r = run([item(1, 'bench', skipped: true)]);
      expect(RunRules.canDiscard(r, {'bench'}, {}), isFalse);
      expect(RunRules.completes(r, {'bench'}), isTrue);
    });

    test('a cardio draft (no sets) is in progress: no Discard (T8)', () {
      final r = run([item(1, 'bench'), item(2, 'stairs')]);
      expect(
        RunRules.canDiscard(r, {}, {}, draftDurations: {'stairs': 60}),
        isFalse,
      );
      // A cardio draft of an exercise outside the run does not count.
      expect(
        RunRules.canDiscard(r, {}, {}, draftDurations: {'other': 60}),
        isTrue,
      );
    });
  });

  group('finishing the last exercise (ANIM-2)', () {
    test('nothing left to do: the routine is finished', () {
      // Push day: fly is skipped, rope and dips still to do.
      expect(RunRules.finishesRun(push, 'rope', {...done, 'rope'}), isFalse);
      expect(
        RunRules.finishesRun(push, 'dips', {...done, 'rope', 'dips'}),
        isTrue,
      );
    });

    test('an exercise outside the run, or not done, never finishes it', () {
      final all = {...done, 'rope', 'dips', 'curl'};
      expect(RunRules.finishesRun(push, 'curl', all), isFalse);
      expect(RunRules.finishesRun(push, 'dips', {...done, 'rope'}), isFalse);
    });
  });

  group('reopen a done exercise (RUN-13, RUN-14, Q78)', () {
    const latest = {'bench': 'e-bench', 'incline': 'e-incline'};

    test('a done item reopens its latest finished entry of the run', () {
      expect(
        RunRules.reopenEntryId(
          push.items[0],
          done,
          doneEntryIds: latest,
          hasDraft: false,
        ),
        'e-bench',
      );
    });

    test('with a draft already, the pencil opens it and reopens nothing '
        '(Q78a)', () {
      expect(
        RunRules.reopenEntryId(
          push.items[1],
          done,
          doneEntryIds: latest,
          hasDraft: true,
        ),
        isNull,
      );
    });

    test('to do and skipped items have nothing to reopen', () {
      for (final i in [push.items[2], push.items[3]]) {
        expect(
          RunRules.reopenEntryId(
            i,
            done,
            doneEntryIds: latest,
            hasDraft: false,
          ),
          isNull,
        );
      }
    });

    test('after a reopen the item is to do again and the progress drops; '
        'finishing it again finishes the run when nothing else is left', () {
      final reopened = {'incline'};
      expect(RunRules.state(push.items[0], reopened), RunItemState.toDo);
      expect(RunRules.progress(push, reopened).done, 1);
      expect(RunRules.nextUp(push, reopened), push.items[0]);
      final all = {'bench', 'incline', 'rope', 'dips'};
      expect(RunRules.finishesRun(push, 'bench', all), isTrue);
    });
  });
}
