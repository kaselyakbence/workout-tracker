import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/streak_reminders.dart';
import 'package:workoutlog/domain/streaks.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

/// One workout on each date.
List<WorkoutSpan> on(List<LocalDate> dates) => [
  for (final date in dates) (first: date, last: date),
];

/// A zone with a daylight saving change: [before] minutes until the wall
/// date [change] (exclusive), [after] from it. The changes are on Sundays
/// at night, so a whole-day switch is exact for 18:00.
final class DstZone implements TimeZoneRules {
  const DstZone(this.change, this.before, this.after);

  final LocalDate change;
  final int before;
  final int after;

  int offsetOn(LocalDate date) => date.isBefore(change) ? before : after;

  @override
  ZonedInstant fromWallClock(DateTime w) => FixedOffsetZone(
    offsetOn(LocalDate(w.year, w.month, w.day)),
  ).fromWallClock(w);

  ZonedInstant now(int y, int m, int day, int hour) =>
      fromWallClock(DateTime.utc(y, m, day, hour));
}

/// The local wall clock of a planned reminder.
DateTime wall(PlannedReminder r) => r.at.wallClock;

void main() {
  const utc = FixedOffsetZone(0);
  ZonedInstant nowAt(
    TimeZoneRules zone,
    int y,
    int m,
    int day,
    int hour, [
    int minute = 0,
  ]) => zone.fromWallClock(DateTime.utc(y, m, day, hour, minute));

  List<PlannedReminder> plan(
    ZonedInstant now,
    List<WorkoutSpan> workouts, {
    WeekStart weekStart = WeekStart.mon,
    TimeZoneRules zone = utc,
  }) => ReminderRules.plan(
    now: now,
    weekStart: weekStart,
    workouts: workouts,
    zone: zone,
  );

  // Mon 12 Oct 2026, 17:00 (the sample "today"); trained in the two weeks
  // before (Wednesdays 30 Sep and 7 Oct), not yet this week.
  final now = nowAt(utc, 2026, 10, 12, 17);
  final twoWeeks = on([d(2026, 9, 30), d(2026, 10, 7)]);

  group('when (REM-3)', () {
    test('a Monday week: Thursday and Saturday at 18:00', () {
      final p = plan(now, twoWeeks);
      expect(p.map(wall), [
        DateTime.utc(2026, 10, 15, 18),
        DateTime.utc(2026, 10, 17, 18),
      ]);
      expect(p.map((r) => r.kind), [
        ReminderKind.atRisk,
        ReminderKind.endsTomorrow,
      ]);
      expect(p.map((r) => r.lastDay), everyElement(d(2026, 10, 18)));
      expect(p.map((r) => r.streak), everyElement(2));
    });

    test('a Sunday week: Wednesday and Friday, the last day Saturday', () {
      final p = plan(now, twoWeeks, weekStart: WeekStart.sun);
      expect(p.map(wall), [
        DateTime.utc(2026, 10, 14, 18),
        DateTime.utc(2026, 10, 16, 18),
      ]);
      expect(p.map((r) => r.lastDay), everyElement(d(2026, 10, 17)));
      expect(p.map((r) => r.lastDay.weekday), everyElement(DateTime.saturday));
    });

    test('a reminder already past is left out; 18:00 itself is past', () {
      final thu = plan(nowAt(utc, 2026, 10, 15, 19), twoWeeks);
      expect(thu.map(wall), [DateTime.utc(2026, 10, 17, 18)]);
      final exactly = plan(nowAt(utc, 2026, 10, 15, 18), twoWeeks);
      expect(exactly.map(wall), [DateTime.utc(2026, 10, 17, 18)]);
      final sat = plan(nowAt(utc, 2026, 10, 17, 18, 1), twoWeeks);
      expect(sat, isEmpty);
    });
  });

  group('conditions (REM-4)', () {
    test('no reminder with a streak of 1 or none', () {
      expect(plan(now, on([d(2026, 10, 7)])), isEmpty);
      expect(plan(now, const []), isEmpty);
    });

    test('a gap breaks the streak counted up to last week', () {
      // Trained 2 and 3 weeks ago, not last week: the streak is gone.
      expect(plan(now, on([d(2026, 9, 23), d(2026, 9, 30)])), isEmpty);
    });

    test('any workout this week cancels the rest of the week', () {
      // Trained on Monday (any workout: strength or cardio is one span).
      final trained = [
        ...twoWeeks,
        ...on([d(2026, 10, 12)]),
      ];
      final p = plan(nowAt(utc, 2026, 10, 12, 20), trained);
      // Nothing this week; next week protects the 3-week streak.
      expect(p.map(wall), [
        DateTime.utc(2026, 10, 22, 18),
        DateTime.utc(2026, 10, 24, 18),
      ]);
      expect(p.map((r) => r.streak), everyElement(3));
    });

    test('a back-dated workout in this week counts like any other', () {
      // Logged on Thursday evening, dated Tuesday.
      final trained = [
        ...twoWeeks,
        ...on([d(2026, 10, 13)]),
      ];
      final p = plan(nowAt(utc, 2026, 10, 15, 19), trained);
      expect(p, isNotEmpty);
      expect(p.every((r) => r.lastDay == d(2026, 10, 25)), isTrue);
    });

    test('a workout belongs to the week of its last day (STREAK-1)', () {
      // A workout from Sunday 23:00 to Monday 00:30 counts for Monday's
      // week.
      final across = [
        ...twoWeeks,
        (first: d(2026, 10, 11), last: d(2026, 10, 12)),
      ];
      final p = plan(nowAt(utc, 2026, 10, 12, 9), across);
      expect(p, isNotEmpty);
      expect(p.every((r) => r.lastDay == d(2026, 10, 25)), isTrue);
    });

    test('a week after this one needs this week trained', () {
      // Not trained this week: next week has no streak to save.
      final p = plan(nowAt(utc, 2026, 10, 17, 19), twoWeeks);
      expect(p, isEmpty);
    });
  });

  group('horizon (REM-9)', () {
    test('every planned reminder is after now and within 14 days', () {
      final long = on([
        for (var i = 0; i < 20; i++) d(2026, 6, 3).addDays(7 * i),
      ]);
      for (final start in WeekStart.values) {
        for (var day = 0; day < 60; day++) {
          for (final hour in [0, 9, 18, 23]) {
            final n =
                nowAt(utc, 2026, 9, 1, hour).utcMillis +
                day * Duration.millisecondsPerDay;
            final instant = ZonedInstant(n, 0);
            final p = plan(instant, long, weekStart: start);
            for (final r in p) {
              expect(r.at.utcMillis, greaterThan(n));
              expect(
                r.at.utcMillis - n,
                lessThanOrEqualTo(14 * Duration.millisecondsPerDay),
              );
              expect(wall(r).hour, 18);
              expect(
                r.at.localDate.daysUntil(r.lastDay),
                r.kind.daysBeforeLastDay,
              );
            }
          }
        }
      }
    });

    test('ids come from the day: stable, distinct, in their own range', () {
      final trained = [
        ...twoWeeks,
        ...on([d(2026, 10, 12)]),
      ];
      final a = plan(nowAt(utc, 2026, 10, 12, 20), trained);
      final b = plan(nowAt(utc, 2026, 10, 13, 8), trained);
      expect(a.map((r) => r.id), b.map((r) => r.id));
      expect(a.map((r) => r.id).toSet(), hasLength(a.length));
      expect(a.every((r) => ReminderRules.isReminderId(r.id)), isTrue);
      expect(a.first.id, ReminderRules.idFor(d(2026, 10, 22)));
      // The rest timer's ids (1 and 2) are never reminder ids.
      expect(ReminderRules.isReminderId(1), isFalse);
      expect(ReminderRules.isReminderId(2), isFalse);
    });
  });

  group('time zones (REM-10)', () {
    test('18:00 is local time in any zone', () {
      for (final offset in [-420, -240, 0, 60, 330, 540, 780]) {
        final zone = FixedOffsetZone(offset);
        final p = plan(nowAt(zone, 2026, 10, 12, 17), twoWeeks, zone: zone);
        expect(p.map(wall), [
          DateTime.utc(2026, 10, 15, 18),
          DateTime.utc(2026, 10, 17, 18),
        ], reason: 'offset $offset');
        expect(
          p.first.at.utcMillis,
          DateTime.utc(2026, 10, 15, 18).millisecondsSinceEpoch -
              offset * Duration.millisecondsPerMinute,
        );
      }
    });

    test("the week is the user's local week, not UTC's", () {
      // Sun 11 Oct 22:00 UTC is Mon 12 Oct 07:00 in Tokyo: a new week.
      const tokyo = FixedOffsetZone(540);
      final n = ZonedInstant(
        DateTime.utc(2026, 10, 11, 22).millisecondsSinceEpoch,
        540,
      );
      final p = plan(n, twoWeeks, zone: tokyo);
      expect(p.map(wall), [
        DateTime.utc(2026, 10, 15, 18),
        DateTime.utc(2026, 10, 17, 18),
      ]);
      // 18:00 in Tokyo is 09:00 UTC.
      expect(
        p.first.at.utcMillis,
        DateTime.utc(2026, 10, 15, 9).millisecondsSinceEpoch,
      );
    });
  });

  group('daylight saving changes (REM-10)', () {
    test('Europe, autumn: next week is planned at 18:00 winter time', () {
      // Berlin: summer time (+2) ends on Sun 25 Oct 2026.
      final berlin = DstZone(d(2026, 10, 25), 120, 60);
      final trained = on([d(2026, 10, 7), d(2026, 10, 14), d(2026, 10, 21)]);
      final p = plan(berlin.now(2026, 10, 23, 12), trained, zone: berlin);
      expect(p.map(wall), [
        DateTime.utc(2026, 10, 29, 18),
        DateTime.utc(2026, 10, 31, 18),
      ]);
      expect(p.map((r) => r.at.offsetMinutes), everyElement(60));
      expect(
        p.first.at.utcMillis,
        DateTime.utc(2026, 10, 29, 17).millisecondsSinceEpoch,
      );
    });

    test('Europe, spring: 18:00 summer time after the change', () {
      final berlin = DstZone(d(2027, 3, 28), 60, 120);
      final trained = on([d(2027, 3, 10), d(2027, 3, 17), d(2027, 3, 24)]);
      final p = plan(berlin.now(2027, 3, 26, 12), trained, zone: berlin);
      expect(p.map(wall), [
        DateTime.utc(2027, 4, 1, 18),
        DateTime.utc(2027, 4, 3, 18),
      ]);
      expect(
        p.first.at.utcMillis,
        DateTime.utc(2027, 4, 1, 16).millisecondsSinceEpoch,
      );
    });

    test('New York with Sunday weeks: the change starts the week', () {
      // Daylight time (-4) ends on Sun 1 Nov 2026, the first day of the
      // week.
      final newYork = DstZone(d(2026, 11, 1), -240, -300);
      final trained = on([d(2026, 10, 14), d(2026, 10, 21), d(2026, 10, 28)]);
      final p = plan(
        newYork.now(2026, 10, 30, 12),
        trained,
        weekStart: WeekStart.sun,
        zone: newYork,
      );
      expect(p.map(wall), [
        DateTime.utc(2026, 11, 4, 18),
        DateTime.utc(2026, 11, 6, 18),
      ]);
      expect(p.map((r) => r.lastDay), everyElement(d(2026, 11, 7)));
      expect(
        p.first.at.utcMillis,
        DateTime.utc(2026, 11, 4, 23).millisecondsSinceEpoch,
      );
    });
  });

  group('the Settings card (REM-2, REM-7)', () {
    const off = (enabled: false, denied: false);
    const on = (enabled: true, denied: false);
    const refused = (enabled: false, denied: true);

    test('off by default, on with the switch', () {
      expect(ReminderRules.card(off, allowed: null), ReminderCard.off);
      expect(ReminderRules.card(off, allowed: false), ReminderCard.off);
      expect(ReminderRules.card(off, allowed: true), ReminderCard.off);
      expect(ReminderRules.card(on, allowed: true), ReminderCard.on);
      expect(ReminderRules.card(on, allowed: null), ReminderCard.on);
    });

    test('refused, or revoked while on, reads as blocked', () {
      expect(ReminderRules.card(refused, allowed: false), ReminderCard.blocked);
      expect(ReminderRules.card(on, allowed: false), ReminderCard.blocked);
    });

    test('allowed again in Android: the plain switch again', () {
      expect(ReminderRules.card(refused, allowed: true), ReminderCard.off);
    });

    test('scheduled only while on and allowed', () {
      expect(ReminderRules.active(on, allowed: true), isTrue);
      expect(ReminderRules.active(on, allowed: false), isFalse);
      expect(ReminderRules.active(off, allowed: true), isFalse);
    });
  });
}
