import '../core/time.dart';
import 'settings/app_settings.dart';
import 'streaks.dart';

/// The Statistics range chips (STATS-2).
enum StatsRange {
  weeks4,
  months3,
  months12,
  allTime;

  /// A42.
  static const defaultValue = StatsRange.months3;
}

/// What one chart bucket spans (STATS-5).
enum StatsBucketKind { week, month, year }

/// One chart bucket: local dates `[from, to]`.
typedef StatsBucket = ({LocalDate from, LocalDate to});

/// A finished-session count for the Most trained ranking (STATS-6).
typedef RankRow = ({String name, int count});

/// Totals and rankings for one window, from the database (STATS-4,
/// STATS-6). [volumeKg] is in kg; the page converts it for display.
typedef WindowStats = ({
  int sets,
  int reps,
  double volumeKg,
  List<RankRow> exercises,
  List<RankRow> categories,
});

/// A Statistics window (STATS-3): whole weeks, months or years ending
/// with the current one, [offset] windows back.
final class StatsWindow {
  const StatsWindow({
    required this.range,
    required this.offset,
    required this.from,
    required this.to,
    required this.buckets,
    required this.canGoEarlier,
    required this.canGoLater,
  });

  final StatsRange range;

  /// Windows back from the current one (0 = current).
  final int offset;
  final LocalDate from;
  final LocalDate to;

  /// Chart buckets, oldest first.
  final List<StatsBucket> buckets;

  /// Whether the earlier button and a soft right do anything (NAV-14).
  final bool canGoEarlier;

  /// Whether the later button and a soft left do anything: never past the
  /// current window (NAV-14).
  final bool canGoLater;

  StatsBucketKind get kind => switch (range) {
    StatsRange.weeks4 || StatsRange.months3 => StatsBucketKind.week,
    StatsRange.months12 => StatsBucketKind.month,
    StatsRange.allTime => StatsBucketKind.year,
  };
}

/// Rules behind the Statistics page (PRODUCT_SPEC STATS-2 to STATS-6).
abstract final class StatisticsRules {
  /// Rows in Most trained (STATS-6).
  static const rankingSize = 5;

  /// Bands on the chart's y axis (5 ticks).
  static const axisIntervals = 4;

  /// The window for [range], [offset] windows before the current one
  /// (STATS-3). "All time" ignores [offset] and runs from [firstEntry]
  /// (the earliest finished entry's local date) to the end of the current
  /// month. Earlier stops once the window reaches [firstEntry].
  static StatsWindow window(
    StatsRange range, {
    int offset = 0,
    required LocalDate today,
    required WeekStart weekStart,
    LocalDate? firstEntry,
  }) {
    final back = offset < 0 ? 0 : offset;
    switch (range) {
      case StatsRange.weeks4 || StatsRange.months3:
        final weeks = range == StatsRange.weeks4 ? 4 : 13;
        final lastWeek = Weeks.startOf(
          today,
          weekStart,
        ).addDays(-7 * weeks * back);
        final buckets = [
          for (var i = weeks - 1; i >= 0; i--)
            (from: lastWeek.addDays(-7 * i), to: lastWeek.addDays(-7 * i + 6)),
        ];
        return _make(range, back, buckets, firstEntry);
      case StatsRange.months12:
        final last = today.year * 12 + today.month - 1 - 12 * back;
        return _make(range, back, [
          for (var m = last - 11; m <= last; m++) _month(m),
        ], firstEntry);
      case StatsRange.allTime:
        final start = firstEntry != null && firstEntry.isBefore(today)
            ? firstEntry
            : LocalDate(today.year, today.month, 1);
        final end = _month(today.year * 12 + today.month - 1).to;
        return StatsWindow(
          range: range,
          offset: 0,
          from: start,
          to: end,
          buckets: [
            for (var y = start.year; y <= today.year; y++)
              (from: LocalDate(y, 1, 1), to: LocalDate(y, 12, 31)),
          ],
          canGoEarlier: false,
          canGoLater: false,
        );
    }
  }

