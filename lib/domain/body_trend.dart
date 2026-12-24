import '../core/time.dart';
import '../core/units.dart';
import 'body_cards.dart';
import 'body_metrics.dart';
import 'graph_series.dart';
import 'models/models.dart';
import 'settings/app_settings.dart';
import 'streaks.dart';

/// The Weight graph's ranges (BODY-16), ending today.
enum TrendRange {
  month1(1),
  months3(3),
  months6(6),
  year1(12),
  all(null);

  const TrendRange(this.months);

  /// How many months back it starts; `null` starts at the first entry.
  final int? months;

  static const defaultValue = TrendRange.months3;
}

/// What one point of the line stands for (BODY-17, BODY-18).
enum TrendAverage { sevenDays, week, month }

/// A point of the line: drawn at [date], the mean of the 7 days ending that
/// day, or of the week or month that starts on [start].
typedef TrendPoint = ({LocalDate date, LocalDate start, double value});

/// How a date under the chart is written (BODY-19): `1 Oct`, `Mar`, `2026`.
enum TrendTickKind { day, month, year }

typedef TrendTick = ({LocalDate date, TrendTickKind kind});

/// Everything the Weight page's graph shows for one measurement and range
/// (BODY-15 to BODY-22), in the display unit.
final class BodyTrend {
  const BodyTrend({
    required this.from,
    required this.to,
    required this.average,
    required this.entries,
    required this.line,
    required this.scale,
    required this.hasTrend,
    required this.latest,
    required this.change,
    required this.since,
  });

  /// The first and last day of the time axis.
  final LocalDate from;
  final LocalDate to;
  final TrendAverage average;

  /// The entries in the range, oldest first.
  final List<GraphPoint> entries;

  /// Oldest first, one per day, week or month with entries.
  final List<TrendPoint> line;

  /// Fits what is drawn; `null` without entries in the range.
  final GraphScale? scale;

  /// At least two entries of the measurement, in or out of the range
  /// (BODY-22).
  final bool hasTrend;

  /// The newest entry of the measurement, in or out of the range.
  final double? latest;

  /// Last minus first entry in the range; `null` with fewer than two.
  final double? change;

  /// The first entry's day when the second box names it ("Since 24 Feb"):
  /// for All, and when the data starts later than the range (BODY-21).
  final LocalDate? since;

  /// The entries are drawn as dots behind the line (BODY-17).
  bool get showsEntries => average == TrendAverage.sevenDays;

  bool get isEmpty => entries.isEmpty;

  /// What a tap can show (BODY-20): the entries where they are drawn, else
  /// the line's points.
  List<TrendPoint> get marks => showsEntries
      ? [for (final e in entries) (date: e.date, start: e.date, value: e.value)]
      : line;

  /// Where [date] sits on the time axis: 0 at [from], 1 at [to]. An axis of
  /// one day has its only day in the middle.
  double xOf(LocalDate date) {
    final days = from.daysUntil(to);
    return days == 0 ? 0.5 : (from.daysUntil(date) / days).clamp(0.0, 1.0);
  }

  /// The mark nearest to a tap at [x] (as [xOf]) and [y] (0 to 1 on the
  /// scale): by date, and among those of one day by value.
  TrendPoint? nearest(double x, double y) {
    TrendPoint? best;
    var bestX = 0.0;
    var bestY = 0.0;
    for (final m in marks) {
      final dx = (xOf(m.date) - x).abs();
      final dy = (scale!.fraction(m.value) - y).abs();
      if (best == null || dx < bestX || (dx == bestX && dy < bestY)) {
        best = m;
        bestX = dx;
        bestY = dy;
      }
    }
    return best;
  }

  /// The date labels to choose from, the fullest set first; the chart takes
  /// the first one that fits whole (BODY-19). Never empty.
  ///
  /// Up to 3M the month starts, from 6M the month names, every 2nd, 3rd,
  /// 4th or 6th of them counted from January, then only years. January
  /// reads as its year when the axis has more than one. An axis without a
  /// month start shows its first and last day.
  List<List<TrendTick>> get ticks {
    final starts = <LocalDate>[
      for (
        var d = LocalDate(from.year, from.month, 1);
        !d.isAfter(to);
        d = d.addMonths(1)
      )
        if (!d.isBefore(from)) d,
    ];
    final years = from.year != to.year;
    TrendTick month(LocalDate d) => (
      date: d,
      kind: years && d.month == 1 ? TrendTickKind.year : TrendTickKind.month,
    );
    final sets = <List<TrendTick>>[
      if (showsEntries)
        [for (final d in starts) (date: d, kind: TrendTickKind.day)]
      else ...[
        for (final step in const [1, 2, 3, 4, 6])
          [
            for (final d in starts)
              if ((d.month - 1) % step == 0) month(d),
          ],
        for (final step in const [1, 2, 5, 10, 20, 50])
          [
            for (final d in starts)
              if (d.month == 1 && d.year % step == 0)
                (date: d, kind: TrendTickKind.year),
          ],
      ],
      [
        (date: from, kind: TrendTickKind.day),
        if (from != to) (date: to, kind: TrendTickKind.day),
      ],
      [(date: to, kind: TrendTickKind.day)],
    ];
    return [
      for (final s in sets)
        if (s.isNotEmpty) s,
    ];
  }
}

/// Builds the Weight graph (pure; PRODUCT_SPEC BODY-15 to BODY-23).
abstract final class BodyTrends {
  /// The 7-day average looks at this day and the 6 before it (BODY-17).
  static const averageDays = 7;

  /// All shows months instead of weeks once it covers more than this
  /// (BODY-18).
  static const weeklyMonths = 24;

  /// The finest grid: a flat month still fills the chart (Q102).
  static const minStep = 0.2;

