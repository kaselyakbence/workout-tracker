/// Derives workouts from finished entries (PRODUCT_SPEC HOME-1).
///
/// Workouts are never stored: entries sorted by instant are split wherever
/// the gap between two consecutive entries is *greater than* [gap]. A gap
/// of exactly [gap] stays in the same workout.
abstract final class WorkoutGrouper {
  /// The one place the grouping threshold lives.
  static const gap = Duration(hours: 4);

  /// Groups [items] (any order) into workouts, oldest first; each workout's
  /// items are oldest first.
  static List<List<T>> group<T>(
    Iterable<T> items,
    int Function(T item) utcMillisOf,
  ) {
    final sorted = items.toList()
      ..sort((a, b) => utcMillisOf(a).compareTo(utcMillisOf(b)));
    final workouts = <List<T>>[];
    final gapMs = gap.inMilliseconds;
    int? previous;
    for (final item in sorted) {
      final at = utcMillisOf(item);
      if (previous == null || at - previous > gapMs) workouts.add(<T>[]);
      workouts.last.add(item);
      previous = at;
    }
    return workouts;
  }

  /// The most recent workout, or `null` when there are no items.
  static List<T>? latest<T>(
    Iterable<T> items,
    int Function(T item) utcMillisOf,
  ) {
    final workouts = group(items, utcMillisOf);
    return workouts.isEmpty ? null : workouts.last;
  }
}
