import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/rating.dart';
import 'package:workoutlog/domain/run_sessions.dart';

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
}
