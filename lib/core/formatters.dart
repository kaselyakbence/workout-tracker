import 'package:intl/intl.dart';

import '../domain/models/models.dart';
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

  /// An exercise weight in the display unit: the typed number, or a
  /// conversion with one decimal (UNIT-4, FIX-28, Q36).
  String weight(double kg, WeightUnit unit) =>
      decimal(ExerciseWeights.shown(kg, unit));

  /// The usual weight an unusual-value warning names (WARN-2, WARN-10):
  /// the reference in the unit the user sees, rounded for reading to at
  /// most one decimal, with its unit: `60 kg`, `132.3 lb`.
  String usualWeight(double kg, WeightUnit unit) =>
      '${decimal(roundHalfUp(UnitConverter.kgToDisplay(kg, unit), 1))} '
      '${Strings.unitLabel(unit)}';

  /// A body weight in the display unit, up to 2 decimals (UNIT-4; FIX-28
  /// does not apply to body weight, Q36).
  String bodyWeight(double kg, WeightUnit unit) =>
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

  /// A chart's axis label: all with one decimal when the axis steps by less
  /// than 1 (`74.0`, `74.5`), else whole numbers.
  String axis(double value, double step) =>
      step < 1 ? _one.format(value) : decimal(value);

  /// Signed delta with 1 decimal (BODY-4): `+0.5`, `−1.2`, `0.0`.
  String signedDelta(double value) {
    final rounded = roundHalfUp(value, 1);
    final body = _one.format(rounded.abs());
    if (rounded > 0) return '+$body';
    if (rounded < 0) return '−$body';
    return body;
  }

  /// Signed delta with up to 1 decimal, trailing zero dropped: `+1`,
  /// `−2`, `+0.5` (body fat and other percentages, wireframe 12).
  String signedDeltaCompact(double value) {
    final rounded = roundHalfUp(value, 1);
    final body = _upTo2.format(rounded.abs());
    if (rounded > 0) return '+$body';
    if (rounded < 0) return '−$body';
    return body;
  }

  /// A set as `8 reps × 88 lb`, or `12 reps` without a weight (FMT-2); a
  /// time set as `0:45` or `0:45 × 10 kg` (TIME-4, TIME-14 (sprint 8)).
  /// The weight shows only while the exercise uses weight and the set has
  /// one: turning weight off hides saved weights, and sets from before it
  /// was turned on still read as reps only (TIME-3).
  String set(SetData set, WeightUnit unit, {required bool useWeight}) {
    final head = set.durationSeconds == null
        ? Strings.reps(set.reps)
        : formatHold(set.durationSeconds!);
    final w = set.weightKg;
    if (!useWeight || w == null) return head;
    return '$head ${Strings.times} ${weight(w, unit)} '
        '${Strings.unitLabel(unit)}';
  }

  /// Top set on the Exercises list: `8 × 11 lb`, or `12 reps` without a
  /// weight (wireframe 3); a time set as [set] shows it.
  String topSet(SetData set, WeightUnit unit, {required bool useWeight}) {
    final w = set.weightKg;
    if (set.isTimed) return this.set(set, unit, useWeight: useWeight);
    if (!useWeight || w == null) return Strings.reps(set.reps);
    return '${set.reps} ${Strings.times} ${weight(w, unit)} '
        '${Strings.unitLabel(unit)}';
  }

  /// A heaviest-weight record, weight first: `62.5 kg × 8` (PR-5, PR-6).
  String recordWeight(double kg, int reps, WeightUnit unit) =>
      '${weight(kg, unit)} ${Strings.unitLabel(unit)} ${Strings.times} $reps';

  /// A heaviest-weight record of a time set: `10 kg × 0:45` (PR-15).
  String recordWeightHeld(double kg, int seconds, WeightUnit unit) =>
      '${weight(kg, unit)} ${Strings.unitLabel(unit)} ${Strings.times} '
      '${formatHold(seconds)}';

  /// A set volume in the exercise's unit: the reps times the weight as
  /// shown, so it agrees with the set text (`500 kg`, PR-11).
  String setVolume(int reps, double kg, WeightUnit unit) =>
      '${decimal(reps * ExerciseWeights.shown(kg, unit))} '
      '${Strings.unitLabel(unit)}';
}

