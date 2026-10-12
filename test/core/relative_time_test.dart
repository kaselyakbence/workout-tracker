import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/relative_time.dart';
import 'package:workoutlog/core/time.dart';

void main() {
  final today = LocalDate(2026, 10, 12);

  String label(LocalDate d, {bool capitalize = false}) =>
      formatRelativeAge(relativeAge(d, today), capitalize: capitalize);

  group('relative age (FMT-1)', () {
    for (final (date, expected) in [
      (LocalDate(2026, 10, 13), 'today'), // future clamps to today
      (LocalDate(2026, 10, 12), 'today'),
      (LocalDate(2026, 10, 11), 'yesterday'),
      (LocalDate(2026, 10, 10), '2 days ago'),
      (LocalDate(2026, 9, 13), '29 days ago'),
      (LocalDate(2026, 9, 12), '1 month ago'), // 30 days, 1 calendar month
      (LocalDate(2026, 8, 13), '1 month ago'), // 60 days, not yet 2 months
      (LocalDate(2026, 8, 12), '2 months ago'),
      (LocalDate(2025, 11, 21), '10 months ago'),
      (LocalDate(2025, 10, 13), '11 months ago'),
      (LocalDate(2025, 10, 12), '1 year ago'),
      (LocalDate(2024, 10, 13), '1 year ago'),
      (LocalDate(2024, 10, 12), '2 years ago'),
      (LocalDate(2021, 9, 14), '5 years ago'),
    ]) {
      test('$date is "$expected"', () {
        expect(label(date), expected);
      });
    }

    test('30 days within one month span counts as 1 month', () {
      // Jan 1 to Jan 31: 30 days, 0 whole calendar months.
      final age = relativeAge(LocalDate(2026, 1, 1), LocalDate(2026, 1, 31));
      expect(formatRelativeAge(age), '1 month ago');
    });

    test('capitalised for the Home day label', () {
      expect(label(today, capitalize: true), 'Today');
      expect(label(LocalDate(2026, 10, 11), capitalize: true), 'Yesterday');
      expect(label(LocalDate(2026, 10, 9), capitalize: true), '3 days ago');
    });
  });
}
