import 'package:intl/intl.dart';

import 'strings.dart';
import 'time.dart';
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

  /// Top set on the Exercises list: `8 × 11 lb`, or `12 reps` without a
  /// weight (wireframe 3).
  String topSet(int reps, double? weightKg, WeightUnit unit) {
    if (weightKg == null) return Strings.reps(reps);
    return '$reps ${Strings.times} ${weight(weightKg, unit)} '
        '${Strings.unitLabel(unit)}';
  }

  /// Compact set `8 × 88` (FMT-2), or `12` without a weight.
  String setCompact(int reps, double? weightKg, WeightUnit unit) {
    if (weightKg == null) return '$reps';
    return '$reps ${Strings.times} ${weight(weightKg, unit)}';
  }
}

/// `MM:SS` for a duration in whole seconds (rest timer, SET-3).
String formatMinutesSeconds(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final mm = (s ~/ 60).toString().padLeft(2, '0');
  final ss = (s % 60).toString().padLeft(2, '0');
  return '$mm:$ss';
}

/// Locale-aware date formatting (TIME-7). Call
/// `initializeDateFormatting()` once at startup before using a non-English
/// locale.
final class DateFormatter {
  DateFormatter(String locale)
    : _medium = DateFormat.yMMMd(locale),
      _short = DateFormat.yMd(locale),
      _time = DateFormat.jm(locale),
      _time24 = DateFormat.Hm(locale),
      _entry = DateFormat.yMMMEd(locale),
      _dayMonth = DateFormat.Md(locale),
      _weekdayDayMonth = DateFormat.MMMEd(locale);

  final DateFormat _medium;
  final DateFormat _short;
  final DateFormat _time;
  final DateFormat _time24;
  final DateFormat _entry;
  final DateFormat _dayMonth;
  final DateFormat _weekdayDayMonth;

  /// Short date with weekday (Unfinished sheet): `Sun 11 Oct` (en_GB),
  /// `Sun, Oct 11` (en_US).
  String weekdayDayMonth(LocalDate date) =>
      _weekdayDayMonth.format(date.toDateTime());

  /// Entry header (FMT-3): `Fri, 21 Nov 2025` (en_GB),
  /// `Fri, Nov 21, 2025` (en_US).
  String entryDate(LocalDate date) => _entry.format(date.toDateTime());

  /// Chart x labels: `20/07` (en_GB), `7/20` (en_US).
  String dayMonth(LocalDate date) => _dayMonth.format(date.toDateTime());

  /// Numeric date for chips: `12/10/2026` (en_GB), `10/12/2026` (en_US).
  String shortDate(LocalDate date) => _short.format(date.toDateTime());

  /// Wall-clock time of [instant] in its stored offset (TIME-2): the
  /// locale's style, or 24-hour when the device asks for it.
  String time(ZonedInstant instant, {bool force24h = false}) =>
      (force24h ? _time24 : _time).format(instant.wallClock);

  /// `14 Mar 2023` (en_GB), `Mar 14, 2023` (en_US).
  String mediumDate(LocalDate date) => _medium.format(date.toDateTime());
}
