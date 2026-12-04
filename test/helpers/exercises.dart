import 'package:workoutlog/domain/models/models.dart';

/// An exercise of [type] for pure-domain tests: Use weight follows the
/// type (TIME-2) unless [useWeight] says otherwise.
Exercise exerciseOf(
  ExerciseType type, {
  bool? useWeight,
  int? timeGoalSeconds,
  String id = 'x',
  String name = 'Exercise',
}) => Exercise(
  id: id,
  name: name,
  type: type,
  categoryId: null,
  hidden: false,
  createdAtMillis: 0,
  useWeight: useWeight,
  timeGoalSeconds: timeGoalSeconds,
);

/// Shorthands for the four kinds of TIME-1 (sprint 8).
final repsWeight = exerciseOf(ExerciseType.repsWeight);
final repsOnly = exerciseOf(ExerciseType.repsOnly);
final timeOnly = exerciseOf(ExerciseType.timed);
final timeWeight = exerciseOf(ExerciseType.timed, useWeight: true);
