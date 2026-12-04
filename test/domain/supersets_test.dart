import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/supersets.dart';

/// Sprint 8, phase Y7: the pure superset rules (SSET-1 to SSET-8).
void main() {
  // Flags read "linked with the next one" (DATA_MODEL "Supersets").
  const f = false;
  const t = true;
  List<bool> all(int n) => List.filled(n, true);

  group('groups (SSET-1)', () {
    test('a group is a run of linked neighbours, 2 or more', () {
      expect(SupersetLinks.groups([t, f, f, f], all(4)), [(0, 1)]);
      expect(SupersetLinks.groups([t, t, f, t, f], all(5)), [(0, 2), (3, 4)]);
      expect(SupersetLinks.groups([f, f, f], all(3)), isEmpty);
    });

    test('a flag on the last item or next to cardio links nothing', () {
      expect(SupersetLinks.groups([f, f, t], all(3)), isEmpty);
      expect(SupersetLinks.groups([t, t, f], [t, f, t]), isEmpty);
      expect(SupersetLinks.groups([t, t, f], [t, t, f]), [(0, 1)]);
    });

    test('a group never grows past 4: the fifth starts over', () {
      expect(SupersetLinks.groups([t, t, t, t, t, f], all(6)), [
        (0, 3),
        (4, 5),
      ]);
    });

    test('normalize keeps only links that form a group', () {
      expect(SupersetLinks.normalize([t, t, f], [t, f, t]), [f, f, f]);
      expect(SupersetLinks.normalize([f, t, t], all(3)), [f, t, f]);
      expect(SupersetLinks.normalize([t, t, t, t, f], all(5)), [t, t, t, f, f]);
    });

    test('groupOf finds the group of an index', () {
      final links = [f, t, t, f, f];
      expect(SupersetLinks.groupOf(0, links, all(5)), isNull);
      expect(SupersetLinks.groupOf(2, links, all(5)), (1, 3));
    });
  });

  group('the link icon (SSET-2)', () {
    test('two strength neighbours can link; cardio cannot', () {
      expect(SupersetLinks.canLink(0, [f, f], all(2)), isTrue);
      expect(SupersetLinks.canLink(0, [f, f], [t, f]), isFalse);
      expect(SupersetLinks.canLink(0, [f, f], [f, t]), isFalse);
    });

    test('a link that would make more than 4 is disabled', () {
      // A group of 4 and a fifth: no link to it.
      expect(SupersetLinks.canLink(3, [t, t, t, f, f], all(5)), isFalse);
      // Two groups of 2 may join into 4, two groups of 3 may not.
      expect(SupersetLinks.canLink(1, [t, f, t, f], all(4)), isTrue);
      expect(SupersetLinks.canLink(2, [t, t, f, t, t, f], all(6)), isFalse);
    });

    test('an existing link can always be undone', () {
      expect(SupersetLinks.canToggle(0, [t, t, t, f, f], all(5)), isTrue);
    });

    test('toggle links and unlinks; unlinking splits a group', () {
      expect(SupersetLinks.toggle(1, [f, f, f], all(3)), [f, t, f]);
      expect(SupersetLinks.toggle(0, [t, t, f], all(3)), [f, t, f]);
      // Refused: unchanged.
      expect(SupersetLinks.toggle(0, [f, f], [t, f]), [f, f]);
    });
  });

  group('removing and dragging (SSET-2)', () {
    test('removing a middle member keeps the others linked', () {
      expect(SupersetLinks.remove(1, [t, t, f]), [t, f]);
    });

    test('removing one of a group of two dissolves it', () {
      expect(SupersetLinks.remove(1, [t, f, f]), [f, f]);
      expect(SupersetLinks.remove(0, [t, f, f]), [f, f]);
    });

    test('dragging a member out of its group breaks its link', () {
      // Bench-Pull linked, Bench dragged to the end.
      expect(SupersetLinks.move(0, 2, [t, f, f], all(3)), [f, f, f]);
      // A-B-C linked, B dragged to the end: A-C stay linked.
      expect(SupersetLinks.move(1, 3, [t, t, f, f], all(4)), [t, f, f, f]);
    });

    test('dropped between two linked members it joins their group', () {
      // A-B linked, C dropped between them: A-C-B.
      expect(SupersetLinks.move(2, 1, [t, f, f], all(3)), [t, t, f]);
      // Not when the group is full or it is cardio.
      expect(SupersetLinks.move(4, 1, [t, t, t, f, f], all(5)), [
        f,
        f,
        t,
        t,
        f,
      ]);
      expect(SupersetLinks.move(2, 1, [t, f, f], [t, t, f]), [f, f, f]);
    });

    test('moving inside its own group keeps the group', () {
      // A-B-C linked, C moved between A and B.
      expect(SupersetLinks.move(2, 1, [t, t, f], all(3)), [t, t, f]);
    });

    test('ids and flags convert both ways', () {
      final ids = ['a', 'b', 'c'];
      final flags = SupersetLinks.flags(ids, {'a'});
      expect(flags, [t, f, f]);
      expect(SupersetLinks.linkedIds(ids, flags), {'a'});
    });
  });

  group('a run of a routine (SSET-1, SSET-3)', () {
    test('hidden exercises left out break the link across them', () {
      expect(
        SupersetLinks.startFlags(['a', 'h', 'c'], {'a', 'h'}, kept: {'a', 'c'}),
        [f, f],
      );
      expect(
        SupersetLinks.startFlags(['a', 'b', 'h'], {'a'}, kept: {'a', 'b'}),
        [t, f],
      );
    });

    test('the updated routine keeps the links between kept neighbours', () {
      expect(
        SupersetLinks.keptLinks(
          ['a', 'b', 'c', 'd'],
          [t, f, t, f],
          kept: ['a', 'b', 'd'],
        ),
        {'a'},
      );
    });

    RunItem item(int p, String id, {bool linked = false, bool skip = false}) =>
        RunItem(
          id: 'i$p',
          position: p,
          exerciseId: id,
          originalExerciseId: null,
          source: RunItemSource.routine,
          skipped: skip,
          linkedNext: linked,
        );

    final run = RoutineRun(
      id: 'r',
      routineId: 'upper',
      startedAt: const ZonedInstant(0, 0),
      items: [
        item(1, 'bench', linked: true),
        item(2, 'pull'),
        item(3, 'ohp'),
        item(4, 'raise'),
      ],
    );

    test('run blocks: the group as one block, the rest alone', () {
      final blocks = SupersetLinks.runBlocks(run, cardio: const {});
      expect(
        [for (final b in blocks) b.map((i) => i.exerciseId).toList()],
        [
          ['bench', 'pull'],
          ['ohp'],
          ['raise'],
        ],
      );
    });

    test('a group with a cardio item (a swap) is no group', () {
      final blocks = SupersetLinks.runBlocks(run, cardio: const {'pull'});
      expect(blocks.first.length, 1);
    });

    test('the combined Log takes the members still to do', () {
      final group = SupersetLinks.runBlocks(run, cardio: const {}).first;
      expect(SupersetLinks.toDo(group, done: const {}), ['bench', 'pull']);
      expect(SupersetLinks.toDo(group, done: const {'bench'}), ['pull']);
      final skipped = [group.first, item(2, 'pull', skip: true)];
      expect(SupersetLinks.toDo(skipped, done: const {}), ['bench']);
    });
  });

  group('rounds (SSET-4, SSET-5)', () {
    test('the Log opens on the member that completes the round', () {
      expect(SupersetRounds.firstToDo([0, 0]), 0);
      expect(SupersetRounds.firstToDo([1, 0]), 1);
      expect(SupersetRounds.firstToDo([1, 1]), 0);
      expect(SupersetRounds.firstToDo([3, 1, 2]), 1);
    });

    test('Add set moves to the next member, after the last a new round', () {
      expect(SupersetRounds.nextAfter(0, 2), 1);
      expect(SupersetRounds.nextAfter(1, 2), 0);
    });

    test('Round N is the selected member\'s next set', () {
      expect(SupersetRounds.round([1, 0], 1), 1);
      expect(SupersetRounds.round([1, 1], 0), 2);
    });

    test('THIS SESSION by round with Up next for the selected member', () {
      final rounds = SupersetRounds.rows<String>([
        ['b1'],
        <String>[],
      ], selected: 1);
      expect(rounds.length, 1);
      expect(rounds.first.number, 1);
      expect(
        [for (final s in rounds.first.slots) (s.member, s.set)],
        [(0, 'b1'), (1, null)],
      );

      final two = SupersetRounds.rows<String>([
        ['b1'],
        ['p1'],
      ], selected: 0);
      expect(two.length, 2);
      expect([for (final s in two[1].slots) (s.member, s.set)], [(0, null)]);
    });

    test('uneven rounds: a member may have more sets', () {
      final rounds = SupersetRounds.rows<String>([
        ['b1', 'b2', 'b3'],
        ['p1'],
      ], selected: 1);
      expect([for (final r in rounds) r.slots.length], [2, 2, 1]);
      expect(rounds[1].slots.last.set, isNull); // Pull-Up up next in round 2
    });
  });

  group('the rest timer (SSET-6)', () {
    test('only after the last member of a round', () {
      expect(SupersetRounds.restsAfter(0, 2), isFalse);
      expect(SupersetRounds.restsAfter(1, 2), isTrue);
    });

    test('the longest rest time among the members', () {
      expect(SupersetRounds.restSeconds([90, 105, 60]), 105);
      expect(SupersetRounds.restSeconds([0, 0]), 0);
    });
  });

  test('the History tag (SSET-8)', () {
    expect(Strings.supersetWith(['Pull-Up']), 'Superset with Pull-Up');
    expect(
      Strings.supersetWith(['Pull-Up', 'Row']),
      'Superset with Pull-Up, Row',
    );
  });
}
