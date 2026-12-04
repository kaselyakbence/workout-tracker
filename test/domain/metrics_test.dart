import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/models/models.dart';
import '../helpers/exercises.dart';

SetData s(int reps, [double? kg]) => SetData(reps: reps, weightKg: kg);

EntryDetail detail(List<SetData> sets) => EntryDetail(
  entry: const Entry(
    id: 'e',
    exerciseId: 'x',
    status: EntryStatus.finished,
    performedAt: ZonedInstant(0, 0),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: 0,
  ),
  exercise: const Exercise(
    id: 'x',
    name: 'X',
    type: ExerciseType.repsWeight,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  sets: [
    for (var i = 0; i < sets.length; i++)
      WorkoutSet(id: '$i', entryId: 'e', position: i + 1, data: sets[i]),
  ],
);

void main() {
  group('volume (UNIT-9, D12)', () {
    test('sums reps x weight', () {
      expect(volumeKg([s(8, 40), s(6, 50)]), 8 * 40 + 6 * 50);
    });

    test('sets without weight contribute nothing', () {
      expect(volumeKg([s(12), s(8, 10)]), 80);
      expect(volumeKg([s(12)]), 0);
      expect(volumeKg([]), 0);
    });

    test('bodyweight sets (0 kg) contribute 0', () {
      expect(volumeKg([s(6, 0), s(8, 5)]), 40);
    });
  });

  group('top set (D12)', () {
    test('highest weight wins', () {
      expect(topSet([s(10, 40), s(5, 60), s(8, 50)], repsWeight), s(5, 60));
    });

    test('weight tie is broken by more reps', () {
      expect(topSet([s(6, 60), s(8, 60), s(7, 60)], repsWeight), s(8, 60));
    });

    test('full tie keeps the earliest set', () {
      final first = s(8, 60);
      final result = topSet([first, s(8, 60)], repsWeight);
      expect(identical(result, first), isTrue);
    });

    test('reps only: highest reps', () {
      expect(topSet([s(10), s(15), s(12)], repsOnly), s(15));
    });

    test('no sets', () {
      expect(topSet([], repsWeight), isNull);
    });

    test('Use weight decides, not the stored type (TIME-3)', () {
      expect(
        topSet([
          s(12, 0),
          s(8, 20),
        ], exerciseOf(ExerciseType.repsOnly, useWeight: true)),
        s(8, 20),
      );
      expect(
        topSet([
          s(12, 0),
          s(8, 20),
        ], exerciseOf(ExerciseType.repsWeight, useWeight: false)),
        s(12, 0),
      );
    });

    test('timed: the longest hold, then the heavier weight (TIME-14)', () {
      const a = SetData.timed(durationSeconds: 45, weightKg: 10);
      const b = SetData.timed(durationSeconds: 60);
      const c = SetData.timed(durationSeconds: 60, weightKg: 5);
      expect(topSet([a, b], timeOnly), b);
      expect(topSet([a, b, c], timeWeight), c);
    });
  });

  group('graph metrics (GRAPH-1)', () {
    final sets = [s(8, 40), s(10, 35), s(6, 45)];

    test('offered metrics per type', () {
      expect(GraphMetric.forExercise(repsWeight), [
        GraphMetric.maxWeight,
        GraphMetric.volume,
        GraphMetric.maxReps,
      ]);
      expect(GraphMetric.forExercise(repsOnly), [
        GraphMetric.maxReps,
        GraphMetric.totalReps,
      ]);
    });

    test('values', () {
      expect(GraphMetric.maxWeight.valueOf(sets), 45);
      expect(GraphMetric.volume.valueOf(sets), 320 + 350 + 270);
      expect(GraphMetric.maxReps.valueOf(sets), 10);
      expect(GraphMetric.totalReps.valueOf(sets), 24);
    });

    test('no data', () {
      for (final m in GraphMetric.values) {
        expect(m.valueOf([]), isNull, reason: '$m');
      }
      // TIME-3 (sprint 8): with Use weight on, sessions from before it
      // read as 0.
      expect(GraphMetric.maxWeight.valueOf([s(10)]), 0);
    });

    test('offered metrics by Count and Use weight (TIME-14, Q92)', () {
      expect(GraphMetric.forExercise(timeOnly), [GraphMetric.longestHold]);
      expect(GraphMetric.forExercise(timeWeight), [
        GraphMetric.longestHold,
        GraphMetric.maxWeight,
      ]);
      expect(
        GraphMetric.forExercise(
          exerciseOf(ExerciseType.repsOnly, useWeight: true),
        ),
        GraphMetric.forExercise(repsWeight),
      );
      expect(
        GraphMetric.forExercise(
          exerciseOf(ExerciseType.repsWeight, useWeight: false),
        ),
        GraphMetric.forExercise(repsOnly),
      );
      expect(GraphMetric.forExercise(exerciseOf(ExerciseType.cardio)), isEmpty);
      expect(GraphMetric.longestHold.isTime, isTrue);
      expect(GraphMetric.longestHold.isWeight, isFalse);
    });

    test('longest hold; time sets have no volume or reps (PR-17)', () {
      const holds = [
        SetData.timed(durationSeconds: 45, weightKg: 10),
        SetData.timed(durationSeconds: 60),
        SetData.timed(durationSeconds: 30, weightKg: 12.5),
      ];
      expect(GraphMetric.longestHold.valueOf(holds), 60);
      expect(GraphMetric.maxWeight.valueOf(holds), 12.5);
      expect(GraphMetric.longestHold.valueOf([s(8, 40)]), isNull);
      expect(volumeKg(holds), 0);
      expect(setVolumeKg(holds.first), 0);
      expect(longestHoldSeconds(holds), 60);
      expect(totalHoldSeconds(holds), 135);
      expect(longestHoldSeconds([s(8)]), isNull);
    });

    test('weight metrics are converted for display', () {
      expect(GraphMetric.maxWeight.isWeight, isTrue);
      expect(GraphMetric.volume.isWeight, isTrue);
      expect(GraphMetric.maxReps.isWeight, isFalse);
    });
  });

  group('workout totals (HOME-3)', () {
    test('hand-computed example', () {
      final totals = workoutTotals([
        detail([s(6, 0), s(6, 0), s(8, 0), s(8, 0), s(8, 5)]),
        detail([s(8, 8), s(8, 8), s(8, 8), s(8, 8)]),
        detail([s(12, 52)]),
      ]);
      expect(totals.exercises, 3);
      expect(totals.sets, 10);
      expect(totals.reps, 36 + 32 + 12);
      expect(totals.volumeKg, 40 + 256 + 624);
    });

    test('empty', () {
      expect(workoutTotals([]), (
        exercises: 0,
        sets: 0,
        reps: 0,
        volumeKg: 0.0,
      ));
    });
  });
}
