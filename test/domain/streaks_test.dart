import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/streaks.dart';

import '../helpers/test_db.dart' show at;

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

/// One entry per date at 10:00 UTC (each its own workout, a day apart).
List<EntryInstant> entriesOn(List<LocalDate> dates) => [
  for (var i = 0; i < dates.length; i++)
    (
      id: 'e$i',
      at: at(dates[i].year, dates[i].month, dates[i].day, 10),
      runId: null,
    ),
];

void main() {
  // Mon 12 Oct 2026 (the sample "today").
  final today = d(2026, 10, 12);

  group('Weeks.startOf', () {
    test('Monday weeks', () {
      expect(Weeks.startOf(d(2026, 10, 12), WeekStart.mon), d(2026, 10, 12));
      expect(Weeks.startOf(d(2026, 10, 18), WeekStart.mon), d(2026, 10, 12));
      expect(Weeks.startOf(d(2026, 10, 11), WeekStart.mon), d(2026, 10, 5));
    });

    test('Sunday weeks', () {
      expect(Weeks.startOf(d(2026, 10, 11), WeekStart.sun), d(2026, 10, 11));
      expect(Weeks.startOf(d(2026, 10, 17), WeekStart.sun), d(2026, 10, 11));
      expect(Weeks.startOf(d(2026, 10, 10), WeekStart.sun), d(2026, 10, 4));
    });

    test('across a year boundary', () {
      expect(Weeks.startOf(d(2027, 1, 1), WeekStart.mon), d(2026, 12, 28));
      expect(Weeks.startOf(d(2027, 1, 1), WeekStart.sun), d(2026, 12, 27));
    });
  });

  group('Workouts.spans', () {
    test('entries within 4 hours form one workout (HOME-1)', () {
      final spans = Workouts.spans([
        (id: 'a', at: at(2026, 10, 12, 9), runId: null),
        (id: 'b', at: at(2026, 10, 12, 10), runId: null),
        (id: 'c', at: at(2026, 10, 12, 18), runId: null),
      ]);
      expect(spans, [
        (first: d(2026, 10, 12), last: d(2026, 10, 12)),
        (first: d(2026, 10, 12), last: d(2026, 10, 12)),
      ]);
    });

    test('a workout across midnight belongs to its last entry date', () {
      final spans = Workouts.spans([
        (id: 'a', at: at(2026, 10, 11, 23, 0), runId: null),
        (id: 'b', at: at(2026, 10, 12, 0, 30), runId: null),
      ]);
      expect(spans.single, (first: d(2026, 10, 11), last: d(2026, 10, 12)));
      // Sunday 11 Oct ends a Monday week; the workout counts for the week
      // of Monday 12 Oct (A41).
      final weekly = StreakRules.workoutsPerWeek(spans, WeekStart.mon);
      expect(weekly, {d(2026, 10, 12): 1});
    });

    test('local dates use the stored offset (TIME-3)', () {
      // 23:30 UTC on Sun 11 Oct is 01:30 on Mon 12 Oct at +02:00.
      final spans = Workouts.spans([
        (id: 'a', at: at(2026, 10, 11, 23, 30, 120), runId: null),
      ]);
      expect(spans.single.last, d(2026, 10, 12));
    });

    test('input order does not matter', () {
      final spans = Workouts.spans([
        (id: 'b', at: at(2026, 10, 12, 10), runId: null),
        (id: 'a', at: at(2026, 10, 5, 10), runId: null),
      ]);
      expect(spans.map((s) => s.last), [d(2026, 10, 5), d(2026, 10, 12)]);
    });
  });

  group('StreakRules.streak', () {
    Streak streak(List<LocalDate> dates, {WeekStart s = WeekStart.mon}) =>
        StreakRules.streak(
          Workouts.spans(entriesOn(dates)),
          today: today,
          weekStart: s,
        );

    test('no workouts: 0 and 0', () {
      expect(streak([]), (current: 0, best: 0));
    });

    test('the sample: four weeks ending this week (STREAK-2)', () {
      expect(
        streak([
          d(2026, 9, 21),
          d(2026, 9, 28),
          d(2026, 10, 2),
          d(2026, 10, 7),
          d(2026, 10, 11),
          d(2026, 10, 12),
        ]),
        (current: 4, best: 4),
      );
    });

    test('grace rule: an empty current week does not break the streak', () {
      expect(streak([d(2026, 9, 21), d(2026, 9, 28), d(2026, 10, 5)]), (
        current: 3,
        best: 3,
      ));
    });

    test('previous and current week empty: 0 (STREAK-2)', () {
      expect(streak([d(2026, 9, 14), d(2026, 9, 21), d(2026, 9, 28)]), (
        current: 0,
        best: 3,
      ));
    });

    test('only this week: 1', () {
      expect(streak([d(2026, 10, 12)]), (current: 1, best: 1));
    });

    test('a gap splits runs; best is the longest ever (STREAK-3)', () {
      expect(
        streak([
          // Five weeks in a row in August...
          d(2026, 8, 3),
          d(2026, 8, 10),
          d(2026, 8, 17),
          d(2026, 8, 24),
          d(2026, 8, 31),
          // ...a gap (7 and 14 Sep), then two weeks.
          d(2026, 9, 28),
          d(2026, 10, 5),
        ]),
        (current: 2, best: 5),
      );
    });

    test('several workouts in one week count once for the streak', () {
      expect(streak([d(2026, 10, 5), d(2026, 10, 6), d(2026, 10, 7)]), (
        current: 1,
        best: 1,
      ));
    });

    test('week start changes which week a Sunday belongs to', () {
      // Sun 4 Oct and Sun 11 Oct: two different Monday weeks (28 Sep, 5
      // Oct), and two different Sunday weeks (4 Oct, 11 Oct).
      final dates = [d(2026, 10, 4), d(2026, 10, 11)];
      expect(streak(dates), (current: 2, best: 2));
      expect(streak(dates, s: WeekStart.sun), (current: 2, best: 2));
      // Sat 3 Oct and Sun 4 Oct: one Monday week, two Sunday weeks.
      final weekend = [d(2026, 10, 3), d(2026, 10, 4)];
      // Monday weeks: 28 Sep only; the previous week (5 Oct) is empty, so
      // the current streak is 0.
      expect(streak(weekend), (current: 0, best: 1));
      // Sunday weeks: 27 Sep and 4 Oct; today (Mon 12 Oct) is in the week
      // of 11 Oct, empty, and the previous one (4 Oct) qualifies.
      expect(streak(weekend, s: WeekStart.sun), (current: 2, best: 2));
    });

    test('across a year boundary', () {
      final spans = Workouts.spans(
        entriesOn([d(2026, 12, 21), d(2026, 12, 31), d(2027, 1, 4)]),
      );
      expect(
        StreakRules.streak(
          spans,
          today: d(2027, 1, 5),
          weekStart: WeekStart.mon,
        ),
        (current: 3, best: 3),
      );
    });
  });

  group('StreakRules.lastWeeks (STREAK-12, STREAK-14)', () {
    List<bool> weeks(
      List<LocalDate> dates, {
      WeekStart s = WeekStart.mon,
      LocalDate? on,
    }) => StreakRules.lastWeeks(
      Workouts.spans(entriesOn(dates)),
      today: on ?? today,
      weekStart: s,
    );

    // The sprint 4 streak profile (WIREFRAME_SAMPLE_DATA, appendix 1): a
    // Tuesday in each trained week of the window, this week still open.
    final profile = [
      for (final (m, day) in const [
        (7, 28),
        (8, 11),
        (8, 18),
        (9, 1),
        (9, 15),
        (9, 22),
        (9, 29),
        (10, 6),
      ])
        d(2026, m, day),
    ];

    test('12 weeks, oldest first, this week last', () {
      expect(weeks(profile), [
        true, false, true, true, false, true, //
        false, true, true, true, true, false,
      ]);
      expect(StreakRules.windowWeeks, 12);
    });

    test('the sample profile: 8 of 12, a 4-week streak, this week open', () {
      final spans = Workouts.spans(entriesOn(profile));
      final sheet = StreakRules.sheet(
        spans,
        today: today,
        weekStart: WeekStart.mon,
      );
      expect(sheet.current, 4);
      expect(sheet.trained, 8);
      expect(sheet.thisWeekOpen, isTrue);
    });

    test('a workout this week fills the last dot and counts', () {
      final sheet = StreakRules.sheet(
        Workouts.spans(entriesOn([...profile, today])),
        today: today,
        weekStart: WeekStart.mon,
      );
      expect(sheet.weeks.last, isTrue);
      expect(sheet.trained, 9);
      expect(sheet.thisWeekOpen, isFalse);
      expect(sheet.current, 5);
    });

    // Mondays of the 12 weeks of the window, the last one today.
    final everyWeek = [for (var i = 11; i >= 0; i--) today.addDays(-7 * i)];

    StreakSheet sheetOf(List<LocalDate> dates) => StreakRules.sheet(
      Workouts.spans(entriesOn(dates)),
      today: today,
      weekStart: WeekStart.mon,
    );

    test(
      'perfect: a workout in all 12 weeks, this week included (FIX-39a)',
      () {
        final sheet = sheetOf(everyWeek);
        expect(sheet.trained, 12);
        expect(sheet.perfect, isTrue);
      },
    );

    test('not perfect while this week is open, whatever the streak', () {
      // 13 weeks in a row before this week: a 13-week streak, 11 of 12.
      final sheet = sheetOf([
        for (var i = 13; i >= 1; i--) today.addDays(-7 * i),
      ]);
      expect(sheet.current, greaterThanOrEqualTo(12));
      expect(sheet.thisWeekOpen, isTrue);
      expect(sheet.perfect, isFalse);
    });

    test('not perfect with one missed week in the window', () {
      expect(sheetOf([...everyWeek]..removeAt(3)).perfect, isFalse);
      expect(sheetOf([]).perfect, isFalse);
    });

    test('no workouts: 12 empty weeks', () {
      expect(weeks([]), List.filled(12, false));
    });

    test('workouts before the window or in the future are not shown', () {
      // 13 weeks ago (week of 13 Jul) and next week.
      expect(weeks([d(2026, 7, 14), d(2026, 10, 20)]), List.filled(12, false));
    });

    test('the oldest week is the one 11 weeks before this one', () {
      expect(weeks([d(2026, 7, 27)]).first, isTrue);
      expect(weeks([d(2026, 7, 26)]).first, isFalse);
    });

    test('week start Monday and Sunday move the boundaries', () {
      // Sat 10 Oct and Sun 11 Oct; today is Mon 12 Oct.
      final sat = d(2026, 10, 10);
      final sun = d(2026, 10, 11);
      // Monday weeks: both are last week (5 to 11 Oct).
      expect(weeks([sat]).sublist(10), [true, false]);
      expect(weeks([sun]).sublist(10), [true, false]);
      // Sunday weeks: this week began on Sun 11 Oct.
      expect(weeks([sat], s: WeekStart.sun).sublist(10), [true, false]);
      expect(weeks([sun], s: WeekStart.sun).sublist(10), [false, true]);
    });

    test('today is the first day of a Sunday week', () {
      final sunday = d(2026, 10, 18);
      final w = weeks([d(2026, 10, 17), sunday], s: WeekStart.sun, on: sunday);
      expect(w.sublist(10), [true, true]);
    });
  });

  group('StreakRules.streak edge cases (sprint 3 A4, A7 to A9)', () {
    Streak streakOn(
      List<EntryInstant> entries, {
      required LocalDate today,
      WeekStart s = WeekStart.mon,
    }) =>
        StreakRules.streak(Workouts.spans(entries), today: today, weekStart: s);

    test('Sunday weeks, today is Sunday (first day of its week), only '
        'workout on Saturday: the grace rule keeps it (STREAK-2)', () {
      // Sun 18 Oct 2026 starts the Sunday week of 18 Oct; Sat 17 Oct is in
      // the previous week (11 Oct).
      expect(Weeks.startOf(d(2026, 10, 18), WeekStart.sun), d(2026, 10, 18));
      expect(
        streakOn(
          entriesOn([d(2026, 10, 17)]),
          today: d(2026, 10, 18),
          s: WeekStart.sun,
        ),
        (current: 1, best: 1),
      );
    });

    test('DST end: Sun 25 Oct 23:30 (+01:00) is in the week of 19 Oct, '
        'Mon 26 Oct 00:30 (+01:00) in the week of 26 Oct', () {
      // 23:30 local at +60 is 22:30 UTC; 00:30 local on Mon is 23:30 UTC Sun.
      final sunday = (id: 'sun', at: at(2026, 10, 25, 22, 30, 60), runId: null);
      final monday = (id: 'mon', at: at(2026, 10, 25, 23, 30, 60), runId: null);
      expect(sunday.at.localDate, d(2026, 10, 25));
      expect(monday.at.localDate, d(2026, 10, 26));
      expect(
        StreakRules.workoutsPerWeek(Workouts.spans([sunday]), WeekStart.mon),
        {d(2026, 10, 19): 1},
      );
      expect(
        StreakRules.workoutsPerWeek(Workouts.spans([monday]), WeekStart.mon),
        {d(2026, 10, 26): 1},
      );
    });

    test('year boundary: weeks of 21 Dec, 28 Dec and 4 Jan, today 6 Jan '
        '2027: current 3', () {
      expect(
        streakOn(
          entriesOn([d(2026, 12, 21), d(2026, 12, 28), d(2027, 1, 4)]),
          today: d(2027, 1, 6),
        ),
        (current: 3, best: 3),
      );
    });

    test('a workout across the week boundary counts only for the week of '
        'its last entry (A41)', () {
      // Sun 11 Oct 23:00 and Mon 12 Oct 00:30: one workout (90 min gap).
      final entries = [
        (id: 'a', at: at(2026, 10, 11, 23), runId: null),
        (id: 'b', at: at(2026, 10, 12, 0, 30), runId: null),
      ];
      expect(Workouts.spans(entries), hasLength(1));
      expect(
        StreakRules.workoutsPerWeek(Workouts.spans(entries), WeekStart.mon),
        {d(2026, 10, 12): 1},
      );
      // Counted for both weeks it would be a streak of 2.
      expect(streakOn(entries, today: today), (current: 1, best: 1));
    });

    test('best above current: an earlier 5-week run, a gap, then only this '
        'week', () {
      expect(
        streakOn(
          entriesOn([
            d(2026, 8, 3),
            d(2026, 8, 10),
            d(2026, 8, 17),
            d(2026, 8, 24),
            d(2026, 8, 31),
            d(2026, 10, 12),
          ]),
          today: today,
        ),
        (current: 1, best: 5),
      );
    });
  });
}
