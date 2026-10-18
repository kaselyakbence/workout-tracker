import 'models/models.dart';
import 'validation/names.dart';

/// Applies the Exercises list filters (PRODUCT_SPEC EX-9'): a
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

/// One row of the category filter sheet: `category == null` is "All
/// exercises".
typedef CategoryFilterOption = ({Category? category, int count});

/// The rows of the category filter sheet (CAT-2, wireframe 49): "All
/// exercises" with the number of [summaries] first, then every visible
/// category alphabetically with its number of exercises (0 stays listed).
/// Hidden categories are left out.
List<CategoryFilterOption> categoryFilterOptions(
  List<ExerciseSummary> summaries,
  List<Category> categories,
) {
  final counts = <String, int>{};
  for (final s in summaries) {
    if (s.category case final c?) counts[c.id] = (counts[c.id] ?? 0) + 1;
  }
  final visible = [
    for (final c in categories)
      if (!c.hidden) c,
  ]..sort((a, b) => NameRules.key(a.name).compareTo(NameRules.key(b.name)));
  return [
    (category: null, count: summaries.length),
    for (final c in visible) (category: c, count: counts[c.id] ?? 0),
  ];
}

/// The filter in effect: [selectedId] while that category is still among
/// [visible], otherwise `null` ("All"), so a category hidden or gone
/// meanwhile never leaves an empty list behind.
String? activeCategoryFilter(String? selectedId, List<Category> visible) =>
    visible.any((c) => c.id == selectedId && !c.hidden) ? selectedId : null;
