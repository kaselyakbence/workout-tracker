import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/models/models.dart';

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
      expect(
        topSet([s(10, 40), s(5, 60), s(8, 50)], ExerciseType.repsWeight),
        s(5, 60),
      );
    });

    test('weight tie is broken by more reps', () {
      expect(
        topSet([s(6, 60), s(8, 60), s(7, 60)], ExerciseType.repsWeight),
        s(8, 60),
      );
    });

    test('full tie keeps the earliest set', () {
      final first = s(8, 60);
      final result = topSet([first, s(8, 60)], ExerciseType.repsWeight);
      expect(identical(result, first), isTrue);
    });

    test('reps only: highest reps', () {
      expect(topSet([s(10), s(15), s(12)], ExerciseType.repsOnly), s(15));
    });

    test('no sets', () {
      expect(topSet([], ExerciseType.repsWeight), isNull);
    });
  });

  group('graph metrics (GRAPH-1)', () {
    final sets = [s(8, 40), s(10, 35), s(6, 45)];

    test('offered metrics per type', () {
      expect(GraphMetric.forType(ExerciseType.repsWeight), [
        GraphMetric.maxWeight,
        GraphMetric.volume,
        GraphMetric.maxReps,
      ]);
      expect(GraphMetric.forType(ExerciseType.repsOnly), [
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
      expect(GraphMetric.maxWeight.valueOf([s(10)]), isNull);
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
