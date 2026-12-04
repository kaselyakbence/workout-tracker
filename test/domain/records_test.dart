import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/records.dart';
import '../helpers/exercises.dart';

/// Sprint 7, X4: personal records are derived from the finished sets, never
/// stored (PR-1 to PR-4, DATA_MODEL "Personal records").
void main() {
  final rw = repsWeight;
  final ro = repsOnly;

  group('timed exercises (PR-15 to PR-17, sprint 8)', () {
    test('Time only: Longest hold only (PR-15)', () {
      final r = RecordRules.of(timeOnly, [
        holds('a', day: 1, sets: [(40, null)]),
        holds('b', day: 2, sets: [(45, null), (55, null)]),
      ]);
      expect(r.kinds, [RecordKind.longestHold]);
      expect(r[RecordKind.longestHold]!.best.value, 55);
      expect(r[RecordKind.longestHold]!.best.set.setId, 'b2');
      expect(r[RecordKind.longestHold]!.was.value, 40);
    });

    test('Time and weight: Heaviest and Longest hold (PR-15)', () {
      final r = RecordRules.of(timeWeight, [
        holds('a', day: 1, sets: [(40, 10.0)]),
        holds('b', day: 2, sets: [(30, 12.5), (50, 10.0)]),
      ]);
      expect(r.kinds, [RecordKind.heaviest, RecordKind.longestHold]);
      expect(r[RecordKind.heaviest]!.best.value, 12.5);
      expect(r[RecordKind.heaviest]!.best.set.durationSeconds, 30);
      expect(r[RecordKind.longestHold]!.best.value, 50);
    });

    test('a weight of 0 is no weight record (PR-16)', () {
      final r = RecordRules.of(timeWeight, [
        holds('a', day: 1, sets: [(40, 0.0)]),
        holds('b', day: 2, sets: [(50, 0.0)]),
      ]);
      expect(r[RecordKind.heaviest], isNull);
      expect(r[RecordKind.longestHold]!.best.value, 50);
    });

    test('Use weight turned on: the weight records count only weighted '
        'sets; reps records are unchanged (TIME-3)', () {
      final on = exerciseOf(ExerciseType.repsOnly, useWeight: true);
      final r = RecordRules.of(on, [
        session('a', day: 1, sets: [(12, null)]),
        session('b', day: 2, sets: [(8, 10.0)]),
        session('c', day: 3, sets: [(8, 12.5)]),
      ]);
      expect(r.kinds, [
        RecordKind.heaviest,
        RecordKind.volume,
        RecordKind.oneRepMax,
      ]);
      expect(r[RecordKind.heaviest]!.best.value, 12.5);
      expect(r[RecordKind.heaviest]!.was.value, 10);
    });
  });

  group('PR-1 record types', () {
    test('Reps and weight: heaviest, best set volume and one-rep max', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5), (5, 65.0)]),
      ]);
      expect(r[RecordKind.heaviest]!.best.set.setId, 'b2');
      expect(r[RecordKind.heaviest]!.best.value, 65);
      expect(r[RecordKind.heaviest]!.best.set.reps, 5);
      expect(r[RecordKind.volume]!.best.value, 500);
      expect(r[RecordKind.volume]!.best.set.setId, 'b1');
      expect(r[RecordKind.oneRepMax], isNotNull);
      expect(r[RecordKind.mostReps], isNull);
    });

    test('Reps only: most reps in one set only', () {
      final r = RecordRules.of(ro, [
        session('a', day: 1, sets: [(10, null)]),
        session('b', day: 2, sets: [(9, null), (12, null)]),
      ]);
      expect(r.kinds, [RecordKind.mostReps]);
      expect(r[RecordKind.mostReps]!.best.value, 12);
      expect(r[RecordKind.mostReps]!.was.value, 10);
    });

    test('cardio has no records', () {
      final r = RecordRules.of(exerciseOf(ExerciseType.cardio), [
        session('a', day: 1, sets: []),
        session('b', day: 2, sets: []),
      ]);
      expect(r.isEmpty, isTrue);
    });

    test('drafts never count', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 80.0)], draft: true),
      ]);
      expect(r.isEmpty, isTrue);
    });

    test('a set with no weight or a zero weight holds no weight record', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 0.0)]),
        session('b', day: 2, sets: [(10, 0.0)]),
      ]);
      expect(r.isEmpty, isTrue);
    });
  });

  group('PR-8 records from flat set rows (the Records screen)', () {
    List<RecordSet> rows(List<EntryDetail> sessions) => [
      for (final s in sessions)
        if (s.entry.status == EntryStatus.finished)
          for (final w in s.sets)
            RecordSet(
              entryId: s.entry.id,
              setId: w.id,
              position: w.position,
              performedAt: s.entry.performedAt,
              reps: w.reps,
              weightKg: w.weightKg,
            ),
    ];

    test('ofSets gives the same records as of, in any row order', () {
      final sessions = [
        session('a', day: 1, sets: [(8, 60.0), (8, 60.0), (7, 57.5)]),
        session('b', day: 3, sets: [(8, 62.5), (6, 62.5)]),
        session('c', day: 2, sets: [(12, 50.0), (6, 61.0)]),
      ];
      final a = RecordRules.of(rw, sessions);
      final b = RecordRules.ofSets(rw, rows(sessions).reversed.toList());
      expect(b.kinds, a.kinds);
      for (final k in a.kinds) {
        expect(b[k]!.best.set.setId, a[k]!.best.set.setId);
        expect(b[k]!.best.value, a[k]!.best.value);
        expect(b[k]!.was.set.setId, a[k]!.was.set.setId);
      }
      expect(b.holderSetIds, a.holderSetIds);
    });

    test('ofSets: one session alone holds no record', () {
      final r = RecordRules.ofSets(
        rw,
        rows([
          session('a', day: 1, sets: [(8, 60.0), (8, 62.5)]),
        ]),
      );
      expect(r.isEmpty, isTrue);
    });

    test('ofSets: Reps only gives most reps', () {
      final r = RecordRules.ofSets(
        ro,
        rows([
          session('a', day: 1, sets: [(10, null)]),
          session('b', day: 2, sets: [(12, null)]),
        ]),
      );
      expect(r.kinds, [RecordKind.mostReps]);
      expect(r[RecordKind.mostReps]!.best.value, 12);
    });
  });

  group('PR-3 comparing', () {
    test('the first-ever session is not a record', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0), (8, 62.5)]),
      ]);
      expect(r.isEmpty, isTrue);
      expect(r.holderSetIds, isEmpty);
    });

    test('a tie is not a record: the earlier session keeps it', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5)]),
        session('c', day: 3, sets: [(8, 62.5)]),
      ]);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'b');
      expect(RecordRules.newAt(rw, sessionsTie, 'c'), isEmpty);
    });

    test('a session where everyone ties holds no record', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 60.0)]),
      ]);
      expect(r.isEmpty, isTrue);
    });

    test('ties inside a session: the first set holds it', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5), (8, 62.5), (6, 62.5)]),
      ]);
      expect(r[RecordKind.heaviest]!.best.set.setId, 'b1');
      expect(r[RecordKind.volume]!.best.set.setId, 'b1');
      expect(r.holderSetIds, {'b1'});
    });

    test('heaviest at equal weight in one session takes the most reps', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(6, 62.5), (8, 62.5)]),
      ]);
      expect(r[RecordKind.heaviest]!.best.set.setId, 'b2');
      expect(r[RecordKind.heaviest]!.best.set.reps, 8);
    });

    test('the same weight with more reps later is no new heaviest', () {
      final s = [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5)]),
        session('c', day: 3, sets: [(10, 62.5)]),
      ];
      final r = RecordRules.of(rw, s);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'b');
      expect(r[RecordKind.volume]!.best.set.entryId, 'c');
      expect(RecordRules.newAt(rw, s, 'c').map((n) => n.kind), [
        RecordKind.volume,
      ]);
    });

    test('compares in kg: display rounding never makes a record', () {
      // 17.6 lb is shown for both, but 8 kg beats 7.99 kg only in kg; the
      // reverse (a lower stored value that reads the same) is no record.
      final s = [
        session('a', day: 1, sets: [(5, 8.0)]),
        session('b', day: 2, sets: [(5, 7.99)]),
      ];
      expect(RecordRules.of(rw, s)[RecordKind.heaviest]!.best.value, 8);
      expect(RecordRules.newAt(rw, s, 'b'), isEmpty);
    });

    test('a back-dated session is compared with all other sessions', () {
      final s = [
        session('a', day: 5, sets: [(8, 60.0)]),
        session('b', day: 9, sets: [(8, 62.5)]),
        // Back-dated before both, but heavier than both: a record.
        session('old', day: 1, sets: [(8, 65.0)]),
      ];
      final r = RecordRules.of(rw, s);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'old');
      expect(r[RecordKind.heaviest]!.was.value, 62.5);
      expect(RecordRules.newAt(rw, s, 'old').map((n) => n.kind), [
        RecordKind.heaviest,
        RecordKind.volume,
      ]);
    });

    test('a back-dated session lighter than a later one is no record', () {
      final s = [
        session('a', day: 5, sets: [(8, 60.0)]),
        session('b', day: 9, sets: [(8, 62.5)]),
        session('old', day: 1, sets: [(8, 61.0)]),
      ];
      expect(RecordRules.newAt(rw, s, 'old'), isEmpty);
      expect(RecordRules.of(rw, s)[RecordKind.heaviest]!.best.set.entryId, 'b');
    });
  });

  group('edits and deletions recompute', () {
    final base = [
      session('a', day: 1, sets: [(8, 60.0)]),
      session('b', day: 2, sets: [(8, 62.5)]),
      session('c', day: 3, sets: [(8, 61.0)]),
    ];

    test('deleting the record session moves the record back', () {
      final r = RecordRules.of(rw, [base[0], base[2]]);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'c');
      expect(r[RecordKind.heaviest]!.was.value, 60);
    });

    test('editing a set down moves the record to another session', () {
      final edited = session('b', day: 2, sets: [(8, 55.0)]);
      final r = RecordRules.of(rw, [base[0], edited, base[2]]);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'c');
    });
  });

  group('PR-4 estimated one-rep max', () {
    test('Epley; a single is its own weight', () {
      expect(RecordRules.epley(100, 1), 100);
      expect(RecordRules.epley(100, 10), closeTo(133.333, 0.001));
    });

    test('counts only sets of 12 reps or fewer', () {
      final r = RecordRules.of(rw, [
        session('a', day: 1, sets: [(5, 100.0)]),
        session('b', day: 2, sets: [(20, 100.0), (6, 100.0)]),
      ]);
      final orm = r[RecordKind.oneRepMax]!;
      expect(orm.best.set.setId, 'b2');
      expect(orm.best.value, closeTo(120, 0.001));
    });

    test('is never announced and never marks a set', () {
      final s = [
        session('a', day: 1, sets: [(5, 100.0), (20, 50.0)]),
        // Only the one-rep max improves (6 x 100 beats 5 x 100); heaviest
        // ties and the volume 600 stays below 1000.
        session('b', day: 2, sets: [(6, 100.0)]),
      ];
      final r = RecordRules.of(rw, s);
      expect(r[RecordKind.oneRepMax]!.best.set.entryId, 'b');
      expect(RecordRules.newAt(rw, s, 'b'), isEmpty);
      expect(r.holderSetIds, isNot(contains('b1')));
    });
  });

  group('new record at finish (PR-5, A93)', () {
    test('lists the beaten kinds with the previous best', () {
      final s = [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5)]),
      ];
      final found = RecordRules.newAt(rw, s, 'b');
      expect(found.map((n) => n.kind), [
        RecordKind.heaviest,
        RecordKind.volume,
      ]);
      expect(found.first.best.value, 62.5);
      expect(found.first.was.value, 60);
      expect(found.first.was.set.reps, 8);
      expect(found[1].was.value, 480);
    });

    test('the first-ever session announces nothing', () {
      expect(
        RecordRules.newAt(rw, [
          session('a', day: 1, sets: [(8, 60.0)]),
        ], 'a'),
        isEmpty,
      );
    });

    test('an unknown or draft session announces nothing', () {
      final s = [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 70.0)], draft: true),
      ];
      expect(RecordRules.newAt(rw, s, 'b'), isEmpty);
      expect(RecordRules.newAt(rw, s, 'zz'), isEmpty);
    });

    test('announced records key by session, kind and value (RUN-15)', () {
      final found = RecordRules.newAt(rw, [
        session('a', day: 1, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 62.5)]),
      ], 'b');
      expect(found.first.announced, (
        entryId: 'b',
        kind: 'heaviest',
        value: 62.5,
      ));
    });
  });
}

