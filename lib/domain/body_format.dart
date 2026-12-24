import '../core/formatters.dart';
import '../core/strings.dart';
import '../core/units.dart';
import 'body_metrics.dart';

/// Display text for body metrics (wireframe 12, BODY-4/5, UNIT-7/8).
final class BodyFormat {
  const BodyFormat(this.numbers, this.unit);

  final NumberFormatter numbers;
  final WeightUnit unit;

  String label(BodyMetric m) => Strings.bodyMetric(m.kind, m.name);

  /// [label] where measurements stand side by side: `Waist`, but `Arm (cm)`
  /// for a custom one, whose name can come with two units.
  String nameOf(BodyMetric m) =>
      m.kind == BodyMetricKind.custom ? fieldLabel(m) : label(m);

  /// The metric's unit suffix: `lb`/`kg`, `%`, `cm`/`in`, or the custom
  /// unit as typed (may be empty).
  String unitOf(BodyMetric m) => switch (m.kind) {
    BodyMetricKind.weight => Strings.unitLabel(unit),
    BodyMetricKind.bodyFat ||
    BodyMetricKind.muscleMass ||
    BodyMetricKind.water => '%',
    BodyMetricKind.waist || BodyMetricKind.chest => Strings.lengthLabel(
      UnitConverter.lengthUnitFor(unit),
    ),
    BodyMetricKind.custom => m.unit ?? '',
  };

  /// `63.5 lb`, `11 %`, `31.5 in`, `35 cm`.
  String value(BodyMetric m, double v) => _withUnit(numbers.decimal(v), m);

  /// A History delta: weights and lengths with 1 decimal (`−0.7`),
  /// percentages and custom values without a trailing zero (`−2`, `+1`).
  String delta(BodyMetric m, double d) =>
      _fixedDecimal(m) ? numbers.signedDelta(d) : numbers.signedDeltaCompact(d);

  /// The graph's change tile: `−2.0 lb`, `−1 pt` (percentage points).
  String change(BodyMetric m, double d) {
    final text = delta(m, d);
    if (m.kind.isPercent) return '$text ${Strings.percentPoints}';
    return _withUnit(text, m);
  }

  /// Log-form field label: `Muscle mass (%)`, `Waist (in)`.
  String fieldLabel(BodyMetric m) {
    final u = unitOf(m);
    return u.isEmpty ? label(m) : '${label(m)} ($u)';
  }

  bool _fixedDecimal(BodyMetric m) =>
      m.kind == BodyMetricKind.weight || m.kind.isLength;

  String _withUnit(String number, BodyMetric m) {
    final u = unitOf(m);
    return u.isEmpty ? number : '$number $u';
  }
}
