import 'models/models.dart';
import 'validation/names.dart';

/// Orderings for exercise lists.
abstract final class ExerciseOrder {
  /// The Exercises list (EX-8): most recent finished entry first; exercises
  /// never logged come last, sorted case-insensitively by name. Equal times
  /// also fall back to the name.
  static int byLastCompleted(ExerciseSummary a, ExerciseSummary b) {
    final la = a.lastCompleted;
    final lb = b.lastCompleted;
    if (la != null && lb != null) {
      final byTime = lb.utcMillis.compareTo(la.utcMillis);
      if (byTime != 0) return byTime;
    } else if (la != null) {
      return -1;
    } else if (lb != null) {
      return 1;
    }
    return byName(a, b);
  }

  /// Case-insensitive by name (Hidden items).
  static int byName(ExerciseSummary a, ExerciseSummary b) =>
      NameRules.key(a.exercise.name).compareTo(NameRules.key(b.exercise.name));
}
