import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/hold.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/running_items.dart';

import '../helpers/exercises.dart';

void main() {
  // Wed 23 Dec 2026, 18:30 at +1:00.
  final now = ZonedInstant(
    DateTime.utc(2026, 12, 23, 17, 30).millisecondsSinceEpoch,
    60,
  );
  int ago({int days = 0, int hours = 0, int minutes = 0}) =>
      now.utcMillis -
      Duration(days: days, hours: hours, minutes: minutes).inMilliseconds;

  EntryDetail draft(
    String exerciseId, {
    required int createdAt,
    int sets = 0,
    int? seconds,
    EntryStatus status = EntryStatus.draft,
  }) => EntryDetail(
    entry: Entry(
      id: 'd-$exerciseId',
      exerciseId: exerciseId,
      status: status,
      performedAt: now,
      notes: null,
      createdAtMillis: createdAt,
      finishedAtMillis: null,
      durationSeconds: seconds,
    ),
    exercise: repsWeight,
    sets: [
      for (var k = 1; k <= sets; k++)
        WorkoutSet(
          id: '$exerciseId$k',
          entryId: 'd-$exerciseId',
          position: k,
          data: const SetData(reps: 8, weightKg: 40),
        ),
    ],
  );
  Hold hold(String exerciseId, int startedAt) => Hold(
    exerciseId: exerciseId,
    startedAtMillis: startedAt,
    goalSeconds: 60,
    setNumber: 1,
  );
  Map<String, RunningItem> of(List<EntryDetail> drafts, {Hold? hold}) =>
      RunningItems.of(drafts: drafts, hold: hold, now: now, retentionDays: 3);

  ExerciseSummary summary(String id) => ExerciseSummary(
    exercise: exerciseOf(ExerciseType.repsWeight, id: id),
    category: null,
    lastCompleted: null,
    topSet: null,
  );
  List<String> top(List<String> ids, Map<String, RunningItem> running) => [
    for (final s in RunningItems.onTop([
      for (final i in ids) summary(i),
    ], running))
      s.exercise.id,
  ];

  group('what runs (LIVE-1)', () {
    test(
      'a draft with sets, a cardio session, a hold before its first set',
      () {
        final running = of([
          draft('face', createdAt: ago(minutes: 5), sets: 2),
          draft('tread', createdAt: ago(minutes: 9), seconds: 750),
        ], hold: hold('plank', ago(minutes: 1)));
        expect(running.keys.toSet(), {'face', 'tread', 'plank'});
        expect(running['face']!.setCount, 2);
        expect(running['tread']!.durationSeconds, 750);
        expect(running['plank']!.setCount, 0);
      },
    );

    test('nothing logged yet, or finished: not running', () {
      expect(
        of([
          draft('empty', createdAt: ago(minutes: 1)),
          draft(
            'done',
            createdAt: ago(minutes: 1),
            sets: 1,
            status: EntryStatus.finished,
          ),
        ]),
        isEmpty,
      );
    });

    test('a hold on an exercise with sets: the draft counts', () {
      final running = of([
        draft('plank', createdAt: ago(hours: 1), sets: 2),
      ], hold: hold('plank', ago(minutes: 1)));
      expect(running['plank']!.setCount, 2);
      expect(running['plank']!.startedAtMillis, ago(hours: 1));
    });

    test('past its expiry: left out, though not purged yet (A154)', () {
      expect(of([draft('a', createdAt: ago(days: 3), sets: 1)]), isEmpty);
      expect(
        of([draft('a', createdAt: ago(days: 3) + 1, sets: 1)]),
        hasLength(1),
      );
    });

    test('the day it was started, in local time', () {
      LocalDate day(int createdAt) =>
          of([draft('a', createdAt: createdAt, sets: 1)])['a']!.startedOn;
      expect(day(ago(minutes: 1)), LocalDate(2026, 12, 23));
      // 00:10 and 23:50 local: 23:10 and 22:50 UTC on the 22nd.
      expect(day(ago(hours: 18, minutes: 20)), LocalDate(2026, 12, 23));
      expect(day(ago(hours: 18, minutes: 40)), LocalDate(2026, 12, 22));
    });
  });

  group('on top (LIVE-2)', () {
    test('the most recently started first, the rest as they were', () {
      final running = of([
        draft('c', createdAt: ago(days: 1), sets: 3),
        draft('d', createdAt: ago(minutes: 5), sets: 2),
      ]);
      expect(top(['a', 'b', 'c', 'd', 'e'], running), [
        'd', 'c', 'a', 'b', 'e', //
      ]);
    });

    test('started together: the list order', () {
      final at = ago(minutes: 5);
      final running = of([
        draft('d', createdAt: at, sets: 1),
        draft('b', createdAt: at, sets: 1),
      ]);
      expect(top(['a', 'b', 'c', 'd'], running), ['b', 'd', 'a', 'c']);
    });

    test('nothing running: the same list', () {
      expect(top(['a', 'b'], const {}), ['a', 'b']);
    });

    test('a running item that is not in the list (hidden) adds nothing', () {
      final running = of([draft('x', createdAt: ago(minutes: 1), sets: 1)]);
      expect(top(['a', 'b'], running), ['a', 'b']);
    });
  });

  group('routines', () {
    Routine routine(String id) =>
        Routine(id: id, name: id, exerciseIds: const [], createdAtMillis: 0);
    List<String> order(String? activeId) => [
      for (final r in RunningItems.routineOnTop([
        routine('push'),
        routine('pull'),
        routine('legs'),
      ], activeId))
        r.id,
    ];
    test('the one of the active run is first', () {
      expect(order('pull'), ['pull', 'push', 'legs']);
      expect(order(null), ['push', 'pull', 'legs']);
      expect(order('deleted'), ['push', 'pull', 'legs']);
    });
  });
}
