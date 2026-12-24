/// Instants with their UTC offset, local dates, and zone rules
/// (PRODUCT_SPEC TIME-1..5).
library;

const _msPerMinute = 60 * 1000;
const _msPerDay = 24 * 60 * _msPerMinute;

/// An instant plus the UTC offset of the user's zone at that moment
/// (TIME-1). Display always uses the stored offset (TIME-2), so changing
/// the device zone later never changes how a past entry reads.
final class ZonedInstant implements Comparable<ZonedInstant> {
  const ZonedInstant(this.utcMillis, this.offsetMinutes);

  /// From a [DateTime], keeping its own offset (local or UTC).
  factory ZonedInstant.fromDateTime(DateTime dateTime) => ZonedInstant(
    dateTime.millisecondsSinceEpoch,
    dateTime.timeZoneOffset.inMinutes,
  );

  final int utcMillis;
  final int offsetMinutes;

  /// The wall-clock time as it was shown when recorded.
  ///
  /// The returned [DateTime] is flagged UTC so its fields (year..minute)
  /// are exactly the stored wall clock; only use its fields, never treat it
  /// as a UTC instant.
  DateTime get wallClock =>
      DateTime.fromMillisecondsSinceEpoch(wallMillis, isUtc: true);

  /// Epoch milliseconds of the wall clock (instant + offset).
  int get wallMillis => utcMillis + offsetMinutes * _msPerMinute;

  /// The local date of this instant (TIME-3).
  LocalDate get localDate => LocalDate.fromDateTime(wallClock);

  bool isAfter(ZonedInstant other) => utcMillis > other.utcMillis;

  @override
  int compareTo(ZonedInstant other) => utcMillis.compareTo(other.utcMillis);

  @override
  bool operator ==(Object other) =>
      other is ZonedInstant &&
      other.utcMillis == utcMillis &&
      other.offsetMinutes == offsetMinutes;

  @override
  int get hashCode => Object.hash(utcMillis, offsetMinutes);

  @override
  String toString() => 'ZonedInstant($utcMillis, ${offsetMinutes}min)';
}

/// A calendar date without a time or zone.
final class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day)
    : assert(
        DateTime.utc(year, month, day).day == day,
        'invalid date $year-$month-$day',
      );

  /// Date part of [dateTime]'s own fields.
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// From days since 1970-01-01.
  factory LocalDate.fromEpochDay(int epochDay) => LocalDate.fromDateTime(
    DateTime.fromMillisecondsSinceEpoch(epochDay * _msPerDay, isUtc: true),
  );

  final int year;
  final int month;
  final int day;

  /// Days since 1970-01-01.
  int get epochDay => wallStartMillis ~/ _msPerDay;

  /// Wall-clock epoch milliseconds of 00:00 on this date.
  int get wallStartMillis =>
      DateTime.utc(year, month, day).millisecondsSinceEpoch;

  /// 1 = Monday ... 7 = Sunday.
  int get weekday => DateTime.utc(year, month, day).weekday;

  LocalDate addDays(int days) => LocalDate.fromEpochDay(epochDay + days);

  /// The same day [months] later (or earlier), or that month's last day
  /// when it is shorter: 31 May minus 3 months is 28 Feb.
  LocalDate addMonths(int months) {
    final index = year * 12 + month - 1 + months;
    final (y, m) = (index ~/ 12, index % 12 + 1);
    final last = DateTime.utc(y, m + 1, 0).day;
    return LocalDate(y, m, day < last ? day : last);
  }

  /// Signed number of days from this date to [other].
  int daysUntil(LocalDate other) => other.epochDay - epochDay;

  bool isBefore(LocalDate other) => epochDay < other.epochDay;
  bool isAfter(LocalDate other) => epochDay > other.epochDay;

  /// A [DateTime] with this date's fields (UTC-flagged, midnight), for
  /// formatting.
  DateTime toDateTime() => DateTime.utc(year, month, day);

  @override
  int compareTo(LocalDate other) => epochDay.compareTo(other.epochDay);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// Parses `yyyy-MM-dd` ([toString]'s format); `null` if malformed.
  static LocalDate? tryParse(String? text) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text ?? '');
    if (m == null) return null;
    final (y, mo, d) = (
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
    // Reject overflow such as 2026-02-31 before constructing.
    final check = DateTime.utc(y, mo, d);
    if (check.month != mo || check.day != d) return null;
    return LocalDate(y, mo, d);
  }

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// Turns a wall-clock time picked by the user into an instant, using the
/// zone rules for that date (TIME-4).
abstract interface class TimeZoneRules {
  /// Uses only the year..second fields of [wallClock].
  ZonedInstant fromWallClock(DateTime wallClock);
}

/// The device's zone rules (via the platform's local time conversion).
final class DeviceTimeZoneRules implements TimeZoneRules {
  const DeviceTimeZoneRules();

  @override
  ZonedInstant fromWallClock(DateTime w) => ZonedInstant.fromDateTime(
    DateTime(w.year, w.month, w.day, w.hour, w.minute, w.second),
  );
}

/// A zone with a constant offset. Useful in tests.
final class FixedOffsetZone implements TimeZoneRules {
  const FixedOffsetZone(this.offsetMinutes);

  final int offsetMinutes;

  @override
  ZonedInstant fromWallClock(DateTime w) {
    final wall = DateTime.utc(
      w.year,
      w.month,
      w.day,
      w.hour,
      w.minute,
      w.second,
    ).millisecondsSinceEpoch;
    return ZonedInstant(wall - offsetMinutes * _msPerMinute, offsetMinutes);
  }
}
