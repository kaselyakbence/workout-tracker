import 'dart:math' as math;

/// Display/input unit for weights (PRODUCT_SPEC UNIT-2). Storage is always
/// kg (UNIT-1). Default is kg (owner decision D18).
enum WeightUnit {
  kg,
  lb;

  static const defaultValue = WeightUnit.kg;
}

/// Display unit for cardio distances and speeds (CARD-4): `km` shows km
/// and km/h, `mi` shows mi and mph. Stored values stay metric.
enum DistanceUnit {
  km,
  mi;

  static const defaultValue = DistanceUnit.km;
}

/// Display unit for lengths, derived from the weight unit (UNIT-8).
enum LengthUnit { cm, inch }

/// Conversions between storage units (kg, cm) and display units.
abstract final class UnitConverter {
  /// Exact definition (UNIT-3).
  static const kgPerLb = 0.45359237;
  static const cmPerInch = 2.54;

  /// International mile (CARDIO-14): distance is stored in metres, speed
  /// in km/h.
  static const metresPerMile = 1609.344;
  static const kmPerMile = 1.609344;

  static double kgToDisplay(double kg, WeightUnit unit) =>
      unit == WeightUnit.kg ? kg : kg / kgPerLb;

  static double displayToKg(double value, WeightUnit unit) =>
      unit == WeightUnit.kg ? value : value * kgPerLb;

  static LengthUnit lengthUnitFor(WeightUnit unit) =>
      unit == WeightUnit.kg ? LengthUnit.cm : LengthUnit.inch;

  static double cmToDisplay(double cm, WeightUnit unit) =>
      unit == WeightUnit.kg ? cm : cm / cmPerInch;

  static double displayToCm(double value, WeightUnit unit) =>
      unit == WeightUnit.kg ? value : value * cmPerInch;
}

/// Rounds half away from zero to [decimals] places (UNIT-4 "half up").
///
/// Binary floating point makes `1.005 * 100` come out as `100.4999...`, so
/// the value is first snapped to micro-units (6 decimals) to discard that
/// noise, then rounded in integer arithmetic.
double roundHalfUp(double value, [int decimals = 2]) {
  assert(decimals >= 0 && decimals <= 6);
  if (value.isNaN || value.isInfinite) return value;
  final sign = value < 0 ? -1 : 1;
  final micro = (value.abs() * 1e6).round();
  final step = math.pow(10, 6 - decimals).toInt();
  final rounded = (micro + step ~/ 2) ~/ step;
  final result = sign * rounded / math.pow(10, decimals);
  return result == 0 ? 0 : result; // no "-0"
}
