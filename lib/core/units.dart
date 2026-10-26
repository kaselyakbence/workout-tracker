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

/// A weight as it was typed: the number and its unit (FIX-29).
typedef TypedWeight = ({double value, WeightUnit unit});

/// Exercise weights shown in a unit (FIX-28, FIX-29, Q34, Q36). No unit is
/// stored with a set, but a typed weight has at most 2 decimals (UNIT-5),
/// so the stored kg tells which unit it was typed in: a value typed in lb
/// never lands on the 0.01 kg grid, and a value typed in kg never on the
/// 0.01 lb grid (U0 check 1). Body weight does not use this (Q36).
abstract final class ExerciseWeights {
  /// A backup keeps kg with 6 decimals (EXPORT_FORMAT), so a restored
  /// value can be up to 5e-7 kg away from what was typed. About 1 in 2,500
  /// of all typable values then fit both units (none of the usual gym
  /// weights); the unit shown wins, so they show as they were typed.
  static const _tolerance = 6e-7;

  /// The number and unit [kg] was typed in. When both units fit, the
  /// [prefer] unit wins; when neither fits (not typed in the app, such as
  /// a computed value), the kg value itself.
  static TypedWeight original(double kg, {required WeightUnit prefer}) {
    final other = prefer == WeightUnit.kg ? WeightUnit.lb : WeightUnit.kg;
    for (final unit in [prefer, other]) {
      final value = _onGrid(kg, unit);
      if (value != null) return (value: value, unit: unit);
    }
    return (value: kg, unit: WeightUnit.kg);
  }

  /// The number to show for [kg] in [unit]: the typed number when it was
  /// typed in [unit] (2 decimals, UNIT-4), else the conversion rounded to
  /// one decimal (FIX-28a). 8 kg shows as 17.6 lb, and back as 8 kg.
  static double shown(double kg, WeightUnit unit) {
    final typed = original(kg, prefer: unit);
    if (typed.unit == unit) return roundHalfUp(typed.value);
    return roundHalfUp(UnitConverter.kgToDisplay(kg, unit), 1);
  }

  /// The 2-decimal number in [unit] that [kg] was typed as, or `null`.
  static double? _onGrid(double kg, WeightUnit unit) {
    final value = roundHalfUp(UnitConverter.kgToDisplay(kg, unit));
    final back = UnitConverter.displayToKg(value, unit);
    return (back - kg).abs() <= _tolerance ? value : null;
  }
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
