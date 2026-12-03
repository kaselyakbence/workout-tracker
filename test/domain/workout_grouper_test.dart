import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/workout_grouper.dart';

/// Minutes since an arbitrary start, as instants.
List<List<int>> groupMinutes(List<int> minutes) =>
    WorkoutGrouper.group(minutes, (m) => m * 60000);

void main() {
  group('WorkoutGrouper (HOME-1)', () {
    test('empty input', () {
      expect(groupMinutes([]), isEmpty);
      expect(WorkoutGrouper.latest<int>([], (m) => m), isNull);
    });

    test('gap of 3h59 stays together', () {
      expect(groupMinutes([0, 239]), [
        [0, 239],
      ]);
    });

    test('gap of exactly 4h00 stays together', () {
      expect(groupMinutes([0, 240]), [
        [0, 240],
      ]);
    });

    test('gap of 4h01 splits', () {
      expect(groupMinutes([0, 241]), [
        [0],
        [241],
      ]);
    });

    test('gap is between consecutive entries, not from the first', () {
      // 0, 3h, 6h, 9h: each gap is 3h, so one 9-hour workout.
      expect(groupMinutes([0, 180, 360, 540]), [
        [0, 180, 360, 540],
      ]);
    });

    test('across midnight is one workout', () {
      // 23:30 and 00:45 next day.
      final late = DateTime.utc(2026, 10, 11, 23, 30).millisecondsSinceEpoch;
      final early = DateTime.utc(2026, 10, 12, 0, 45).millisecondsSinceEpoch;
      expect(WorkoutGrouper.group([early, late], (m) => m), [
        [late, early],
      ]);
    });

    test('sorts unsorted input and keeps items oldest first', () {
      expect(groupMinutes([600, 10, 0, 605]), [
        [0, 10],
        [600, 605],
      ]);
    });

    test('latest returns the most recent workout', () {
      expect(WorkoutGrouper.latest([0, 10, 600, 605], (m) => m * 60000), [
        600,
        605,
      ]);
    });

    test('groups by instant, so different offsets do not matter', () {
      // Two entries 30 min apart in absolute time, recorded in zones with
      // different offsets: still one workout.
      const a = (utc: 0, offset: 120);
      const b = (utc: 30 * 60000, offset: -300);
      expect(WorkoutGrouper.group([a, b], (e) => e.utc), [
        [a, b],
      ]);
    });
  });

  group('WorkoutGrouper with the run link (HOME-1 (sprint 8), FIX-58)', () {
    /// (minute, run id) pairs.
    List<List<(int, String?)>> linked(List<(int, String?)> items) =>
        WorkoutGrouper.group(items, (i) => i.$1 * 60000, runOf: (i) => i.$2);

    test('the N58 data: six run entries 14:08 to 14:58 and the late '
        'cardio at 19:28 from the same run make one workout', () {
      final items = <(int, String?)>[
        for (var k = 0; k < 6; k++) (14 * 60 + 8 + 10 * k, 'R'),
        (19 * 60 + 28, 'R'),
      ];
      expect(linked(items), [items]);
      expect(
        WorkoutGrouper.latest(items, (i) => i.$1 * 60000, runOf: (i) => i.$2),
        items,
      );
    });

    test('without a link the same times split (HOME-5 unchanged)', () {
      final items = <(int, String?)>[(0, null), (50, null), (320, null)];
      expect(linked(items), [
        [(0, null), (50, null)],
        [(320, null)],
      ]);
    });

    test('a link joins days apart; the time rule still joins neighbours', () {
      const day = 24 * 60;
      final items = <(int, String?)>[
        (0, 'R'),
        (30, null), // standalone, 30 min later: same workout by time
        (2 * day, 'R'), // the late save two days later
        (2 * day + 600, null), // 10 h later: its own workout
      ];
      expect(linked(items), [
        [(0, 'R'), (30, null), (2 * day, 'R')],
        [(2 * day + 600, null)],
      ]);
    });

    test('two runs stay apart when time does not join them', () {
      final items = <(int, String?)>[(0, 'A'), (600, 'B'), (601, 'A')];
      // 600 and 601 join by time, and A joins 0: one workout.
      expect(linked(items).length, 1);
      final apart = <(int, String?)>[(0, 'A'), (600, 'B'), (1300, 'B')];
      expect(linked(apart), [
        [(0, 'A')],
        [(600, 'B'), (1300, 'B')],
      ]);
    });

    test('a workout that a link stretches around another one: workouts '
        'are ordered by their first item, latest is the one holding the '
        'newest item', () {
      final items = <(int, String?)>[(0, 'R'), (300, null), (600, 'R')];
      expect(linked(items), [
        [(0, 'R'), (600, 'R')],
        [(300, null)],
      ]);
      expect(
        WorkoutGrouper.latest(items, (i) => i.$1 * 60000, runOf: (i) => i.$2),
        [(0, 'R'), (600, 'R')],
      );
    });
  });
}
