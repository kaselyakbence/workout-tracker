import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/records.dart';
import 'package:workoutlog/domain/records_list.dart';
import '../helpers/exercises.dart';

/// Sprint 7, X5: the Records screen's cards (PR-8): one per exercise with
/// records, the newest first, NEW for the last 7 days, the search and the
/// "Last 30 days" chip, hidden exercises left out (A89).
void main() {
  // The fixed Clock's day: Mon 12 Oct 2026.
  final today = LocalDate(2026, 10, 12);

  group('cards', () {
    test('one card per exercise with records, the newest record first', () {
      final cards = RecordsListRules.cards([
        item('Squat', [(9, 20, 95.0), (10, 6, 100.0)]),
        item('Bench Press', [(9, 27, 60.0), (10, 11, 62.5)]),
        item('Pec Fly', [(8, 30, 40.0), (9, 12, 45.0)]),
        item('Lone', [(10, 10, 50.0)]), // one session: no record
      ], today: today);
      expect(cards.map((c) => c.exercise.name), [
        'Bench Press',
        'Squat',
        'Pec Fly',
      ]);
      expect(cards.first.latest.localDate, LocalDate(2026, 10, 11));
      expect(cards.first.headline.kind, RecordKind.heaviest);
    });

    test('NEW marks a record from the last 7 days, today included', () {
      final cards = RecordsListRules.cards([
        item('Today', [(9, 1, 50.0), (10, 12, 60.0)]),
        item('Six days', [(9, 1, 50.0), (10, 6, 60.0)]),
        item('Seven days', [(9, 1, 50.0), (10, 5, 60.0)]),
      ], today: today);
      expect(
        {for (final c in cards) c.exercise.name: c.isNew},
        {'Today': true, 'Six days': true, 'Seven days': false},
      );
    });

    test('Last 30 days keeps the cards whose newest record is that recent', () {
      final cards = RecordsListRules.cards(
        [
          item('Recent', [(8, 1, 50.0), (9, 13, 60.0)]),
          item('Old', [(8, 1, 50.0), (9, 12, 60.0)]),
        ],
        today: today,
        range: RecordsRange.last30Days,
      );
      expect(cards.map((c) => c.exercise.name), ['Recent']);
    });

    test('the search matches part of the name, any case, trimmed', () {
      final items = [
        item('Bench Press', [(9, 1, 50.0), (9, 2, 60.0)]),
        item('Incline Press', [(9, 1, 50.0), (9, 3, 60.0)]),
        item('Squat', [(9, 1, 50.0), (9, 4, 60.0)]),
      ];
      expect(
        RecordsListRules.cards(
          items,
          today: today,
          query: '  PRESS ',
        ).map((c) => c.exercise.name),
        ['Incline Press', 'Bench Press'],
      );
      expect(
        RecordsListRules.cards(items, today: today, query: 'xyz'),
        <RecordsCard>[],
      );
    });

    test('hidden exercises are not listed (A89)', () {
      final cards = RecordsListRules.cards([
        item('Hidden', [(9, 1, 50.0), (9, 2, 60.0)], hidden: true),
      ], today: today);
      expect(cards, isEmpty);
    });

    test('a Reps only card leads with Most reps', () {
      final cards = RecordsListRules.cards([
        item('Pull-Up', [(9, 1, null), (9, 2, null)], repsOnly: true),
      ], today: today);
      expect(cards.single.headline.kind, RecordKind.mostReps);
    });
  });

  group('headline and latest', () {
    test('the card line is the heaviest weight when there is one', () {
      final r = records([(9, 1, 60.0, 8), (9, 2, 62.5, 8)]);
      expect(RecordsListRules.headline(r)!.kind, RecordKind.heaviest);
    });

    test('without a heaviest record, the best set volume leads', () {
      // Same weight (a tie for the heaviest), more reps: volume only.
      final r = records([(9, 1, 60.0, 6), (9, 2, 60.0, 8)]);
      expect(r[RecordKind.heaviest], isNull);
      expect(RecordsListRules.headline(r)!.kind, RecordKind.volume);
    });

    test('latest is the newest date of any of its records', () {
      // The heaviest is on 2 Sep; the volume record is later, on 3 Sep.
      final r = records([(9, 1, 60.0, 5), (9, 2, 70.0, 3), (9, 3, 62.5, 10)]);
      expect(r[RecordKind.heaviest]!.best.set.entryId, 'e1');
      expect(RecordsListRules.latest(r)!.localDate, LocalDate(2026, 9, 3));
    });

    test('no records: no headline and no latest', () {
      expect(RecordsListRules.headline(ExerciseRecords.empty), isNull);
      expect(RecordsListRules.latest(ExerciseRecords.empty), isNull);
    });
  });
}

/// An exercise and its records from one-set sessions `(month, day, kg)`
/// (10 reps each; a null weight is a Reps only set of 10, then 12...).
(Exercise, ExerciseRecords) item(
  String name,
  List<(int, int, double?)> sessions, {
  bool hidden = false,
  bool repsOnly = false,
}) {
  final exercise = Exercise(
    id: name,
    name: name,
    type: repsOnly ? ExerciseType.repsOnly : ExerciseType.repsWeight,
    categoryId: null,
    hidden: hidden,
    createdAtMillis: 0,
  );
  final sets = [
    for (var i = 0; i < sessions.length; i++)
      RecordSet(
        entryId: '$name$i',
        setId: '$name${i}s',
        position: 1,
        performedAt: at(sessions[i].$1, sessions[i].$2),
        reps: 10 + i,
        weightKg: sessions[i].$3,
      ),
  ];
  return (exercise, RecordRules.ofSets(exercise, sets));
}

/// Reps and weight records from one-set sessions `(month, day, kg, reps)`;
/// entry ids are `e0`, `e1`...
ExerciseRecords records(List<(int, int, double, int)> sessions) =>
    RecordRules.ofSets(exerciseOf(ExerciseType.repsWeight), [
      for (var i = 0; i < sessions.length; i++)
        RecordSet(
          entryId: 'e$i',
          setId: 'e${i}s',
          position: 1,
          performedAt: at(sessions[i].$1, sessions[i].$2),
          reps: sessions[i].$4,
          weightKg: sessions[i].$3,
        ),
    ]);

ZonedInstant at(int month, int day) => ZonedInstant(
  DateTime.utc(2026, month, day, 15).millisecondsSinceEpoch,
  120,
);