  /// The chips (BODY-5): Weight and Body fat, then every other measurement
  /// with data, in the order of the Log's cards (BODY-11, board 190).
  static List<BodyMetric> metrics(List<BodyMeasurement> measurements) {
    final others = {
      for (final m in measurements)
        for (final v in m.values) BodyMetric.of(v),
    }.toList()..sort(BodyCards.compare);
    return [BodyMetric.weight, BodyMetric.bodyFat, ...others];
  }

  static BodyTrend of(
    List<BodyMeasurement> measurements,
    BodyMetric metric, {
    required WeightUnit unit,
    required TrendRange range,
    required LocalDate today,
    required WeekStart weekStart,
  }) {
    final all = <GraphPoint>[
      for (final m in [...measurements]..sort(BodyMetrics.chronological))
        // An old entry can hold a custom measurement twice (A158): the
        // first one counts, as for the cards' "Last".
        for (final (_, value) in BodyMetrics.values(
          m,
          unit,
        ).where((v) => v.$1 == metric).take(1))
          (date: m.measuredAt.localDate, value: value),
    ];
    final latest = all.isEmpty ? null : all.last.value;
    // The order is by moment; a trip across time zones can put a later
    // moment on an earlier day, and the axis is in days.
    _sortByDay(all);

    final first = all.isEmpty || all.first.date.isAfter(today)
        ? null
        : all.first.date;
    final months = range.months;
    final start = months == null ? first ?? today : today.addMonths(-months);
    final late = first != null && first.isAfter(start);
    final from = late ? first : start;
    final entries = [
      for (final e in all)
        if (!e.date.isBefore(from) && !e.date.isAfter(today)) e,
    ];

    final average = switch (range) {
      TrendRange.month1 || TrendRange.months3 => TrendAverage.sevenDays,
      TrendRange.months6 || TrendRange.year1 => TrendAverage.week,
      TrendRange.all =>
        from.addMonths(weeklyMonths).isBefore(today)
            ? TrendAverage.month
            : TrendAverage.week,
    };
    final line = switch (average) {
      // One entry in the range is its own dot (BODY-22), not an average
      // with entries that are not on the chart.
      TrendAverage.sevenDays when entries.length == 1 => [
        (
          date: entries.single.date,
          start: entries.single.date,
          value: entries.single.value,
        ),
      ],
      TrendAverage.sevenDays => _sevenDays(all, from, today),
      _ => _periods(all, from, today, average, weekStart),
    };

    final drawn = [
      for (final p in line) p.value,
      if (average == TrendAverage.sevenDays)
        for (final e in entries) e.value,
    ];
    return BodyTrend(
      from: from,
      to: today,
      average: average,
      entries: entries,
      line: line,
      scale: drawn.isEmpty
          ? null
          : GraphBuilder.niceScale(
              drawn.reduce((a, b) => a < b ? a : b),
              drawn.reduce((a, b) => a > b ? a : b),
              minStep: minStep,
            ),
      hasTrend: all.length >= 2,
      latest: latest,
      change: entries.length < 2
          ? null
          : roundHalfUp(entries.last.value - entries.first.value),
      since: months == null || late ? first : null,
    );
  }

  /// One point per day with an entry: the mean of the entries of the 7 days
  /// ending that day, also those before the range.
  static List<TrendPoint> _sevenDays(
    List<GraphPoint> all,
    LocalDate from,
    LocalDate to,
  ) {
    final line = <TrendPoint>[];
    var oldest = 0;
    for (var i = 0; i < all.length; i++) {
      final day = all[i].date;
      if (day.isAfter(to)) break;
      // The last entry of a day speaks for the whole day.
      if (i + 1 < all.length && all[i + 1].date == day) continue;
      while (all[oldest].date.daysUntil(day) >= averageDays) {
        oldest++;
      }
      if (day.isBefore(from)) continue;
      line.add((
        date: day,
        start: day,
        value: _mean(all.getRange(oldest, i + 1)),
      ));
    }
    return line;
  }

  /// One point per week or month with an entry in the range: the mean of
  /// all its entries, in its middle but never outside the axis.
  static List<TrendPoint> _periods(
    List<GraphPoint> all,
    LocalDate from,
    LocalDate to,
    TrendAverage average,
    WeekStart weekStart,
  ) {
    LocalDate startOf(LocalDate d) => average == TrendAverage.week
        ? Weeks.startOf(d, weekStart)
        : LocalDate(d.year, d.month, 1);
    final line = <TrendPoint>[];
    var i = 0;
    while (i < all.length && !all[i].date.isAfter(to)) {
      final start = startOf(all[i].date);
      var end = i + 1;
      while (end < all.length &&
          !all[end].date.isAfter(to) &&
          startOf(all[end].date) == start) {
        end++;
      }
      if (!all[end - 1].date.isBefore(from)) {
        final days = average == TrendAverage.week
            ? 7
            : start.daysUntil(start.addMonths(1));
        final middle = start.addDays(days ~/ 2);
        line.add((
          date: middle.isBefore(from)
              ? from
              : middle.isAfter(to)
              ? to
              : middle,
          start: start,
          value: _mean(all.getRange(i, end)),
        ));
      }
      i = end;
    }
    return line;
  }

  static double _mean(Iterable<GraphPoint> points) =>
      points.fold(0.0, (sum, p) => sum + p.value) / points.length;

  /// Stable: entries of one day keep their order.
  static void _sortByDay(List<GraphPoint> points) {
    final keyed = [for (final (i, p) in points.indexed) (i, p)]
      ..sort((a, b) {
        final d = a.$2.date.compareTo(b.$2.date);
        return d != 0 ? d : a.$1.compareTo(b.$1);
      });
    points.setAll(0, [for (final (_, p) in keyed) p]);
  }
}
