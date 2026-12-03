/// Derives workouts from finished entries (PRODUCT_SPEC HOME-1, and
/// HOME-1 (sprint 8)).
///
/// Workouts are never stored. Two rules make one workout:
/// - **time** (HOME-1, unchanged): entries sorted by instant are split
///   wherever the gap between two consecutive entries is *greater than*
///   [gap]. A gap of exactly [gap] stays in the same workout.
/// - **the run link** (HOME-1 (sprint 8), FIX-58): entries that carry the
///   same routine run id are always one workout, however far apart in
///   time (a draft saved hours or days later). Groups the time rule made
///   are merged when they share a run.
///
/// Entries with no run id group by time alone, exactly as before (HOME-5
/// (sprint 8)).
abstract final class WorkoutGrouper {
  /// The one place the grouping threshold lives.
  static const gap = Duration(hours: 4);

  /// Groups [items] (any order) into workouts ordered by their first item,
  /// oldest first; each workout's items are oldest first. [runOf] gives an
  /// item's routine run id (`null` = none).
  static List<List<T>> group<T>(
    Iterable<T> items,
    int Function(T item) utcMillisOf, {
    String? Function(T item)? runOf,
  }) {
    final sorted = items.toList()
      ..sort((a, b) => utcMillisOf(a).compareTo(utcMillisOf(b)));
    final byTime = <List<T>>[];
    final gapMs = gap.inMilliseconds;
    int? previous;
    for (final item in sorted) {
      final at = utcMillisOf(item);
      if (previous == null || at - previous > gapMs) byTime.add(<T>[]);
      byTime.last.add(item);
      previous = at;
    }
    if (runOf == null) return byTime;

    // Union the time groups that share a run id.
    final parent = List<int>.generate(byTime.length, (i) => i);
    int root(int i) {
      while (parent[i] != i) {
        parent[i] = parent[parent[i]];
        i = parent[i];
      }
      return i;
    }

    final groupOfRun = <String, int>{};
    for (var g = 0; g < byTime.length; g++) {
      for (final item in byTime[g]) {
        final run = runOf(item);
        if (run == null) continue;
        final seen = groupOfRun[run];
        if (seen == null) {
          groupOfRun[run] = g;
        } else {
          final a = root(seen), b = root(g);
          if (a < b) parent[b] = a;
          if (b < a) parent[a] = b;
        }
      }
    }
    final merged = <int, List<T>>{};
    for (var g = 0; g < byTime.length; g++) {
      (merged[root(g)] ??= <T>[]).addAll(byTime[g]);
    }
    // Roots are each merged group's smallest time group, so ascending
    // roots order the workouts by their first item; items stay sorted.
    final roots = merged.keys.toList()..sort();
    return [
      for (final r in roots)
        merged[r]!..sort((a, b) => utcMillisOf(a).compareTo(utcMillisOf(b))),
    ];
  }

  /// The most recent workout: the one holding the newest item; `null` when
  /// there are no items.
  static List<T>? latest<T>(
    Iterable<T> items,
    int Function(T item) utcMillisOf, {
    String? Function(T item)? runOf,
  }) {
    final workouts = group(items, utcMillisOf, runOf: runOf);
    if (workouts.isEmpty) return null;
    var best = workouts.last;
    for (final w in workouts) {
      if (utcMillisOf(w.last) >= utcMillisOf(best.last)) best = w;
    }
    return best;
  }
}
