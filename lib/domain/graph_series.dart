import '../core/time.dart';
import '../core/units.dart';
import 'metrics.dart';
import 'models/models.dart';

/// One point on the exercise graph: an entry's local date and its metric
/// value in the display unit.
typedef GraphPoint = ({LocalDate date, double value});

/// A y axis with evenly spaced "nice" ticks, lowest first (GRAPH-2).
final class GraphScale {
  const GraphScale(this.min, this.step, this.intervals);

  final double min;
  final double step;
  final int intervals;

  double get max => min + step * intervals;

  /// Tick values from [min] to [max].
  List<double> get ticks => [
    for (var i = 0; i <= intervals; i++) min + step * i,
  ];

  /// 0 at [min], 1 at [max].
  double fraction(double value) => (value - min) / (max - min);

  @override
  bool operator ==(Object other) =>
      other is GraphScale &&
      other.min == min &&
      other.step == step &&
      other.intervals == intervals;

  @override
  int get hashCode => Object.hash(min, step, intervals);

  @override
  String toString() => 'GraphScale($min..$max step $step)';
}

/// Everything the Graph tab draws for one metric and date range
/// (GRAPH-1 to GRAPH-5, GRAPH-7).
final class GraphSeries {
  const GraphSeries({required this.points, required this.scale});

  /// Oldest first, one per finished entry in range (GRAPH-2).
  final List<GraphPoint> points;

  /// `null` when there are no points (GRAPH-5).
  final GraphScale? scale;

  /// Best (GRAPH-4): the highest value, `null` without points.
  double? get best => points.isEmpty
      ? null
      : points.map((p) => p.value).reduce((a, b) => a > b ? a : b);

  /// Sessions (GRAPH-4): the number of points.
  int get sessions => points.length;
}

/// Builds graph data from finished entries (pure; PRODUCT_SPEC section 9).
abstract final class GraphBuilder {
  /// Ticks on the y axis (the wireframe's 5 labels and 4 bands).
  static const intervals = 4;

  /// Default range length (GRAPH-3, "the last 3 months"): 90 days ending
  /// today, which gives the wireframe's 14/07/2026 to 12/10/2026.
  static const defaultRangeDays = 90;

  /// The default `[from, to]` range for [today] (GRAPH-3).
  static ({LocalDate from, LocalDate to}) defaultRange(LocalDate today) =>
      (from: today.addDays(-defaultRangeDays), to: today);

  /// Points for [metric] from [entries] (any order), restricted to local
  /// dates in `[from, to]`, in the display [unit] (GRAPH-7). Entries
  /// without a value for the metric are skipped.
  static GraphSeries build(
    Iterable<EntryDetail> entries,
    GraphMetric metric, {
    required WeightUnit unit,
    required LocalDate from,
    required LocalDate to,
  }) {
    final inRange = [
      for (final e in entries)
        if (e.entry.performedAt.localDate.compareTo(from) >= 0 &&
            e.entry.performedAt.localDate.compareTo(to) <= 0)
          e,
    ]..sort(_chronological);
    final points = <GraphPoint>[];
    for (final e in inRange) {
      final raw = metric.valueOf(e.setData);
      if (raw == null) continue;
      points.add((
        date: e.entry.performedAt.localDate,
        value: displayValue(metric, raw, unit),
      ));
    }
    return GraphSeries(
      points: points,
      scale: points.isEmpty
          ? null
          : niceScale(
              points.map((p) => p.value).reduce((a, b) => a < b ? a : b),
              points.map((p) => p.value).reduce((a, b) => a > b ? a : b),
            ),
    );
  }

  /// A metric value in the display unit: weights as typed or converted
  /// with one decimal (UNIT-4, FIX-28), volume as a whole number (a
  /// total), reps unchanged.
  static double displayValue(GraphMetric metric, double raw, WeightUnit unit) =>
      switch (metric) {
        GraphMetric.maxWeight => ExerciseWeights.shown(raw, unit),
        GraphMetric.volume => roundHalfUp(
          UnitConverter.kgToDisplay(raw, unit),
          0,
        ),
        GraphMetric.maxReps ||
        GraphMetric.totalReps ||
        GraphMetric.longestHold => raw,
      };

  /// A y axis with [intervals] equal steps of 1, 2 or 5 × 10ⁿ (at least
  /// [minStep]: 1, or 0.2 for the Weight graph, whose 0.2 and 0.5 steps
  /// show a flat month, Q102)
  /// that contains `[lo, hi]`. Spare steps go below the data first (half,
  /// rounded up), but the axis never goes below 0 for non-negative data,
  /// so 88..99 gives 80, 85, 90, 95, 100 as drawn (GRAPH-2).
  static GraphScale niceScale(double lo, double hi, {double minStep = 1}) {
    assert(lo <= hi);
    double nice(double x) => _niceAtLeast(x < minStep ? minStep : x);
    // Binary fractions: (51.2 - 50.4) / 4 is a little more than 0.2, and
    // 74.2 / 0.2 is not exactly 371.
    var step = nice((hi - lo) / intervals - _epsilon);
    while (true) {
      final first = (lo / step + _epsilon).floor();
      final last = (hi / step - _epsilon).ceil();
      final used = last - first;
      if (used <= intervals) {
        final spare = intervals - used;
        var start = first - (spare + 1) ~/ 2;
        if (lo >= 0 && start < 0) start = 0;
        return GraphScale(start * step, step, intervals);
      }
      step = nice(step * 1.0001);
    }
  }

  static const _epsilon = 1e-9;

  /// The smallest of 0.2, 0.5, 1, 2, 5 × 10ⁿ (n ≥ 0) that is ≥ [x].
  static double _niceAtLeast(double x) {
    if (x <= 0.2) return 0.2;
    if (x <= 0.5) return 0.5;
    var magnitude = 1.0;
    while (true) {
      for (final m in const [1, 2, 5]) {
        if (m * magnitude >= x) return m * magnitude;
      }
      magnitude *= 10;
    }
  }

  /// Show every [labelStride]th x label so labels of [labelWidth] fit in
  /// slots of [slotWidth] (GRAPH-2, "thinned when crowded").
  static int labelStride(double slotWidth, double labelWidth) {
    if (slotWidth <= 0) return 1;
    final stride = (labelWidth / slotWidth).ceil();
    return stride < 1 ? 1 : stride;
  }

  static int _chronological(EntryDetail a, EntryDetail b) {
    final t = a.entry.performedAt.utcMillis.compareTo(
      b.entry.performedAt.utcMillis,
    );
    return t != 0 ? t : a.entry.id.compareTo(b.entry.id);
  }
}