  static StatsWindow _make(
    StatsRange range,
    int offset,
    List<StatsBucket> buckets,
    LocalDate? firstEntry,
  ) {
    final from = buckets.first.from;
    return StatsWindow(
      range: range,
      offset: offset,
      from: from,
      to: buckets.last.to,
      buckets: buckets,
      canGoEarlier: firstEntry != null && from.isAfter(firstEntry),
      canGoLater: offset > 0,
    );
  }

  /// The month with index `year * 12 + month - 1`.
  static StatsBucket _month(int index) {
    final y = index ~/ 12;
    final m = index % 12 + 1;
    final next = m == 12 ? LocalDate(y + 1, 1, 1) : LocalDate(y, m + 1, 1);
    return (from: LocalDate(y, m, 1), to: next.addDays(-1));
  }

  /// Workouts with at least one entry in `[from, to]` (STATS-4).
  static int workoutCount(
    Iterable<WorkoutSpan> workouts,
    LocalDate from,
    LocalDate to,
  ) => workouts
      .where((w) => !w.last.isBefore(from) && !w.first.isAfter(to))
      .length;

  /// Workouts per bucket, each counted in the bucket of its last entry's
  /// local date, as streaks count them (STATS-5, A41).
  static List<int> bucketCounts(
    StatsWindow window,
    Iterable<WorkoutSpan> workouts,
  ) {
    final counts = List.filled(window.buckets.length, 0);
    for (final w in workouts) {
      for (var i = 0; i < window.buckets.length; i++) {
        final b = window.buckets[i];
        if (!w.last.isBefore(b.from) && !w.last.isAfter(b.to)) {
          counts[i]++;
          break;
        }
      }
    }
    return counts;
  }

  /// Which x labels to draw (STATS-5, "thinned when crowded"): every week
  /// up to 6 weeks, else every 4th; every month (one letter each); up to 8
  /// years, else evenly fewer. The newest label is always drawn.
  static List<bool> labelShown(int count, StatsBucketKind kind) {
    final stride = switch (kind) {
      StatsBucketKind.week => count <= 6 ? 1 : 4,
      StatsBucketKind.month => 1,
      StatsBucketKind.year => count <= 8 ? 1 : (count / 8).ceil(),
    };
    return [for (var i = 0; i < count; i++) (count - 1 - i) % stride == 0];
  }

  /// The workouts chart for [counts] per bucket (STATS-5, STATS-7): the
  /// total, the y ticks, and each bucket's height as a fraction of the top
  /// tick. No fractions for an empty window ("No data").
  static ({int total, List<int> ticks, List<double> fractions}) chart(
    List<int> counts,
  ) {
    final total = counts.fold(0, (a, b) => a + b);
    final peak = counts.fold(0, (a, b) => a > b ? a : b);
    final ticks = axisTicks(peak);
    return (
      total: total,
      ticks: ticks,
      fractions: total == 0
          ? const []
          : [for (final c in counts) c / ticks.last],
    );
  }

  /// Five y ticks from 0 to a rounded maximum at or above [maxCount]
  /// (STATS-5): whole steps up to 10, then multiples of 5, 50, 500...
  static List<int> axisTicks(int maxCount) {
    var step = (maxCount / axisIntervals).ceil();
    if (step < 1) step = 1;
    var unit = 5;
    var limit = 10;
    while (step > limit) {
      step = (step / unit).ceil() * unit;
      limit *= 10;
      unit *= 10;
    }
    return [for (var i = 0; i <= axisIntervals; i++) step * i];
  }

  /// Most trained (STATS-6): the top [rankingSize] by count, ties by name
  /// (case-insensitive); rows without sessions are left out.
  static List<RankRow> topRanked(Iterable<RankRow> rows) {
    final sorted = rows.where((r) => r.count > 0).toList()
      ..sort((a, b) {
        final c = b.count.compareTo(a.count);
        if (c != 0) return c;
        final n = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return n != 0 ? n : a.name.compareTo(b.name);
      });
    return sorted.take(rankingSize).toList();
  }
}
