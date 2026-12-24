import '../core/time.dart';
import '../core/units.dart';
import 'graph_series.dart';
import 'models/models.dart';
import 'validation/number_input.dart';

/// Kinds of body metric shown in Weight History and Graph (BODY-3..5).
enum BodyMetricKind {
  weight,
  bodyFat,
  muscleMass,
  water,
  waist,
  chest,
  custom;

  static BodyMetricKind fromMeasurement(MeasurementKind k) => switch (k) {
    MeasurementKind.muscleMassPercent => muscleMass,
    MeasurementKind.waterPercent => water,
    MeasurementKind.waistCm => waist,
    MeasurementKind.chestCm => chest,
    MeasurementKind.custom => custom,
  };

  bool get isPercent => this == bodyFat || this == muscleMass || this == water;
  bool get isLength => this == waist || this == chest;
}

/// One metric series: a kind, plus the name and unit for custom ones (each
/// custom name/unit pair is its own series).
final class BodyMetric {
  const BodyMetric(this.kind, {this.name, this.unit});

  /// A custom measurement: trimmed, no unit is `null` (so an empty unit and
  /// a missing one are the same measurement).
  factory BodyMetric.custom(String? name, String? unit) {
    final u = unit?.trim() ?? '';
    return BodyMetric(
      BodyMetricKind.custom,
      name: name?.trim(),
      unit: u.isEmpty ? null : u,
    );
  }

  /// The metric of a stored measurement.
  factory BodyMetric.of(MeasurementValue v) => v.kind == MeasurementKind.custom
      ? BodyMetric.custom(v.name, v.unit)
      : BodyMetric(BodyMetricKind.fromMeasurement(v.kind));

  static const weight = BodyMetric(BodyMetricKind.weight);
  static const bodyFat = BodyMetric(BodyMetricKind.bodyFat);

  final BodyMetricKind kind;
  final String? name;
  final String? unit;

  /// The kind it is stored under in `values`, or `null` for Weight and Body
  /// fat, which are fields of the entry itself.
  MeasurementKind? get measurementKind => switch (kind) {
    BodyMetricKind.weight || BodyMetricKind.bodyFat => null,
    BodyMetricKind.muscleMass => MeasurementKind.muscleMassPercent,
    BodyMetricKind.water => MeasurementKind.waterPercent,
    BodyMetricKind.waist => MeasurementKind.waistCm,
    BodyMetricKind.chest => MeasurementKind.chestCm,
    BodyMetricKind.custom => MeasurementKind.custom,
  };

  @override
  bool operator ==(Object other) =>
      other is BodyMetric &&
      other.kind == kind &&
      other.name?.toLowerCase() == name?.toLowerCase() &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(kind, name?.toLowerCase(), unit);

  @override
  String toString() => 'BodyMetric($kind, $name, $unit)';
}

/// One History row (BODY-4): value and delta in the display unit, the
/// delta from the previous (older) entry with the same metric, or `null`
/// for the first.
typedef BodyRow = ({BodyMetric metric, double value, double? delta});

/// A History card: the entry and its rows (weight, body fat, extras).
typedef BodyHistoryEntry = ({BodyMeasurement entry, List<BodyRow> rows});

/// The Weight graph for one metric (BODY-5).
final class BodyGraph {
  const BodyGraph({required this.points, required this.scale});

  /// Oldest first, in the display unit.
  final List<GraphPoint> points;
  final GraphScale? scale;

  /// A trend needs at least two entries (BODY-5).
  bool get hasTrend => points.length >= 2;

  double? get latest => points.isEmpty ? null : points.last.value;

  /// Change since the first entry: latest − first.
  double? get change =>
      points.length < 2 ? null : points.last.value - points.first.value;

  LocalDate? get firstDate => points.isEmpty ? null : points.first.date;
}

/// Body measurement rules (PRODUCT_SPEC BODY-2 to BODY-5, UNIT-7/8).
abstract final class BodyMetrics {
  /// Metric values of one entry in the display unit: weight (kg → unit, 2
  /// decimals), percents as stored, lengths (cm → cm/in), custom as typed.
  static List<(BodyMetric, double)> values(
    BodyMeasurement m,
    WeightUnit unit,
  ) => [
    (
      BodyMetric.weight,
      roundHalfUp(UnitConverter.kgToDisplay(m.weightKg, unit)),
    ),
    if (m.bodyFatPercent != null)
      (BodyMetric.bodyFat, roundHalfUp(m.bodyFatPercent!)),
    for (final v in m.values)
      (
        BodyMetric.of(v),
        roundHalfUp(
          v.kind.isLength ? UnitConverter.cmToDisplay(v.value, unit) : v.value,
        ),
      ),
  ];

  /// History cards, newest first, with deltas (BODY-4). Deltas compare
  /// the displayed (rounded) values, so they always match what is shown.
  static List<BodyHistoryEntry> history(
    List<BodyMeasurement> measurements,
    WeightUnit unit,
  ) {
    final oldestFirst = [...measurements]..sort(chronological);
    final previous = <BodyMetric, double>{};
    final built = <BodyHistoryEntry>[];
    for (final m in oldestFirst) {
      final rows = <BodyRow>[];
      for (final (metric, value) in values(m, unit)) {
        final before = previous[metric];
        rows.add((
          metric: metric,
          value: value,
          delta: before == null ? null : roundHalfUp(value - before),
        ));
        previous[metric] = value;
      }
      built.add((entry: m, rows: rows));
    }
    return built.reversed.toList();
  }

  /// Graph chips (BODY-5): Weight and Body fat, then every extra metric
  /// that has data, in first-seen order.
  static List<BodyMetric> graphMetrics(
    List<BodyMeasurement> measurements,
    WeightUnit unit,
  ) {
    final result = <BodyMetric>[BodyMetric.weight, BodyMetric.bodyFat];
    for (final m in [...measurements]..sort(chronological)) {
      for (final (metric, _) in values(m, unit)) {
        if (!result.contains(metric)) result.add(metric);
      }
    }
    return result;
  }

  /// The graph for [metric]: one point per entry that has it, oldest
  /// first, with a nice y scale.
  static BodyGraph graph(
    List<BodyMeasurement> measurements,
    BodyMetric metric,
    WeightUnit unit,
  ) {
    final points = <GraphPoint>[];
    for (final m in [...measurements]..sort(chronological)) {
      for (final (mt, value) in values(m, unit)) {
        if (mt == metric) {
          points.add((date: m.measuredAt.localDate, value: value));
          break;
        }
      }
    }
    if (points.isEmpty) return const BodyGraph(points: [], scale: null);
    final vs = points.map((p) => p.value);
    return BodyGraph(
      points: points,
      scale: GraphBuilder.niceScale(
        vs.reduce((a, b) => a < b ? a : b),
        vs.reduce((a, b) => a > b ? a : b),
      ),
    );
  }

  // ---- Log form (BODY-2; the cards are in body_cards.dart) ----

  static const maxPercent = 100.0;

  /// Parses a typed weight in the display unit (must be > 0, BODY-2).
  static ParsedNumber<double> parseWeight(String raw) =>
      NumberInput.parseDecimal(raw, min: 0.01);

  /// Oldest first; two entries of the same moment by id, as in History.
  static int chronological(BodyMeasurement a, BodyMeasurement b) {
    final t = a.measuredAt.utcMillis.compareTo(b.measuredAt.utcMillis);
    return t != 0 ? t : a.id.compareTo(b.id);
  }
}
