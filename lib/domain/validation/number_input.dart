/// Why typed numeric input was rejected (PRODUCT_SPEC UNIT-5).
enum NumberInputError {
  empty,
  invalid,
  negative,
  notWhole,
  tooManyDecimals,
  tooSmall,
  tooLarge,
}

/// Outcome of parsing: exactly one of [value] and [error] is non-null.
typedef ParsedNumber<T extends num> = ({T? value, NumberInputError? error});

/// Parsing of typed weights, reps and measurements (UNIT-5, LOG-2).
abstract final class NumberInput {
  /// Sanity maximum for any typed value.
  static const maxValue = 9999;
  static const maxDecimals = 2;

  static final _decimalPattern = RegExp(r'^(\d*)(?:[.,](\d*))?$');
  static final _integerPattern = RegExp(r'^\d+$');

  /// A decimal with `.` or `,` and at most [maxDecimals] places, within
  /// `[min, max]`. Weight may be 0 (bodyweight), so [min] defaults to 0.
  static ParsedNumber<double> parseDecimal(
    String raw, {
    double min = 0,
    double max = maxValue + 0.0,
  }) {
    final text = raw.trim();
    if (text.isEmpty) return (value: null, error: NumberInputError.empty);
    if (text.startsWith('-')) {
      return (value: null, error: NumberInputError.negative);
    }
    final match = _decimalPattern.firstMatch(text);
    final whole = match?.group(1) ?? '';
    final fraction = match?.group(2) ?? '';
    if (match == null || (whole.isEmpty && fraction.isEmpty)) {
      return (value: null, error: NumberInputError.invalid);
    }
    if (fraction.length > maxDecimals) {
      return (value: null, error: NumberInputError.tooManyDecimals);
    }
    final value = double.parse(
      '${whole.isEmpty ? '0' : whole}.${fraction.isEmpty ? '0' : fraction}',
    );
    if (value < min) return (value: null, error: NumberInputError.tooSmall);
    if (value > max) return (value: null, error: NumberInputError.tooLarge);
    return (value: value, error: null);
  }

  /// A whole number within `[min, max]` (reps are integers).
  static ParsedNumber<int> parseInt(
    String raw, {
    int min = 0,
    int max = maxValue,
  }) {
    final text = raw.trim();
    if (text.isEmpty) return (value: null, error: NumberInputError.empty);
    if (text.startsWith('-')) {
      return (value: null, error: NumberInputError.negative);
    }
    if (!_integerPattern.hasMatch(text)) {
      final isDecimal = _decimalPattern.hasMatch(text);
      return (
        value: null,
        error: isDecimal ? NumberInputError.notWhole : NumberInputError.invalid,
      );
    }
    final value = int.parse(text);
    if (value < min) return (value: null, error: NumberInputError.tooSmall);
    if (value > max) return (value: null, error: NumberInputError.tooLarge);
    return (value: value, error: null);
  }
}