/// A hold as `0:45`, `1:00` or `12:30` (TIME-4 (sprint 8)): minutes
/// without a leading zero, then two-digit seconds.
String formatHold(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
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
      _weekdayDayMonth = DateFormat.MMMEd(locale),
      _monthYear = DateFormat.yMMM(locale),
      _weekday = DateFormat.E(locale),
      _dayMonthShort = DateFormat.MMMd(locale),
      _monthName = DateFormat.MMM(locale),
      _monthLetter = DateFormat('MMMMM', locale),
      _yearShort = DateFormat('yy', locale);

  final DateFormat _medium;
  final DateFormat _short;
  final DateFormat _time;
  final DateFormat _time24;
  final DateFormat _entry;
  final DateFormat _dayMonth;
  final DateFormat _weekdayDayMonth;
  final DateFormat _monthYear;
  final DateFormat _weekday;
  final DateFormat _dayMonthShort;
  final DateFormat _monthName;
  final DateFormat _monthLetter;
  final DateFormat _yearShort;

  /// Calendar month pills: `Oct 2026`.
  String monthYear(int year, int month) =>
      _monthYear.format(DateTime.utc(year, month));

  /// Calendar weekday header for an ISO weekday (1 = Monday): the
  /// locale's abbreviation cut to two letters, `Mo`, `Tu`…
  String weekdayHeader(int isoWeekday) {
    // 5 Oct 2026 is a Monday.
    final name = _weekday.format(DateTime.utc(2026, 10, 4 + isoWeekday));
    return name.length <= 2 ? name : name.substring(0, 2);
  }

  /// Short day and month: `24 Feb` (en_GB), `Feb 24` (en_US).
  String dayMonthShort(LocalDate date) =>
      _dayMonthShort.format(date.toDateTime());

  /// Short date with weekday (Unfinished sheet): `Sun 11 Oct` (en_GB),
  /// `Sun, Oct 11` (en_US).
  String weekdayDayMonth(LocalDate date) =>
      _weekdayDayMonth.format(date.toDateTime());

  /// The Weight graph's tapped day (BODY-20): `Sat, 14 Nov` (en_GB),
  /// `Sat, Nov 14` (en_US), like [entryDate] without its year.
  String weekdayDay(LocalDate date) =>
      '${_weekday.format(date.toDateTime())}, ${dayMonthShort(date)}';

  /// Month labels under a chart (BODY-19): `Mar`.
  String monthName(int month) => _monthName.format(DateTime.utc(2026, month));

  /// Entry header (FMT-3): `Fri, 21 Nov 2025` (en_GB),
  /// `Fri, Nov 21, 2025` (en_US).
  String entryDate(LocalDate date) => _entry.format(date.toDateTime());

  /// Chart x labels: `20/07` (en_GB), `7/20` (en_US).
  String dayMonth(LocalDate date) => _dayMonth.format(date.toDateTime());

  /// Day, month and time: "12/10 09:00" (LOG-12's changed header).
  String dayMonthTime(ZonedInstant instant, {bool force24h = false}) =>
      '${dayMonth(instant.localDate)} ${time(instant, force24h: force24h)}';

  /// Numeric date for chips: `12/10/2026` (en_GB), `10/12/2026` (en_US).
  String shortDate(LocalDate date) => _short.format(date.toDateTime());

  /// Wall-clock time of [instant] in its stored offset (TIME-2): the
  /// locale's style, or 24-hour when the device asks for it.
  String time(ZonedInstant instant, {bool force24h = false}) =>
      (force24h ? _time24 : _time).format(instant.wallClock);

  /// `14 Mar 2023` (en_GB), `Mar 14, 2023` (en_US).
  String mediumDate(LocalDate date) => _medium.format(date.toDateTime());

  /// Statistics month chart labels: `O` for October.
  String monthLetter(int month) =>
      _monthLetter.format(DateTime.utc(2026, month));

  /// Statistics year chart labels: `26` for 2026.
  String yearShort(int year) => _yearShort.format(DateTime.utc(year));

  /// A Statistics period of days (STATS-2): `21 Sep – 18 Oct 2026`, with
  /// both years when they differ.
  String dayPeriod(LocalDate from, LocalDate to) => from.year == to.year
      ? '${dayMonthShort(from)} – ${mediumDate(to)}'
      : '${mediumDate(from)} – ${mediumDate(to)}';

  /// A Statistics period of months (STATS-2): `Nov 2025 – Oct 2026`.
  String monthPeriod(LocalDate from, LocalDate to) {
    final a = monthYear(from.year, from.month);
    final b = monthYear(to.year, to.month);
    return a == b ? b : '$a – $b';
  }
}
