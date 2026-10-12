import 'models/models.dart';

/// Applies the Exercises list filters (PRODUCT_SPEC EX-9): a
/// case-insensitive substring match on the name AND the selected category
/// (`null` = "All"). Order is preserved.
List<ExerciseSummary> filterExercises(
  List<ExerciseSummary> summaries, {
  String query = '',
  String? categoryId,
}) {
  final needle = query.trim().toLowerCase();
  return [
    for (final s in summaries)
      if ((needle.isEmpty || s.exercise.name.toLowerCase().contains(needle)) &&
          (categoryId == null || s.category?.id == categoryId))
        s,
  ];
}
