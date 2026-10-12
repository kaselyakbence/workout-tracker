import 'package:intl/intl.dart';

import 'strings.dart';
import 'units.dart';

/// Locale-aware number formatting for weights, totals and sets
/// (PRODUCT_SPEC UNIT-4, FMT-2).
final class NumberFormatter {
  NumberFormatter(String locale)
    : _upTo2 = NumberFormat('0.##', locale),
      _whole = NumberFormat('#,##0', locale),
      _one = NumberFormat('0.0', locale);

  final NumberFormat _upTo2;
  final NumberFormat _whole;
  final NumberFormat _one;

  /// A plain number with up to 2 decimals, trailing zeros stripped:
  /// `88`, `112.5`, `63.55`.
  String decimal(double value) => _upTo2.format(roundHalfUp(value));

  /// A stored kg value in the display unit (UNIT-4).
  String weight(double kg, WeightUnit unit) =>
      decimal(UnitConverter.kgToDisplay(kg, unit));

  /// A stored cm value in the display length unit (UNIT-8).
  String length(double cm, WeightUnit unit) =>
      decimal(UnitConverter.cmToDisplay(cm, unit));

  /// A total in the display unit: whole number with thousands separators
  /// (UNIT-4), e.g. `9,304`.
  String total(double kg, WeightUnit unit) =>
      _whole.format(roundHalfUp(UnitConverter.kgToDisplay(kg, unit), 0));

  /// Whole number with thousands separators.
  String integer(int value) => _whole.format(value);

  /// Signed delta with 1 decimal (BODY-4): `+0.5`, `−1.2`, `0.0`.
  String signedDelta(double value) {
    final rounded = roundHalfUp(value, 1);
    final body = _one.format(rounded.abs());
    if (rounded > 0) return '+$body';
    if (rounded < 0) return '−$body';
    return body;
  }

  /// A set as `8 reps × 88 lb`, or `12 reps` without a weight (FMT-2).
  String set(int reps, double? weightKg, WeightUnit unit) {
    final r = Strings.reps(reps);
    if (weightKg == null) return r;
    return '$r ${Strings.times} ${weight(weightKg, unit)} '
        '${Strings.unitLabel(unit)}';
  }

  /// Compact set `8 × 88` (FMT-2), or `12` without a weight.
  String setCompact(int reps, double? weightKg, WeightUnit unit) {
    if (weightKg == null) return '$reps';
    return '$reps ${Strings.times} ${weight(weightKg, unit)}';
  }
}