final sessionsTie = [
  session('a', day: 1, sets: [(8, 60.0)]),
  session('b', day: 2, sets: [(8, 62.5)]),
  session('c', day: 3, sets: [(8, 62.5)]),
];

/// A timed session: [sets] are `(seconds, kg)`.
EntryDetail holds(
  String id, {
  required int day,
  required List<(int, double?)> sets,
}) {
  final d = session(id, day: day, sets: const []);
  return EntryDetail(
    entry: d.entry,
    exercise: d.exercise,
    sets: [
      for (var i = 0; i < sets.length; i++)
        WorkoutSet(
          id: '$id${i + 1}',
          entryId: id,
          position: i + 1,
          data: SetData.timed(
            durationSeconds: sets[i].$1,
            weightKg: sets[i].$2,
          ),
        ),
    ],
  );
}

/// A session of exercise `x` on day [day] of Oct 2026; set ids are the
/// entry id plus the position (`b1`, `b2`).
EntryDetail session(
  String id, {
  required int day,
  required List<(int, double?)> sets,
  bool draft = false,
}) => EntryDetail(
  entry: Entry(
    id: id,
    exerciseId: 'x',
    status: draft ? EntryStatus.draft : EntryStatus.finished,
    performedAt: ZonedInstant(
      DateTime.utc(2026, 10, day, 17).millisecondsSinceEpoch,
      0,
    ),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: draft ? null : 0,
  ),
  exercise: const Exercise(
    id: 'x',
    name: 'Bench Press',
    type: ExerciseType.repsWeight,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  sets: [
    for (var i = 0; i < sets.length; i++)
      WorkoutSet(
        id: '$id${i + 1}',
        entryId: id,
        position: i + 1,
        data: SetData(reps: sets[i].$1, weightKg: sets[i].$2),
      ),
  ],
);
