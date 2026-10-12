import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/relative_time.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/log_rules.dart';
import 'package:workoutlog/domain/workout_grouper.dart';

/// Central European rules for 2026: CEST (+120) from 29 Mar 01:00 UTC to
/// 25 Oct 01:00 UTC, CET (+60) otherwise.
final class _Cet implements TimeZoneRules {
  static final _start = DateTime.utc(2026, 3, 29, 1).millisecondsSinceEpoch;
  static final _end = DateTime.utc(2026, 10, 25, 1).millisecondsSinceEpoch;

  @override
  ZonedInstant fromWallClock(DateTime w) {
    final wall = DateTime.utc(
      w.year,
      w.month,
      w.day,
      w.hour,
      w.minute,
    ).millisecondsSinceEpoch;
    final summer = wall - 120 * 60000;
    if (summer >= _start && summer < _end) return ZonedInstant(summer, 120);
    return ZonedInstant(wall - 60 * 60000, 60);
  }
}

void main() {
  final zone = _Cet();

  group('grouping uses instants, not wall clocks (HOME-1, TIME-1)', () {
    test('across the autumn DST change', () {
      // 00:30 CEST and 05:30 CET on 25 Oct: 5 h apart on the wall clock,
      // but 6 h apart in real time -> two workouts.
      final a = zone.fromWallClock(DateTime(2026, 10, 25, 0, 30));
      final b = zone.fromWallClock(DateTime(2026, 10, 25, 5, 30));
      expect(
        b.utcMillis - a.utcMillis,
        const Duration(hours: 6).inMilliseconds,
      );
      expect(WorkoutGrouper.group([a, b], (i) => i.utcMillis), hasLength(2));
    });

    test('across the spring DST change', () {
      // 00:30 CET and 05:00 CEST on 29 Mar: 4h30 on the wall clock, but
      // exactly 3h30 in real time -> one workout.
      final a = zone.fromWallClock(DateTime(2026, 3, 29, 0, 30));
      final b = zone.fromWallClock(DateTime(2026, 3, 29, 5, 0));
      expect(
        b.utcMillis - a.utcMillis,
        const Duration(hours: 3, minutes: 30).inMilliseconds,
      );
      expect(WorkoutGrouper.group([a, b], (i) => i.utcMillis), hasLength(1));
    });

    test('entries from different zones are compared by instant', () {
      final berlin = const FixedOffsetZone(
        120,
      ).fromWallClock(DateTime(2026, 10, 12, 18)); // 16:00 UTC
      final newYork = const FixedOffsetZone(
        -240,
      ).fromWallClock(DateTime(2026, 10, 12, 15)); // 19:00 UTC, 3 h later
      expect(
        WorkoutGrouper.group([berlin, newYork], (i) => i.utcMillis),
        hasLength(1),
      );
    });
  });

  group('picking across a DST boundary (TIME-4)', () {
    final now = zone.fromWallClock(DateTime(2026, 11, 1, 12));

    test('the new date gets the offset in force on that date', () {
      final summer = zone.fromWallClock(DateTime(2026, 10, 20, 18));
      expect(summer.offsetMinutes, 120);
      final winter = LogRules.withDate(
        summer,
        LocalDate(2026, 10, 30),
        zone,
        now,
      );
      expect(winter.offsetMinutes, 60);
      expect((winter.wallClock.hour, winter.wallClock.minute), (18, 0));
    });

    test('stored offsets keep past entries readable after a change', () {
      final summer = zone.fromWallClock(DateTime(2026, 10, 20, 18));
      expect(summer.localDate, LocalDate(2026, 10, 20));
      expect(summer.wallClock.hour, 18);
    });
  });

  group('relative labels use the stored local date (FMT-1, TIME-3)', () {
    test('a late entry counts on its own local day', () {
      // 23:30 at +02:00 on 11 Oct is 21:30 UTC; seen on 12 Oct it is
      // "yesterday", even though the UTC date also reads 11 Oct.
      final late = const FixedOffsetZone(
        120,
      ).fromWallClock(DateTime(2026, 10, 11, 23, 30));
      expect(
        formatRelativeAge(relativeAge(late.localDate, LocalDate(2026, 10, 12))),
        'yesterday',
      );
      // 00:30 at +02:00 on 12 Oct is still 11 Oct in UTC, but "today".
      final early = const FixedOffsetZone(
        120,
      ).fromWallClock(DateTime(2026, 10, 12, 0, 30));
      expect(
        DateTime.fromMillisecondsSinceEpoch(early.utcMillis, isUtc: true).day,
        11,
      );
      expect(
        formatRelativeAge(
          relativeAge(early.localDate, LocalDate(2026, 10, 12)),
        ),
        'today',
      );
    });
  });
}
