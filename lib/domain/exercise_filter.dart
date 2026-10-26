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

/// The selected chip of the routine picker (FIX-30a): All, the built-in
/// Cardio chip, or a user category.
final class PickerFilter {
  const PickerFilter._({required this.isCardio, this.categoryId});

  /// A user category's chip.
  const PickerFilter.category(String id)
    : this._(isCardio: false, categoryId: id);

  static const all = PickerFilter._(isCardio: false);

  /// The built-in Cardio chip: not a category, so it cannot be renamed,
  /// hidden or deleted (FIX-30c).
  static const cardio = PickerFilter._(isCardio: true);

  final bool isCardio;
  final String? categoryId;

  @override
  bool operator ==(Object other) =>
      other is PickerFilter &&
      other.isCardio == isCardio &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(isCardio, categoryId);
}

/// The routine picker's two groups after the search and the chip
/// (FIX-30b): All keeps both, the Cardio chip only the cardio activities,
/// a category chip only that category's exercises (cardio activities have
/// no category).
({List<ExerciseSummary> exercises, List<ExerciseSummary> cardio}) pickerGroups(
  List<ExerciseSummary> exercises,
  List<ExerciseSummary> cardio, {
  required PickerFilter filter,
  String query = '',
}) => (
  exercises: filter.isCardio
      ? const []
      : filterExercises(exercises, query: query, categoryId: filter.categoryId),
  cardio: filter.categoryId != null
      ? const []
      : filterExercises(cardio, query: query),
);

/// The routine picker's category chips (screens 55, 56): the categories of
/// [exercises], once each, alphabetically like the filter sheet (CAT-2).
List<Category> pickerCategories(List<ExerciseSummary> exercises) =>
    <String, Category>{
        for (final s in exercises)
          if (s.category != null) s.category!.id: s.category!,
      }.values.toList()
      ..sort((a, b) => NameRules.key(a.name).compareTo(NameRules.key(b.name)));
