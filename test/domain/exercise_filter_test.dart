import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/exercise_filter.dart';
import 'package:workoutlog/domain/models/models.dart';

ExerciseSummary summary(String name, [String? categoryId]) => ExerciseSummary(
  exercise: Exercise(
    id: name,
    name: name,
    type: ExerciseType.repsWeight,
    categoryId: categoryId,
    hidden: false,
    createdAtMillis: 0,
  ),
  category: categoryId == null
      ? null
      : Category(
          id: categoryId,
          name: categoryId,
          hidden: false,
          createdAtMillis: 0,
        ),
  lastCompleted: null,
  topSet: null,
);

void main() {
  final all = [
    summary('Bench Press', 'chest'),
    summary('Incline Press', 'chest'),
    summary('Squat', 'legs'),
    summary('Plank'),
  ];
  List<String> names(List<ExerciseSummary> l) => [
    for (final s in l) s.exercise.name,
  ];

  group('filterExercises (EX-9)', () {
    test('no filter keeps everything in order', () {
      expect(names(filterExercises(all)), names(all));
    });

    test('case-insensitive substring on the name', () {
      expect(names(filterExercises(all, query: ' PRESS ')), [
        'Bench Press',
        'Incline Press',
      ]);
      expect(names(filterExercises(all, query: 'lan')), ['Plank']);
    });

    test('category filter', () {
      expect(names(filterExercises(all, categoryId: 'legs')), ['Squat']);
    });

    test('search AND category', () {
      expect(names(filterExercises(all, query: 'bench', categoryId: 'chest')), [
        'Bench Press',
      ]);
      expect(
        filterExercises(all, query: 'squat', categoryId: 'chest'),
        isEmpty,
      );
    });

    test('exercises without a (visible) category never match a category', () {
      expect(names(filterExercises(all, categoryId: 'chest')), [
        'Bench Press',
        'Incline Press',
      ]);
    });
  });
}
