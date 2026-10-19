import '../core/time.dart';
import 'settings/app_settings.dart';
import 'workout_grouper.dart';

/// A finished entry's id and `performedAt`: all that streaks and the
/// Statistics workout counts need (no sets are loaded).
typedef EntryInstant = ({String id, ZonedInstant at});

/// A derived workout (HOME-1) reduced to the local dates of its first and
/// last entries (TIME-3).
typedef WorkoutSpan = ({LocalDate first, LocalDate last});

/// The current and best streak in weeks (STREAK-2, STREAK-3).
typedef Streak = ({int current, int best});

/// Calendar weeks that follow the "Week starts on" setting (SET-5).
abstract final class Weeks {
  /// The first day of the week that contains [date].
  static LocalDate startOf(LocalDate date, WeekStart start) {
    final first = start == WeekStart.mon ? DateTime.monday : DateTime.sunday;
    return date.addDays(-((date.weekday - first) % 7));
  }
}

/// Workouts derived from entry instants.
abstract final class Workouts {
  /// [entries] (any order) grouped into workouts (HOME-1), oldest first.
  static List<WorkoutSpan> spans(Iterable<EntryInstant> entries) => [
    for (final w in WorkoutGrouper.group(entries, (e) => e.at.utcMillis))
      (first: w.first.at.localDate, last: w.last.at.localDate),
  ];
}

/// Streaks: consecutive qualifying weeks (PRODUCT_SPEC STREAK-1 to
/// STREAK-4).
abstract final class StreakRules {
  /// A week qualifies with at least this many workouts (STREAK-1, D53).
  static const minWorkoutsPerWeek = 1;

  /// The smallest streak the banner announces (STREAK-4, A40).
  static const minBannerStreak = 2;

  /// Workouts per week start date; a workout belongs to the week of its
  /// last entry's local date (STREAK-1, A41).
  static Map<LocalDate, int> workoutsPerWeek(
    Iterable<WorkoutSpan> workouts,
    WeekStart weekStart,
  ) {
    final weeks = <LocalDate, int>{};
    for (final w in workouts) {
      final week = Weeks.startOf(w.last, weekStart);
      weeks[week] = (weeks[week] ?? 0) + 1;
    }
    return weeks;
  }

  static Set<LocalDate> _qualifying(
    Iterable<WorkoutSpan> workouts,
    WeekStart weekStart,
  ) => {
    for (final e in workoutsPerWeek(workouts, weekStart).entries)
      if (e.value >= minWorkoutsPerWeek) e.key,
  };

  /// The current streak ends with the current week if it qualifies, else
  /// with the previous week: the current week cannot break a streak until
  /// it ends (STREAK-2). The best streak is the longest run ever
  /// (STREAK-3).
  static Streak streak(
    Iterable<WorkoutSpan> workouts, {
    required LocalDate today,
    required WeekStart weekStart,
  }) {
    final weeks = _qualifying(workouts, weekStart);
    final thisWeek = Weeks.startOf(today, weekStart);
    var week = weeks.contains(thisWeek) ? thisWeek : thisWeek.addDays(-7);
    var current = 0;
    while (weeks.contains(week)) {
      current++;
      week = week.addDays(-7);
    }
    final sorted = weeks.toList()..sort();
    var best = 0;
    var run = 0;
    for (var i = 0; i < sorted.length; i++) {
      run = i > 0 && sorted[i - 1].daysUntil(sorted[i]) == 7 ? run + 1 : 1;
      if (run > best) best = run;
    }
    return (current: current, best: best);
  }

  /// The streak banner after the entry [finishedEntryId] was finished
  /// (STREAK-4): its week count when that entry made the current week
  /// qualify for the first time, the streak including this week is at
  /// least [minBannerStreak], and the banner was not shown this week
  /// ([lastShownWeek], the week start it was last shown for). Otherwise
  /// `null`. [entries] are all finished entries, the new one included.
  static int? banner({
    required Iterable<EntryInstant> entries,
    required String finishedEntryId,
    required LocalDate today,
    required WeekStart weekStart,
    LocalDate? lastShownWeek,
  }) {
    final thisWeek = Weeks.startOf(today, weekStart);
    // The stored start may come from the other week-start setting, so any
    // week overlapping this one counts as already shown.
    if (lastShownWeek != null && lastShownWeek.daysUntil(thisWeek).abs() < 7) {
      return null;
    }
    final all = entries.toList();
    final before = _qualifying(
      Workouts.spans(all.where((e) => e.id != finishedEntryId)),
      weekStart,
    );
    if (before.contains(thisWeek)) return null;
    final spans = Workouts.spans(all);
    if (!_qualifying(spans, weekStart).contains(thisWeek)) return null;
    final n = streak(spans, today: today, weekStart: weekStart).current;
    return n >= minBannerStreak ? n : null;
  }
}
