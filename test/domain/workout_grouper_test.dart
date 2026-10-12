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
}
