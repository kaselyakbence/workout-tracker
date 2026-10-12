import 'strings.dart';
import 'time.dart';

/// Unit of a relative "last completed" age (PRODUCT_SPEC FMT-1).
enum RelativeUnit { today, yesterday, days, months, years }

/// How long ago a date was, in the coarsest fitting unit.
typedef RelativeAge = ({RelativeUnit unit, int count});

/// Computes the relative age of [date] as seen on [today] (FMT-1):
/// today, yesterday, 2..29 days, 1..11 months, then years. Dates after
/// [today] count as today.
RelativeAge relativeAge(LocalDate date, LocalDate today) {
  final days = date.daysUntil(today);
  if (days <= 0) return (unit: RelativeUnit.today, count: 0);
  if (days == 1) return (unit: RelativeUnit.yesterday, count: 1);
  if (days < 30) return (unit: RelativeUnit.days, count: days);
  var months = (today.year - date.year) * 12 + (today.month - date.month);
  if (today.day < date.day) months -= 1;
  if (months < 1) months = 1; // 30+ days inside one calendar month span
  if (months < 12) return (unit: RelativeUnit.months, count: months);
  return (unit: RelativeUnit.years, count: months ~/ 12);
}

/// "today", "3 days ago", "1 month ago"; capitalised for Home's day label.
String formatRelativeAge(RelativeAge age, {bool capitalize = false}) {
  final text = Strings.relativeAge(age.unit, age.count);
  if (!capitalize || text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}
