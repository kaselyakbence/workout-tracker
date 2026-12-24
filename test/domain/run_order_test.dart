import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/routine_run.dart';
import 'package:workoutlog/domain/run_order.dart';

void main() {
  RunItem item(
    int position,
    String exercise, {
    bool skipped = false,
    bool linked = false,
    String? original,
    RunItemSource source = RunItemSource.routine,
  }) => RunItem(
    id: 'i$position',
    position: position,
    exerciseId: exercise,
    originalExerciseId: original,
    source: source,
    skipped: skipped,
    linkedNext: linked,
  );

  /// A run of [items]; [finished] maps done exercises to finish times.
  ActiveRun active(
    List<RunItem> items, [
    Map<String, int> finished = const {},
  ]) => ActiveRun(
    run: RoutineRun(
      id: 'r',
      routineId: 'legs',
      startedAt: const ZonedInstant(1, 60),
      items: items,
    ),
    routineName: 'Legs + Core',
    done: finished.keys.toSet(),
    draftSets: const {},
    lastFinishedAtMillis: null,
    doneAtMillis: finished,
  );

  List<String> order(ActiveRun a, {Set<String> cardio = const {}}) => [
    for (final i in RunOrder.items(a, cardio: cardio)) i.exerciseId,
  ];
  List<String> blocks(ActiveRun a, {Set<String> cardio = const {}}) => [
    for (final b in RunOrder.blocks(a, cardio: cardio))
      b.map((i) => i.exerciseId).join('+'),
  ];
  String? next(ActiveRun a) => RunRules.nextUp(a.run, a.done)?.exerciseId;

  // "Legs + Core" of the sample data (section 7).
  List<RunItem> legs({Set<String> skipped = const {}}) => [
    for (final (k, id) in [
      'ab', 'press', 'landmine', 'booty', 'extension', 'curl', 'calf', //
    ].indexed)
      item(k + 1, id, skipped: skipped.contains(id)),
  ];

  group('done, to do, skipped (ROUT-19)', () {
    test('a fresh run is in the routine order', () {
      final a = active(legs());
      expect(order(a), [for (final i in a.run.items) i.exerciseId]);
      expect(next(a), 'ab');
    });

    test('board 194: the second exercise first; the first one is next', () {
      final a = active(legs(), {'press': 10});
      expect(order(a), [
        'press', 'ab', 'landmine', 'booty', 'extension', 'curl', 'calf', //
      ]);
      expect(next(a), 'ab', reason: 'FIX-61, ROUT-18');
    });

    test('board 195: done by finish time, the skipped one last', () {
      final a = active(legs(skipped: {'booty'}), {
        'extension': 30,
        'press': 10,
        'ab': 20,
      });
      expect(order(a), [
        'press', 'ab', 'extension', 'landmine', 'curl', 'calf', 'booty', //
      ]);
      expect(next(a), 'landmine');
    });

    test('Undo puts it back in its place among those to do', () {
      final a = active(legs(), {'extension': 30, 'press': 10, 'ab': 20});
      expect(order(a).sublist(3), ['landmine', 'booty', 'curl', 'calf']);
    });

    test('several skipped ones keep the routine order', () {
      final a = active(legs(skipped: {'curl', 'ab'}));
      expect(order(a).sublist(5), ['ab', 'curl']);
    });

    test('skipped, then logged: done wins', () {
      final a = active(legs(skipped: {'ab'}), {'ab': 5});
      expect(order(a).first, 'ab');
    });

    test('one added for today comes after the routine\'s own', () {
      final a = active(
        [...legs(), item(8, 'plank', source: RunItemSource.added)],
        {'press': 10},
      );
      expect(order(a).last, 'plank');
    });

    test('finished at the same time: the routine order', () {
      expect(order(active(legs(), {'calf': 5, 'ab': 5, 'curl': 5})).take(3), [
        'ab',
        'curl',
        'calf',
      ]);
    });

    test('all done: only the finish order', () {
      final items = [item(1, 'a'), item(2, 'b'), item(3, 'c')];
      final a = active(items, {'c': 1, 'a': 2, 'b': 3});
      expect(order(a), ['c', 'a', 'b']);
      expect(next(a), isNull);
    });
  });

  group('reopening and swapping (ROUT-20)', () {
    test('reopened: back among those to do, then done by its new time', () {
      expect(order(active(legs(), {'ab': 20})).take(3), [
        'ab',
        'press',
        'landmine',
      ]);
      final again = active(legs(), {'press': 40, 'ab': 20});
      expect(order(again).take(2), ['ab', 'press']);
    });

    test('a swapped exercise has the place of the original', () {
      final items = legs()..[2] = item(3, 'crunch', original: 'landmine');
      expect(order(active(items, {'press': 10}))[2], 'crunch');
    });
  });

  group('a superset is one block (ROUT-22)', () {
    // Leg Extension + Leg Curl linked.
    List<RunItem> linked({Set<String> skipped = const {}}) => [
      item(1, 'ab'),
      item(
        2,
        'extension',
        linked: true,
        skipped: skipped.contains('extension'),
      ),
      item(3, 'curl', skipped: skipped.contains('curl')),
      item(4, 'calf'),
    ];

    test('one member done: the block keeps its place, still to do', () {
      final a = active(linked(), {'curl': 10});
      expect(blocks(a), ['ab', 'extension+curl', 'calf']);
      final later = active(linked(), {'curl': 10, 'ab': 20});
      expect(blocks(later), ['ab', 'extension+curl', 'calf']);
      expect(next(later), 'extension', reason: 'A138: left unlogged');
    });

    test('every member done: up by its last finish; members keep order', () {
      final a = active(linked(), {'curl': 10, 'calf': 15, 'extension': 20});
      expect(blocks(a), ['calf', 'extension+curl', 'ab']);
    });

    test('one done and one skipped: the block is done', () {
      final a = active(linked(skipped: {'curl'}), {'extension': 10});
      expect(blocks(a), ['extension+curl', 'ab', 'calf']);
      expect(next(a), 'ab');
    });

    test('one skipped and one to do: still to do', () {
      final a = active(linked(skipped: {'extension'}));
      expect(blocks(a), ['ab', 'extension+curl', 'calf']);
    });

    test('every member skipped: with the skipped ones', () {
      final a = active(linked(skipped: {'extension', 'curl'}));
      expect(blocks(a), ['ab', 'calf', 'extension+curl']);
    });

    test('a cardio activity swapped in breaks the block', () {
      final a = active(linked(), {'curl': 10});
      expect(blocks(a, cardio: {'curl'}), ['curl', 'ab', 'extension', 'calf']);
    });
  });

  group('position in the header (ROUT-19)', () {
    test('follows the page', () {
      final a = active(legs(), {'press': 10});
      ({int index, int total})? of(String id) =>
          RunOrder.positionOf(a, id, cardio: const {});
      expect(of('press'), (index: 1, total: 7));
      expect(of('ab'), (index: 2, total: 7));
      expect(of('landmine'), (index: 3, total: 7));
      expect(of('other'), isNull);
    });
  });

  test('any state: nothing lost, stored order untouched, NEXT UP is the '
      'first to do on the page (ROUT-18, ROUT-21)', () {
    final random = Random(9);
    for (var n = 0; n < 500; n++) {
      final count = 1 + random.nextInt(8);
      final items = [
        for (var k = 0; k < count; k++)
          item(
            k + 1,
            'e$k',
            skipped: random.nextInt(4) == 0,
            linked: random.nextInt(3) == 0,
          ),
      ];
      final a = active(items, {
        for (var k = 0; k < count; k++)
          if (random.nextInt(3) == 0) 'e$k': random.nextInt(5),
      });
      final shown = RunOrder.items(a, cardio: const {});
      expect(shown.toSet(), items.toSet());
      expect(shown, hasLength(count));
      expect(
        [for (final i in a.run.items) i.position],
        [for (var k = 1; k <= count; k++) k],
      );
      expect(
        shown
            .where((i) => RunRules.state(i, a.done) == RunItemState.toDo)
            .firstOrNull,
        RunRules.nextUp(a.run, a.done),
      );
    }
  });
}
