import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/unusual_values.dart';
import '../helpers/exercises.dart';

/// WARN-4 to WARN-6, WARN-10: the unusual-value check.
void main() {
  group('UnusualReference.of (WARN-4)', () {
    test('fewer than 3 sessions: nothing is checked', () {
      expect(UnusualReference.of(const <double>[]), isNull);
      expect(UnusualReference.of(const [60, 62.5]), isNull);
    });

    test('median and highest of the newest 5 only', () {
      // Newest first; the sixth (500) is older than the window.
      final r = UnusualReference.of(const [60, 70, 50, 65, 55, 500])!;
      expect(r.median, 60);
      expect(r.highest, 70);
    });

    test('an even count takes the mean of the middle two', () {
      final r = UnusualReference.of(const [60, 70, 50, 80])!;
      expect(r.median, 65);
      expect(r.highest, 80);
    });

    test('a reference of 0 checks nothing (all sessions at 0 kg)', () {
      expect(UnusualReference.of(const [0, 0, 0]), isNull);
      expect(UnusualReference.of(const [0, 0, 60]), isNull);
    });
  });

  group('UnusualValues.check (WARN-5)', () {
    final ref = UnusualReference.of(const [60, 60, 55, 62.5, 60])!;

    test('weight: above 2 times the highest is too high', () {
      expect(UnusualValues.check(125, ref, UnusualKind.weight), isNull);
      final w = UnusualValues.check(125.5, ref, UnusualKind.weight)!;
      expect(w.direction, UnusualDirection.high);
      expect(w.usual, 60);
      expect(
        UnusualValues.check(620, ref, UnusualKind.weight)!.direction,
        UnusualDirection.high,
      );
    });

    test('weight: below 0.2 times the median is too low', () {
      expect(UnusualValues.check(12, ref, UnusualKind.weight), isNull);
      final w = UnusualValues.check(11.9, ref, UnusualKind.weight)!;
      expect(w.direction, UnusualDirection.low);
      expect(UnusualValues.check(6, ref, UnusualKind.weight)!.usual, 60);
    });

    test('a normal value is not warned', () {
      expect(UnusualValues.check(70, ref, UnusualKind.weight), isNull);
    });

    test('reps use the same factors', () {
      final reps = UnusualReference.of(const [12, 12, 10])!;
      expect(UnusualValues.check(24, reps, UnusualKind.reps), isNull);
      expect(
        UnusualValues.check(80, reps, UnusualKind.reps)!.direction,
        UnusualDirection.high,
      );
      expect(
        UnusualValues.check(2, reps, UnusualKind.reps)!.direction,
        UnusualDirection.low,
      );
    });

    test('durations: above 2.5 times the longest, below 0.2 times the '
        'median', () {
      final d = UnusualReference.of(const [1800, 1800, 2400])!;
      expect(UnusualValues.check(6000, d, UnusualKind.duration), isNull);
      expect(
        UnusualValues.check(6001, d, UnusualKind.duration)!.direction,
        UnusualDirection.high,
      );
      expect(UnusualValues.check(360, d, UnusualKind.duration), isNull);
      expect(
        UnusualValues.check(359, d, UnusualKind.duration)!.direction,
        UnusualDirection.low,
      );
    });

    test('body weight: 30% above or below the median (WARN-6)', () {
      final b = UnusualReference.of(const [72, 71, 73, 72])!;
      expect(b.median, 72);
      expect(UnusualValues.check(93.6, b, UnusualKind.bodyWeight), isNull);
      expect(
        UnusualValues.check(93.7, b, UnusualKind.bodyWeight)!.direction,
        UnusualDirection.high,
      );
      expect(UnusualValues.check(50.4, b, UnusualKind.bodyWeight), isNull);
      expect(
        UnusualValues.check(50.3, b, UnusualKind.bodyWeight)!.direction,
        UnusualDirection.low,
      );
    });

    test('no reference: never warned (a new exercise)', () {
      expect(UnusualValues.check(620, null, UnusualKind.weight), isNull);
    });
  });

  group('WARN-10: weights compare in kg', () {
    final ref = UnusualReference.of(const [60, 60, 60])!;

    test('a weight typed in lb is converted before the check', () {
      final kg300lb = UnitConverter.displayToKg(300, WeightUnit.lb); // 136.1 kg
      final kg260lb = UnitConverter.displayToKg(260, WeightUnit.lb); // 117.9 kg
      expect(UnusualValues.check(kg300lb, ref, UnusualKind.weight), isNotNull);
      expect(UnusualValues.check(kg260lb, ref, UnusualKind.weight), isNull);
    });
  });

  group('per exercise kind (WARN-4, WARN-5)', () {
    test('Reps and weight checks the weight, Reps only the reps', () {
      expect(UnusualValues.kindsFor(repsWeight), [UnusualKind.weight]);
      expect(UnusualValues.kindsFor(repsOnly), [UnusualKind.reps]);
      // Cardio checks its duration, after Finish session (WARN-6).
      expect(UnusualValues.kindsFor(exerciseOf(ExerciseType.cardio)), [
        UnusualKind.duration,
      ]);
    });

    test('Use weight decides between weight and reps; a timed exercise '
        'checks the time first (TIME-3, WARN-5)', () {
      expect(
        UnusualValues.kindsFor(
          exerciseOf(ExerciseType.repsOnly, useWeight: true),
        ),
        [UnusualKind.weight],
      );
      expect(
        UnusualValues.kindsFor(
          exerciseOf(ExerciseType.repsWeight, useWeight: false),
        ),
        [UnusualKind.reps],
      );
      expect(UnusualValues.kindsFor(timeOnly), [UnusualKind.duration]);
      expect(UnusualValues.kindsFor(timeWeight), [
        UnusualKind.duration,
        UnusualKind.weight,
      ]);
    });

    test('strength: the heaviest set of each of the last 5 finished '
        'sessions', () {
      final sessions = [
        session('e', day: 5, sets: [(8, 60.0), (6, 62.5)]),
        session('d', day: 4, sets: [(8, 60.0)]),
        session('c', day: 3, sets: [(10, 55.0), (8, 57.5)]),
      ];
      final r = UnusualValues.strengthReference(sessions, UnusualKind.weight)!;
      expect(r.median, 60);
      expect(r.highest, 62.5);
    });

    test('Reps only: the set with the most reps', () {
      final sessions = [
        session('c', day: 3, sets: [(12, null), (10, null)], repsOnly: true),
        session('b', day: 2, sets: [(11, null)], repsOnly: true),
        session('a', day: 1, sets: [(9, null), (12, null)], repsOnly: true),
      ];
      final r = UnusualValues.strengthReference(sessions, UnusualKind.reps)!;
      expect(r.median, 12);
    });

    test('a bodyweight set (no weight) counts as 0 kg', () {
      final sessions = [
        session('c', day: 3, sets: [(8, null)]),
        session('b', day: 2, sets: [(8, 20.0)]),
        session('a', day: 1, sets: [(8, 20.0)]),
      ];
      final r = UnusualValues.strengthReference(sessions, UnusualKind.weight)!;
      expect(r.median, 20);
    });

    test('drafts are ignored', () {
      final sessions = [
        session('d', day: 4, sets: [(8, 600.0)], draft: true),
        session('c', day: 3, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 60.0)]),
      ];
      expect(
        UnusualValues.strengthReference(sessions, UnusualKind.weight),
        isNull,
      );
    });

    test('the session being edited is ignored (WARN-4, WARN-8)', () {
      final sessions = [
        session('d', day: 4, sets: [(8, 60.0)]),
        session('c', day: 3, sets: [(8, 60.0)]),
        session('b', day: 2, sets: [(8, 60.0)]),
      ];
      expect(
        UnusualValues.strengthReference(
          sessions,
          UnusualKind.weight,
          excludeEntryId: 'd',
        ),
        isNull,
      );
      expect(
        UnusualValues.strengthReference(sessions, UnusualKind.weight),
        isNotNull,
      );
    });

    test('cardio: the total duration of the last 5 finished sessions', () {
      final sessions = [
        cardio('c', day: 3, seconds: 1800),
        cardio('b', day: 2, seconds: 1500),
        cardio('a', day: 1, seconds: 2100),
      ];
      final r = UnusualValues.cardioReference(sessions)!;
      expect(r.median, 1800);
      expect(r.highest, 2100);
      expect(UnusualValues.cardioReference(sessions.sublist(1)), isNull);
    });

    test('body weight: the last 5 entries, the edited one left out', () {
      final entries = [
        body('d', 72),
        body('c', 71),
        body('b', 73),
        body('a', 90),
      ];
      expect(UnusualValues.bodyWeightReference(entries)!.median, 72.5);
      expect(
        UnusualValues.bodyWeightReference(entries, excludeId: 'd')!.median,
        73,
      );
      expect(UnusualValues.bodyWeightReference(entries.sublist(2)), isNull);
    });
  });

  group('firstUnusual (WARN-8)', () {
    final ref = UnusualReference.of(const [60, 60, 60])!;

    test('the first unusual row, by position', () {
      final found = UnusualValues.firstUnusual(
        const [60, 60, 600, 5],
        ref,
        UnusualKind.weight,
      )!;
      expect(found.index, 2);
      expect(found.warning.direction, UnusualDirection.high);
    });

    test('none unusual', () {
      expect(
        UnusualValues.firstUnusual(const [60, 62], ref, UnusualKind.weight),
        isNull,
      );
    });
  });
}

EntryDetail session(
  String id, {
  required int day,
  required List<(int, double?)> sets,
  bool draft = false,
  bool repsOnly = false,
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
  exercise: Exercise(
    id: 'x',
    name: 'Bench Press',
    type: repsOnly ? ExerciseType.repsOnly : ExerciseType.repsWeight,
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

EntryDetail cardio(String id, {required int day, required int seconds}) =>
    EntryDetail(
      entry: Entry(
        id: id,
        exerciseId: 'run',
        status: EntryStatus.finished,
        performedAt: ZonedInstant(
          DateTime.utc(2026, 10, day, 17).millisecondsSinceEpoch,
          0,
        ),
        notes: null,
        createdAtMillis: 0,
        finishedAtMillis: 0,
        durationSeconds: seconds,
      ),
      exercise: const Exercise(
        id: 'run',
        name: 'Running',
        type: ExerciseType.cardio,
        categoryId: null,
        hidden: false,
        createdAtMillis: 0,
      ),
      sets: const [],
    );

BodyMeasurement body(String id, double kg) => BodyMeasurement(
  id: id,
  measuredAt: const ZonedInstant(0, 0),
  weightKg: kg,
  bodyFatPercent: null,
  notes: null,
  values: const [],
);
