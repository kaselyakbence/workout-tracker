import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/calendar_rules.dart';

/// Period swipes (NAV-14): History (all) moves by a week (A45), the
/// Calendar by a month (A46). Right = earlier, left = later.
void main() {
  final today = LocalDate(2026, 10, 12);

  group('HistoryRange.shift (A45)', () {
    test('earlier moves both dates back 7 days', () {
      expect(
        HistoryRange.shift(
          from: LocalDate(2026, 10, 5),
          to: today,
          later: false,
          today: today,
        ),
        (from: LocalDate(2026, 9, 28), to: LocalDate(2026, 10, 5)),
      );
    });

    test('later moves both dates forward 7 days', () {
      expect(
        HistoryRange.shift(
          from: LocalDate(2026, 9, 1),
          to: LocalDate(2026, 9, 30),
          later: true,
          today: today,
        ),
        (from: LocalDate(2026, 9, 8), to: LocalDate(2026, 10, 7)),
      );
    });

    test('later stops at today and keeps the length', () {
      expect(
        HistoryRange.shift(
          from: LocalDate(2026, 10, 1),
          to: LocalDate(2026, 10, 9),
          later: true,
          today: today,
        ),
        (from: LocalDate(2026, 10, 4), to: today),
      );
    });

    test('later does nothing when the range already ends today', () {
      expect(
        HistoryRange.shift(
          from: LocalDate(2026, 10, 5),
          to: today,
          later: true,
          today: today,
        ),
        isNull,
      );
    });

    test('a one-day range moves as one day', () {
      final r = HistoryRange.shift(
        from: LocalDate(2026, 3, 29),
        to: LocalDate(2026, 3, 29),
        later: false,
        today: today,
      );
      expect(r, (from: LocalDate(2026, 3, 22), to: LocalDate(2026, 3, 22)));
    });

    test('crosses a year boundary', () {
      expect(
        HistoryRange.shift(
          from: LocalDate(2026, 1, 3),
          to: LocalDate(2026, 1, 9),
          later: false,
          today: today,
        ),
        (from: LocalDate(2025, 12, 27), to: LocalDate(2026, 1, 2)),
      );
    });
  });

  group('CalendarRules.swipe (A46)', () {
    final months = CalendarRules.months(
      today: today,
      firstEntry: LocalDate(2026, 8, 20),
    ); // Aug 2026 .. Jan 2027

    test('earlier goes to the previous month and selects the 1st', () {
      expect(
        CalendarRules.swipe(
          months: months,
          current: (year: 2026, month: 10),
          later: false,
          today: today,
        ),
        (month: (year: 2026, month: 9), selected: LocalDate(2026, 9, 1)),
      );
    });

    test('back into the current month selects today', () {
      expect(
        CalendarRules.swipe(
          months: months,
          current: (year: 2026, month: 11),
          later: false,
          today: today,
        ),
        (month: (year: 2026, month: 10), selected: today),
      );
    });

    test('later crosses the year', () {
      expect(
        CalendarRules.swipe(
          months: months,
          current: (year: 2026, month: 12),
          later: true,
          today: today,
        ),
        (month: (year: 2027, month: 1), selected: LocalDate(2027, 1, 1)),
      );
    });

    test('stops at the first and last pill (CAL-1)', () {
      expect(
        CalendarRules.swipe(
          months: months,
          current: (year: 2026, month: 8),
          later: false,
          today: today,
        ),
        isNull,
      );
      expect(
        CalendarRules.swipe(
          months: months,
          current: (year: 2027, month: 1),
          later: true,
          today: today,
        ),
        isNull,
      );
    });
  });
}
