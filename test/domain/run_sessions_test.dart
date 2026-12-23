import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/rating.dart';
import 'package:workoutlog/domain/run_sessions.dart';

import '../helpers/exercises.dart';

/// Which run a session belongs to (RATE-12, HOME-18, Q100).
void main() {
  Entry entry({
    String? runId,
    int? finishedAt = 150,
    EntryStatus status = EntryStatus.finished,
  }) => Entry(
    id: 'e',
    exerciseId: 'x',
    status: status,
    performedAt: const ZonedInstant(0, 0),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: finishedAt,
    runId: runId,
  );

  RoutineCompletion run(String id, int start, int end, {String? runId}) =>
      RoutineCompletion(
        id: id,
        routineId: null,
        routineName: id,
        startedAtMillis: start,
        finishedAt: ZonedInstant(end, 60),
        runId: runId,
      );

  String? owner(Entry e, List<RoutineCompletion> runs) =>
      RunSessions.ownerOf(e, runs)?.id;

  test('the link decides, whatever the time', () {
    final runs = [
      run('a', 100, 200, runId: 'ra'),
      run('b', 0, 50, runId: 'rb'),
    ];
    expect(owner(entry(runId: 'rb'), runs), 'b');
    expect(owner(entry(runId: 'ra', finishedAt: 999), runs), 'a');
    expect(owner(entry(runId: 'gone'), runs), isNull);
  });

  test('a run with a link never takes a session without one', () {
    expect(owner(entry(), [run('a', 100, 200, runId: 'ra')]), isNull);
  });

  test('a run without a link takes the unlinked sessions finished in its '
      'window, both ends included', () {
    final runs = [run('a', 100, 200)];
    for (final (at, expected) in [
      (99, null),
      (100, 'a'),
      (200, 'a'),
      (201, null),
      (null, null),
    ]) {
      expect(owner(entry(finishedAt: at), runs), expected, reason: '$at');
    }
    expect(owner(entry(runId: 'other'), runs), isNull);
  });

  test('two windows match: the newer run, in any order', () {
    final runs = [run('old', 100, 180), run('new', 120, 200)];
    expect(owner(entry(), runs), 'new');
    expect(owner(entry(), runs.reversed.toList()), 'new');
    expect(owner(entry(), [run('a', 0, 200), run('b', 0, 200)]), 'b');
  });

  test('a draft belongs to no run', () {
    final e = entry(runId: 'ra', status: EntryStatus.draft);
    expect(owner(e, [run('a', 100, 200, runId: 'ra')]), isNull);
  });

  test("a run's start is on its finish's wall clock (RATE-8)", () {
    expect(run('a', 100, 200).startedAt, const ZonedInstant(100, 60));
  });

  test('an editor is changed when the score or the trimmed note differs', () {
    bool changed(int? rating, String? note) => RatingRules.changed(
      rating: rating,
      rawNote: note,
      storedRating: 4,
      storedNote: 'Good',
    );
    expect(changed(4, ' Good \n'), isFalse);
    expect(changed(null, 'Good'), isTrue);
    expect(changed(4, ''), isTrue);
    expect(
      RatingRules.changed(
        rating: null,
        rawNote: '  ',
        storedRating: null,
        storedNote: null,
      ),
      isFalse,
    );
  });

  group('SessionsByRun (CAL-7 to CAL-10, HOME-14 to HOME-16)', () {
    EntryDetail session(
      String name,
      int at, {
      String? runId,
      int sets = 1,
      ExerciseType type = ExerciseType.repsWeight,
      EntryStatus status = EntryStatus.finished,
    }) => EntryDetail(
      entry: Entry(
        id: '$name$at',
        exerciseId: name,
        status: status,
        performedAt: ZonedInstant(at, 0),
        notes: null,
        createdAtMillis: at,
        finishedAtMillis: status == EntryStatus.draft ? null : at,
        runId: runId,
      ),
      exercise: exerciseOf(type, name: name),
      sets: [
        for (var i = 0; i < sets; i++)
          WorkoutSet(
            id: '$name$at-$i',
            entryId: '$name$at',
            position: i + 1,
            data: const SetData(reps: 5, weightKg: 10),
          ),
      ],
    );

    List<String?> names(List<SessionBlock> blocks) => [
      for (final b in blocks) b.run?.routineName,
    ];
    List<String> exercises(SessionBlock b) => [
      for (final s in b.sessions) s.exercise.name,
    ];

    test('two routines and loose exercises: a block each, the loose last, '
        'earliest first or newest first', () {
      final day = SessionsByRun.of(
        [
          session('Bench', 400, runId: 'p'),
          session('Curl', 300),
          session('Halo', 110, runId: 'c', sets: 2),
          session('Pull-Up', 350),
          session('Machine', 120, runId: 'c', sets: 3),
        ],
        [run('Push', 390, 420, runId: 'p'), run('Core', 100, 200, runId: 'c')],
      );
      expect(names(day.earliestFirst), ['Core', 'Push', null]);
      expect(names(day.newestFirst), ['Push', 'Core', null]);
      expect(day.showsStartTimes, isTrue);
      // Newest first inside a block and over the whole workout.
      expect(exercises(day.runs.first), ['Machine', 'Halo']);
      expect(day.runs.first.setCount, 5);
      expect(exercises(day.earliestFirst.last), ['Pull-Up', 'Curl']);
      expect(
        [for (final s in day.sessions) s.exercise.name],
        ['Bench', 'Pull-Up', 'Curl', 'Machine', 'Halo'],
      );
    });

    test('one routine: no start time; no loose exercises: no block for '
        'them', () {
      final day = SessionsByRun.of(
        [session('Halo', 110, runId: 'c')],
        [run('Core', 100, 200, runId: 'c')],
      );
      expect(names(day.earliestFirst), ['Core']);
      expect(day.showsStartTimes, isFalse);
      expect(day.loose, isEmpty);
    });

    test('the same routine done twice gives two blocks', () {
      final day = SessionsByRun.of(
        [session('Halo', 110, runId: 'c1'), session('Halo', 510, runId: 'c2')],
        [
          const RoutineCompletion(
            id: '2',
            routineId: 'core',
            routineName: 'Core',
            startedAtMillis: 500,
            finishedAt: ZonedInstant(600, 0),
            runId: 'c2',
          ),
          const RoutineCompletion(
            id: '1',
            routineId: 'core',
            routineName: 'Core',
            startedAtMillis: 100,
            finishedAt: ZonedInstant(200, 0),
            runId: 'c1',
          ),
        ],
      );
      expect([for (final b in day.earliestFirst) b.run!.id], ['1', '2']);
      expect([for (final b in day.runs) b.sessions.length], [1, 1]);
    });

    test('a run without a completion (in progress, or deleted during its '
        'run) is loose; a run without a session here gives no block', () {
      final day = SessionsByRun.of(
        [session('Halo', 110, runId: 'active')],
        [run('Other day', 0, 50, runId: 'x')],
      );
      expect(names(day.earliestFirst), [null]);
      expect(day.runs, isEmpty);
    });

    test('cardio inside a routine stays in its block; alone it is loose', () {
      final day = SessionsByRun.of(
        [
          session(
            'Rowing',
            120,
            runId: 'c',
            sets: 0,
            type: ExerciseType.cardio,
          ),
          session('Treadmill', 300, sets: 0, type: ExerciseType.cardio),
        ],
        [run('Core', 100, 200, runId: 'c')],
      );
      expect(exercises(day.runs.single), ['Rowing']);
      expect(exercises(day.newestFirst.last), ['Treadmill']);
    });

    test('an old run without a link by its window (RATE-12)', () {
      final day = SessionsByRun.of(
        [session('Halo', 110), session('Curl', 300)],
        [run('Core', 100, 200)],
      );
      expect(names(day.earliestFirst), ['Core', null]);
    });

    test('drafts are left out; the same exercise twice is named once but '
        'counts as two sessions', () {
      final day = SessionsByRun.of([
        session('Halo', 110),
        session('Halo', 130, sets: 2),
        session('Bench', 140, status: EntryStatus.draft),
      ]);
      final block = day.earliestFirst.single;
      expect(block.exerciseNames, ['Halo']);
      expect((block.sessions.length, block.setCount), (2, 3));
      expect(SessionsByRun.of(const []).isEmpty, isTrue);
      expect(SessionsByRun.of(const []).earliestFirst, isEmpty);
    });
  });
}
