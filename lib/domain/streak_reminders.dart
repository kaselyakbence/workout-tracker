import '../core/time.dart';
import 'settings/app_settings.dart';
import 'streaks.dart';

/// The two streak-saver reminders of a week (REM-3, REM-5).
enum ReminderKind {
  /// 3 days before the last day of the week: "Your N-week streak is at
  /// risk".
  atRisk(3),

  /// 1 day before the last day: "Your streak ends tomorrow night".
  endsTomorrow(1);

  const ReminderKind(this.daysBeforeLastDay);

  final int daysBeforeLastDay;
}

/// One reminder to schedule: when, which text, the streak it protects (N
/// in the text) and the last day of its week ("Train by Sunday").
typedef PlannedReminder = ({
  int id,
  ReminderKind kind,
  ZonedInstant at,
  int streak,
  LocalDate lastDay,
});

/// The stored per-install state (REM-11): the switch, and whether the
/// notification permission was refused from it (REM-7).
typedef ReminderState = ({bool enabled, bool denied});

/// What the Settings card shows (screens 110 to 112).
enum ReminderCard {
  /// The switch off (the default).
  off,

  /// The switch on (screen 110).
  on,

  /// Notifications are refused: the switch is off and disabled, with the
  /// explanation and the button to Android settings (screen 112).
  blocked,
}

/// The streak saver's plan (PRODUCT_SPEC section 34, REM-1 to REM-10).
/// Pure: the caller passes "now", the zone rules, the week start and the
/// finished workouts, and schedules the result.
abstract final class ReminderRules {
  /// REM-3: 18:00 local time, fixed (PROPOSED).
  static const hour = 18;

  /// REM-9: the next 14 days are planned.
  static const horizonDays = 14;

  /// REM-4: the streak counted up to last week must be at least this long.
  static const minStreak = 2;

  /// Notification ids are [idBase] plus the reminder's epoch day, so the
  /// same day always has the same id and the range never meets the rest
  /// timer's ids (1 and 2).
  static const idBase = 1000000;
  static const idRange = 1000000;

  static bool isReminderId(int id) => id >= idBase && id < idBase + idRange;

  /// The card for [state] while notifications are [allowed] (`null`
  /// while unknown). Refused from the switch, or revoked in Android while
  /// the switch is on, reads as [ReminderCard.blocked]; allowed again in
  /// Android, the card is the plain switch again.
  static ReminderCard card(ReminderState state, {required bool? allowed}) {
    if (allowed == false && (state.denied || state.enabled)) {
      return ReminderCard.blocked;
    }
    return state.enabled ? ReminderCard.on : ReminderCard.off;
  }

  /// Whether reminders are scheduled: the switch is on and notifications
  /// are allowed. Otherwise every reminder is cancelled.
  static bool active(ReminderState state, {required bool allowed}) =>
      state.enabled && allowed;

  static int idFor(LocalDate day) => idBase + day.epochDay % idRange;

  /// The last day of the week that starts on [weekStartDate].
  static LocalDate lastDayOf(LocalDate weekStartDate) =>
      weekStartDate.addDays(6);

  /// Every reminder due after [now] and within [horizonDays] of it, oldest
  /// first (REM-10). A week gets its two reminders only when it has no
  /// finished workout (strength or cardio) and the streak up to the week
  /// before is [minStreak] or more (REM-4). A week after this one is
  /// planned as if nothing more is logged: it qualifies only through
  /// workouts already finished, and logging one re-plans (REM-9), which is
  /// how training cancels the rest of the week.
  static List<PlannedReminder> plan({
    required ZonedInstant now,
    required WeekStart weekStart,
    required Iterable<WorkoutSpan> workouts,
    required TimeZoneRules zone,
  }) {
    final trained = {
      for (final e in StreakRules.workoutsPerWeek(workouts, weekStart).entries)
        if (e.value >= StreakRules.minWorkoutsPerWeek) e.key,
    };
    int streakBefore(LocalDate week) {
      var count = 0;
      var w = week.addDays(-7);
      while (trained.contains(w)) {
        count++;
        w = w.addDays(-7);
      }
      return count;
    }

    final today = now.localDate;
    final endMillis = now.utcMillis + horizonDays * Duration.millisecondsPerDay;
    final lastWeek = Weeks.startOf(today.addDays(horizonDays), weekStart);
    final result = <PlannedReminder>[];
    for (
      var week = Weeks.startOf(today, weekStart);
      !week.isAfter(lastWeek);
      week = week.addDays(7)
    ) {
      if (trained.contains(week)) continue;
      final streak = streakBefore(week);
      if (streak < minStreak) continue;
      final lastDay = lastDayOf(week);
      for (final kind in ReminderKind.values) {
        final day = lastDay.addDays(-kind.daysBeforeLastDay);
        final at = zone.fromWallClock(
          DateTime.utc(day.year, day.month, day.day, hour),
        );
        if (at.utcMillis <= now.utcMillis || at.utcMillis > endMillis) {
          continue;
        }
        result.add((
          id: idFor(day),
          kind: kind,
          at: at,
          streak: streak,
          lastDay: lastDay,
        ));
      }
    }
    return result;
  }
}
