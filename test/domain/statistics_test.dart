import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/statistics.dart';
import 'package:workoutlog/domain/streaks.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

WorkoutSpan on(LocalDate date) => (first: date, last: date);

void main() {
  // Mon 12 Oct 2026 (the sample "today"), Monday weeks.
  final today = d(2026, 10, 12);
  final first = d(2021, 9, 6);

  StatsWindow window(
    StatsRange range, {
    int offset = 0,
    WeekStart s = WeekStart.mon,
    LocalDate? firstEntry,
  }) => StatisticsRules.window(
    range,
    offset: offset,
    today: today,
    weekStart: s,
    firstEntry: firstEntry ?? first,
  );

  group('StatisticsRules.window (STATS-3)', () {
    test('defaults to 3 months (A42)', () {
      expect(StatsRange.defaultValue, StatsRange.months3);
    });

    test('4 weeks: the current week and 3 earlier', () {
      final w = window(StatsRange.weeks4);
      expect(w.from, d(2026, 9, 21));
      expect(w.to, d(2026, 10, 18));
      expect(w.kind, StatsBucketKind.week);
      expect(w.buckets.map((b) => b.from), [
        d(2026, 9, 21),
        d(2026, 9, 28),
        d(2026, 10, 5),
        d(2026, 10, 12),
      ]);
      expect(w.buckets.last.to, d(2026, 10, 18));
      expect(w.canGoLater, isFalse);
      expect(w.canGoEarlier, isTrue);
    });

    test('3 months: 13 weeks ending with the current one', () {
      final w = window(StatsRange.months3);
      expect(w.from, d(2026, 7, 20));
      expect(w.to, d(2026, 10, 18));
      expect(w.buckets, hasLength(13));
    });

    test('12 months: the current month and 11 earlier', () {
      final w = window(StatsRange.months12);
      expect(w.from, d(2025, 11, 1));
      expect(w.to, d(2026, 10, 31));
      expect(w.kind, StatsBucketKind.month);
      expect(w.buckets, hasLength(12));
      expect(w.buckets.first, (from: d(2025, 11, 1), to: d(2025, 11, 30)));
      expect(w.buckets[3], (from: d(2026, 2, 1), to: d(2026, 2, 28)));
    });

    test('all time: first entry to the current month, yearly buckets', () {
      final w = window(StatsRange.allTime);
      expect(w.from, first);
      expect(w.to, d(2026, 10, 31));
      expect(w.kind, StatsBucketKind.year);
      expect(w.buckets.map((b) => b.from.year), [
        2021,
        2022,
        2023,
        2024,
        2025,
        2026,
      ]);
      expect(w.canGoEarlier, isFalse);
      expect(w.canGoLater, isFalse);
    });

    test('Sunday weeks', () {
      final w = window(StatsRange.weeks4, s: WeekStart.sun);
      expect(w.from, d(2026, 9, 20));
      expect(w.to, d(2026, 10, 17));
    });

    test('earlier windows move by their own length (NAV-14)', () {
      expect(window(StatsRange.weeks4, offset: 1).from, d(2026, 8, 24));
      expect(window(StatsRange.weeks4, offset: 1).to, d(2026, 9, 20));
      expect(window(StatsRange.months3, offset: 1).to, d(2026, 7, 19));
      expect(window(StatsRange.months3, offset: 1).from, d(2026, 4, 20));
      final y = window(StatsRange.months12, offset: 1);
      expect((y.from, y.to), (d(2024, 11, 1), d(2025, 10, 31)));
      expect(window(StatsRange.weeks4, offset: 1).canGoLater, isTrue);
    });

    test('earlier stops once the window reaches the first entry', () {
      final firstEntry = d(2026, 9, 1);
      expect(
        window(StatsRange.weeks4, firstEntry: firstEntry).canGoEarlier,
        isTrue,
      );
      expect(
        window(
          StatsRange.weeks4,
          offset: 1,
          firstEntry: firstEntry,
        ).canGoEarlier,
        isFalse,
      );
      // A first entry on the window's first day: nothing earlier.
      expect(
        window(StatsRange.weeks4, firstEntry: d(2026, 9, 21)).canGoEarlier,
        isFalse,
      );
    });

    test('negative offsets are treated as the current window', () {
      expect(window(StatsRange.weeks4, offset: -2).to, d(2026, 10, 18));
    });

    test('all time without entries is the current month', () {
      final w = StatisticsRules.window(
        StatsRange.allTime,
        today: today,
        weekStart: WeekStart.mon,
      );
      expect((w.from, w.to), (d(2026, 10, 1), d(2026, 10, 31)));
      expect(w.buckets, hasLength(1));
    });
  });

  group('workout counts (STATS-4, STATS-5)', () {
    test('a workout counts in the window when any entry is inside it', () {
      final across = (first: d(2026, 9, 20), last: d(2026, 9, 21));
      expect(
        StatisticsRules.workoutCount([across], d(2026, 9, 21), d(2026, 10, 18)),
        1,
      );
      expect(
        StatisticsRules.workoutCount([across], d(2026, 9, 1), d(2026, 9, 20)),
        1,
      );
      expect(
        StatisticsRules.workoutCount(
          [on(d(2026, 9, 19))],
          d(2026, 9, 20),
          d(2026, 9, 30),
        ),
        0,
      );
    });

    test('buckets count workouts by their last entry date', () {
      final w = window(StatsRange.weeks4);
      final counts = StatisticsRules.bucketCounts(w, [
        on(d(2026, 9, 14)), // before the window
        on(d(2026, 9, 21)),
        on(d(2026, 9, 27)),
        on(d(2026, 10, 2)),
        (first: d(2026, 10, 11), last: d(2026, 10, 12)),
        on(d(2026, 10, 12)),
      ]);
      expect(counts, [2, 1, 0, 2]);
    });

    test('month and year buckets', () {
      final m = window(StatsRange.months12);
      final counts = StatisticsRules.bucketCounts(m, [
        on(d(2025, 10, 31)),
        on(d(2025, 11, 1)),
        on(d(2026, 2, 28)),
        on(d(2026, 10, 12)),
      ]);
      expect(counts, [1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 1]);
      final y = window(StatsRange.allTime);
      expect(
        StatisticsRules.bucketCounts(y, [on(d(2021, 9, 6)), on(d(2026, 1, 1))]),
        [1, 0, 0, 0, 0, 1],
      );
    });
  });

  group('chart axes (STATS-5)', () {
    test('5 ticks from 0 to a rounded maximum, as drawn', () {
      expect(StatisticsRules.axisTicks(4), [0, 1, 2, 3, 4]);
      expect(StatisticsRules.axisTicks(3), [0, 1, 2, 3, 4]);
      expect(StatisticsRules.axisTicks(15), [0, 4, 8, 12, 16]);
      expect(StatisticsRules.axisTicks(124), [0, 35, 70, 105, 140]);
    });

    test('small and large maxima', () {
      expect(StatisticsRules.axisTicks(0), [0, 1, 2, 3, 4]);
      expect(StatisticsRules.axisTicks(1), [0, 1, 2, 3, 4]);
      expect(StatisticsRules.axisTicks(40), [0, 10, 20, 30, 40]);
      expect(StatisticsRules.axisTicks(41), [0, 15, 30, 45, 60]);
      expect(StatisticsRules.axisTicks(650), [0, 200, 400, 600, 800]);
    });

    test('x labels are thinned when crowded, keeping the newest', () {
      expect(StatisticsRules.labelShown(4, StatsBucketKind.week), [
        true,
        true,
        true,
        true,
      ]);
      final weeks = StatisticsRules.labelShown(13, StatsBucketKind.week);
      expect(
        [
          for (var i = 0; i < 13; i++)
            if (weeks[i]) i,
        ],
        [0, 4, 8, 12],
      );
      expect(
        StatisticsRules.labelShown(12, StatsBucketKind.month).every((s) => s),
        isTrue,
      );
      expect(
        StatisticsRules.labelShown(6, StatsBucketKind.year).every((s) => s),
        isTrue,
      );
      final years = StatisticsRules.labelShown(20, StatsBucketKind.year);
      expect(years.last, isTrue);
      expect(years.where((s) => s).length, lessThanOrEqualTo(8));
    });
  });

  group('ranking (STATS-6)', () {
    test('top 5 by count, ties by name', () {
      final top = StatisticsRules.topRanked([
        (name: 'Bench Press', count: 3),
        (name: 'Ab Machine', count: 9),
        (name: 'landmine 180', count: 8),
        (name: 'Kettlebell Halo', count: 8),
        (name: 'Biceps Cable Curl', count: 4),
        (name: 'Back Extension', count: 3),
        (name: 'Zercher Squat', count: 1),
      ]);
      expect(top.map((r) => r.name), [
        'Ab Machine',
        'Kettlebell Halo',
        'landmine 180',
        'Biceps Cable Curl',
        'Back Extension',
      ]);
    });

    test('rows with no sessions are left out', () {
      expect(StatisticsRules.topRanked([(name: 'A', count: 0)]), isEmpty);
    });
  });
}
