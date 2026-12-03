import '../core/time.dart';
import 'settings/app_settings.dart';
import 'workout_grouper.dart';

/// A finished entry's id, `performedAt` and routine run id: all that
/// streaks and the Statistics workout counts need (no sets are loaded).
/// The run id joins a late-saved session to its routine's workout
/// (HOME-1 (sprint 8)).
typedef EntryInstant = ({String id, ZonedInstant at, String? runId});

/// A derived workout (HOME-1) reduced to the local dates of its first and
/// last entries (TIME-3).
typedef WorkoutSpan = ({LocalDate first, LocalDate last});

/// The current and best streak in weeks (STREAK-2, STREAK-3).
typedef Streak = ({int current, int best});

/// What the streak sheet shows (STREAK-11, STREAK-12): the current and
/// best streak, and the last [StreakRules.windowWeeks] weeks oldest first
/// (`true` = at least one finished workout).
typedef StreakSheet = ({int current, int best, List<bool> weeks});

extension StreakSheetCounts on StreakSheet {
  /// Weeks in the window with a finished workout, this week included once
  /// it has one (the counter "8 of 12", STREAK-14).
  int get trained => weeks.where((w) => w).length;

  /// This week has no finished workout yet: its dot is an outline.
  bool get thisWeekOpen => !weeks.last;

  /// A finished workout in every week of the window, this week included
  /// (FIX-39a): the sheet's perfect state. An open this week never counts.
  bool get perfect =>
      weeks.length == StreakRules.windowWeeks && weeks.every((w) => w);
}

/// Calendar weeks that follow the "Week starts on" setting (SET-5,
/// STREAK-14: Monday or Sunday, Q31).
abstract final class Weeks {
  /// The first day of the week that contains [date].
  static LocalDate startOf(LocalDate date, WeekStart start) =>
      date.addDays(-((date.weekday - start.isoWeekday) % 7));
}

/// Workouts derived from entry instants.
abstract final class Workouts {
  /// [entries] (any order) grouped into workouts (HOME-1, and the run
  /// link of HOME-1 (sprint 8)), oldest first.
  static List<WorkoutSpan> spans(Iterable<EntryInstant> entries) => [
    for (final w in WorkoutGrouper.group(
      entries,
      (e) => e.at.utcMillis,
      runOf: (e) => e.runId,
    ))
      (first: w.first.at.localDate, last: w.last.at.localDate),
  ];
}

/// Streaks: consecutive qualifying weeks (PRODUCT_SPEC STREAK-1 to
/// STREAK-3, STREAK-12 to STREAK-14).
abstract final class StreakRules {
  /// A week qualifies with at least this many workouts (STREAK-1, D53).
  static const minWorkoutsPerWeek = 1;

  /// The weeks the sheet shows: this week and the 11 before it (STREAK-14).
  static const windowWeeks = 12;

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

  /// The last [windowWeeks] weeks up to the one containing [today],
  /// oldest first: whether each has a qualifying week (STREAK-12).
  static List<bool> lastWeeks(
    Iterable<WorkoutSpan> workouts, {
    required LocalDate today,
    required WeekStart weekStart,
  }) {
    final weeks = _qualifying(workouts, weekStart);
    final thisWeek = Weeks.startOf(today, weekStart);
    return [
      for (var i = windowWeeks - 1; i >= 0; i--)
        weeks.contains(thisWeek.addDays(-7 * i)),
    ];
  }

  /// The streak and the last weeks together (the pill and the sheet).
  static StreakSheet sheet(
    Iterable<WorkoutSpan> workouts, {
    required LocalDate today,
    required WeekStart weekStart,
  }) {
    final s = streak(workouts, today: today, weekStart: weekStart);
    return (
      current: s.current,
      best: s.best,
      weeks: lastWeeks(workouts, today: today, weekStart: weekStart),
    );
  }
}
