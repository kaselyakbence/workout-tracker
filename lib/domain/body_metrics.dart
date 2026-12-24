import '../core/units.dart';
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
