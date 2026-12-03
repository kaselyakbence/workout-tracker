import '../core/time.dart';
import 'models/models.dart';
import 'settings/app_settings.dart';

/// A calendar month (CAL-1).
typedef CalendarMonth = ({int year, int month});

/// One grid cell (CAL-2): its date and whether it belongs to the shown
/// month (adjacent-month days are dimmed).
typedef CalendarDay = ({LocalDate date, bool inMonth});

/// The selected-day card (CAL-4): exercise names, newest first, the number
/// of entries ("exercises") and sets.
typedef DaySummary = ({
  LocalDate date,
  List<String> exercises,
  int exerciseCount,
  int setCount,

  /// Names of the routines finished that day, newest first (CAL-4').
  List<String> routines,
});

/// Rules behind the Calendar screen (PRODUCT_SPEC CAL-1 to CAL-4).
abstract final class CalendarRules {
  /// Months after the current one shown as pills.
  static const monthsAhead = 3;

  /// Month pills: from the month of the first finished entry (or the
  /// current month when there is none) through the current month + 3.
  static List<CalendarMonth> months({
    required LocalDate today,
    LocalDate? firstEntry,
  }) {
    final start = firstEntry != null && firstEntry.compareTo(today) < 0
        ? firstEntry
        : today;
    final result = <CalendarMonth>[];
    var y = start.year;
    var m = start.month;
    final endIndex = today.year * 12 + today.month - 1 + monthsAhead;
    while (y * 12 + m - 1 <= endIndex) {
      result.add((year: y, month: m));
      m++;
      if (m > 12) {
        m = 1;
        y++;
      }
    }
    return result;
  }

  /// ISO weekdays (1 = Monday … 7 = Sunday) in header order.
  static List<int> weekdays(WeekStart start) => [
    for (var i = 0; i < 7; i++) (start.isoWeekday - 1 + i) % 7 + 1,
  ];

  /// The month's grid in whole weeks starting on [start]: leading and
  /// trailing adjacent-month days fill the first and last week (4 to 6
  /// rows, as the month needs).
  static List<CalendarDay> grid(CalendarMonth month, WeekStart start) {
    final first = LocalDate(month.year, month.month, 1);
    final next = month.month == 12
        ? LocalDate(month.year + 1, 1, 1)
        : LocalDate(month.year, month.month + 1, 1);
    final last = next.addDays(-1);
    final firstWeekday = start.isoWeekday;
    final lead = (_isoWeekday(first) - firstWeekday) % 7;
    final lastWeekday = (firstWeekday + 5) % 7 + 1;
    final trail = (lastWeekday - _isoWeekday(last)) % 7;
    return [
      for (
        var d = first.addDays(-lead);
        d.compareTo(last.addDays(trail)) <= 0;
        d = d.addDays(1)
      )
        (date: d, inMonth: d.year == month.year && d.month == month.month),
    ];
  }

  /// The selected-day card for [date] from that day's finished entries
  /// (any order) and the routine completions finished that day (CAL-4')
  /// or linked to one of the day's sessions (HOME-3 (sprint 8)).
  /// Drafts are ignored (DRAFT-3).
  static DaySummary daySummary(
    LocalDate date,
    List<EntryDetail> entries, {
    List<RoutineCompletion> completions = const [],
  }) {
    final day =
        [
          for (final e in entries)
            if (!e.entry.isDraft && e.entry.performedAt.localDate == date) e,
        ]..sort(
          (a, b) => b.entry.performedAt.utcMillis.compareTo(
            a.entry.performedAt.utcMillis,
          ),
        );
    // The routines of the day's sessions by the run link too (HOME-3
    // (sprint 8)): a run's sessions on another day than its Finish.
    final runs = {for (final e in day) ?e.entry.runId};
    final names = <String>[];
    for (final e in day) {
      if (!names.contains(e.exercise.name)) names.add(e.exercise.name);
    }
    return (
      date: date,
      exercises: names,
      exerciseCount: day.length,
      setCount: day.fold(0, (sum, e) => sum + e.sets.length),
      routines: [
        for (final c
            in [...completions]..sort(
              (a, b) =>
                  b.finishedAt.utcMillis.compareTo(a.finishedAt.utcMillis),
            ))
          if (c.finishedAt.localDate == date ||
              (c.runId != null && runs.contains(c.runId)))
            c.routineName,
      ],
    );
  }

  /// A soft swipe on the Calendar (NAV-14, A46): the previous ([later]
  /// false) or next month within the pills ([months], CAL-1), selecting
  /// today in the current month and the 1st otherwise. Null at either end.
  static ({CalendarMonth month, LocalDate selected})? swipe({
    required List<CalendarMonth> months,
    required CalendarMonth current,
    required bool later,
    required LocalDate today,
  }) {
    final i = months.indexOf(current);
    final j = i + (later ? 1 : -1);
    if (i < 0 || j < 0 || j >= months.length) return null;
    return (month: months[j], selected: selectedIn(months[j], today));
  }

  /// The day selected when [month] is shown by a swipe or its pill
  /// (NAV-14, NAV-18: the pill is the swipe's visible alternative): today
  /// in the current month, the 1st otherwise.
  static LocalDate selectedIn(CalendarMonth month, LocalDate today) =>
      month.year == today.year && month.month == today.month
      ? today
      : LocalDate(month.year, month.month, 1);

  static int _isoWeekday(LocalDate d) => d.toDateTime().weekday;
}

/// History (all)'s default range (SCREENS 11): the last 7 days through
/// today, as drawn (05/10 to 12/10/2026).
abstract final class HistoryRange {
  static const defaultDays = 7;

  static ({LocalDate from, LocalDate to}) defaultFor(LocalDate today) =>
      (from: today.addDays(-defaultDays), to: today);

  /// Days a soft swipe moves the range (NAV-14).
  static const swipeDays = 7;

  /// A soft swipe (NAV-14, A45): both dates move a week earlier, or a
  /// week later ([later]) but never past [today], keeping the length.
  /// Null when the range already ends today and [later] is asked.
  static ({LocalDate from, LocalDate to})? shift({
    required LocalDate from,
    required LocalDate to,
    required bool later,
    required LocalDate today,
  }) {
    final days = later ? to.daysUntil(today).clamp(0, swipeDays) : -swipeDays;
    if (days == 0) return null;
    return (from: from.addDays(days), to: to.addDays(days));
  }
}
