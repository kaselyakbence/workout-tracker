import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';

/// A zone with a DST switch, like Central Europe in 2026: +60 before
/// 2026-03-29 01:00 UTC, +120 from then on.
final class _CetZone implements TimeZoneRules {
  static final _switchUtc = DateTime.utc(2026, 3, 29, 1).millisecondsSinceEpoch;

  @override
  ZonedInstant fromWallClock(DateTime w) {
    final wall = DateTime.utc(
      w.year,
      w.month,
      w.day,
      w.hour,
      w.minute,
    ).millisecondsSinceEpoch;
    // Try the summer offset first; fall back to winter.
    const summer = 120;
    const winter = 60;
    final asSummer = wall - summer * 60000;
    if (asSummer >= _switchUtc) return ZonedInstant(asSummer, summer);
    return ZonedInstant(wall - winter * 60000, winter);
  }
}

void main() {
  group('ZonedInstant (TIME-1, TIME-2, TIME-3)', () {
    test('wall clock is instant plus stored offset', () {
      // 2026-10-12 09:56 at +02:00 = 07:56 UTC.
      final i = ZonedInstant(
        DateTime.utc(2026, 10, 12, 7, 56).millisecondsSinceEpoch,
        120,
      );
      expect(i.wallClock.hour, 9);
      expect(i.wallClock.minute, 56);
      expect(i.localDate, LocalDate(2026, 10, 12));
    });

    test('local date can differ from the UTC date', () {
      // 23:30 UTC on Oct 11 is already Oct 12 at +02:00 ...
      final utc = DateTime.utc(2026, 10, 11, 23, 30).millisecondsSinceEpoch;
      expect(ZonedInstant(utc, 120).localDate, LocalDate(2026, 10, 12));
      // ... and still Oct 11 at -05:00.
      expect(ZonedInstant(utc, -300).localDate, LocalDate(2026, 10, 11));
    });

    test('changing the device zone does not change a stored entry', () {
      // Recorded in Budapest (+02:00) at 18:00.
      final recorded = const FixedOffsetZone(
        120,
      ).fromWallClock(DateTime(2026, 10, 12, 18));
      // The user later flies to New York; display uses the stored offset,
      // which no device setting can change.
      final reloaded = ZonedInstant(recorded.utcMillis, recorded.offsetMinutes);
      expect(reloaded.wallClock.hour, 18);
      expect(reloaded.localDate, LocalDate(2026, 10, 12));
    });

    test('fromDateTime keeps the DateTime offset', () {
      final utc = DateTime.utc(2026, 1, 1, 12);
      final i = ZonedInstant.fromDateTime(utc);
      expect(i.offsetMinutes, 0);
      expect(i.utcMillis, utc.millisecondsSinceEpoch);
    });

    test('ordering and equality', () {
      const a = ZonedInstant(1000, 60);
      const b = ZonedInstant(2000, -300);
      expect(a.compareTo(b), lessThan(0));
      expect(b.isAfter(a), isTrue);
      expect(a, const ZonedInstant(1000, 60));
      expect(a == const ZonedInstant(1000, 0), isFalse);
    });
  });

  group('TimeZoneRules (TIME-4)', () {
    test('fixed offset zone', () {
      final i = const FixedOffsetZone(
        -300,
      ).fromWallClock(DateTime(2026, 7, 4, 9, 30));
      expect(i.offsetMinutes, -300);
      expect(
        i.utcMillis,
        DateTime.utc(2026, 7, 4, 14, 30).millisecondsSinceEpoch,
      );
    });

    test('uses the offset in force on the picked date (DST)', () {
      final zone = _CetZone();
      final winter = zone.fromWallClock(DateTime(2026, 3, 28, 10));
      final summer = zone.fromWallClock(DateTime(2026, 3, 30, 10));
      expect(winter.offsetMinutes, 60);
      expect(summer.offsetMinutes, 120);
      expect(winter.wallClock.hour, 10);
      expect(summer.wallClock.hour, 10);
    });

    test('device rules round-trip a wall clock', () {
      final i = const DeviceTimeZoneRules().fromWallClock(
        DateTime(2026, 10, 12, 17, 26),
      );
      expect(i.wallClock.hour, 17);
      expect(i.wallClock.minute, 26);
      expect(i.localDate, LocalDate(2026, 10, 12));
    });
  });

  group('LocalDate', () {
    test('day arithmetic across month and year ends', () {
      expect(LocalDate(2026, 1, 31).addDays(1), LocalDate(2026, 2, 1));
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2028, 2, 28).addDays(1), LocalDate(2028, 2, 29));
      expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
    });

    test('daysUntil and comparison', () {
      final a = LocalDate(2025, 11, 21);
      final b = LocalDate(2026, 10, 12);
      expect(a.daysUntil(b), 325);
      expect(b.daysUntil(a), -325);
      expect(a.isBefore(b), isTrue);
      expect(a.compareTo(b), lessThan(0));
    });

    test('weekday and string form', () {
      expect(LocalDate(2026, 10, 12).weekday, DateTime.monday);
      expect(LocalDate(2026, 10, 12).toString(), '2026-10-12');
    });

    test('epoch day round trip', () {
      final d = LocalDate(2021, 9, 14);
      expect(LocalDate.fromEpochDay(d.epochDay), d);
    });
  });
}
