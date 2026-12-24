import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';

void main() {
  final en = NumberFormatter('en');

  group('weight display (UNIT-4)', () {
    for (final (kg, unit, expected) in [
      (88.0, WeightUnit.kg, '88'),
      (112.5, WeightUnit.kg, '112.5'),
      (63.55, WeightUnit.kg, '63.55'),
      (63.554, WeightUnit.kg, '63.55'),
      (63.555, WeightUnit.kg, '63.56'),
      (0.0, WeightUnit.kg, '0'),
      (39.916, WeightUnit.lb, '88'), // 88.0004 lb
      (51.0291416, WeightUnit.lb, '112.5'),
      (1000.0, WeightUnit.kg, '1000'), // no grouping inside a set weight
    ]) {
      test('$kg kg in $unit = $expected', () {
        expect(en.weight(kg, unit), expected);
      });
    }

    test('uses the locale decimal separator', () {
      expect(NumberFormatter('hu').weight(112.5, WeightUnit.kg), '112,5');
      expect(NumberFormatter('de').decimal(63.55), '63,55');
    });
  });

  group('converted set weights, one decimal (FIX-28a, D82)', () {
    // Home, History, History (all), Edit session, the Unfinished sheet,
    // the Exercises top set and the run all format sets through these.
    test('8 kg shown in lb is 17.6 in every set format', () {
      const s = SetData(reps: 8, weightKg: 8);
      expect(en.set(s, WeightUnit.lb, useWeight: true), '8 reps × 17.6 lb');
      expect(en.topSet(s, WeightUnit.lb, useWeight: true), '8 × 17.6 lb');
    });

    test('88 lb shown in kg is 39.9; body weight keeps 2 decimals', () {
      const kg = 88 * UnitConverter.kgPerLb;
      expect(
        en.set(
          const SetData(reps: 8, weightKg: kg),
          WeightUnit.kg,
          useWeight: true,
        ),
        '8 reps × 39.9 kg',
      );
      expect(en.bodyWeight(kg, WeightUnit.kg), '39.92');
    });
  });

  group('totals (UNIT-4)', () {
    test('whole number with thousands separators', () {
      // 9,304 lb control value from the old app.
      expect(en.total(9304 * UnitConverter.kgPerLb, WeightUnit.lb), '9,304');
      expect(en.total(4220.2, WeightUnit.kg), '4,220');
      expect(en.total(0.4, WeightUnit.kg), '0');
      expect(en.total(0.5, WeightUnit.kg), '1');
    });
  });

  group('signed delta (BODY-4)', () {
    for (final (value, expected) in [
      (0.5, '+0.5'),
      (-1.24, '−1.2'),
      (-1.25, '−1.3'),
      (0.04, '0.0'),
      (-0.04, '0.0'),
      (12.0, '+12.0'),
    ]) {
      test('$value = $expected', () {
        expect(en.signedDelta(value), expected);
      });
    }
  });

  test('axis labels: one decimal only for steps under 1 (Q102)', () {
    final f = NumberFormatter('en_GB');
    expect(f.axis(74, 0.2), '74.0');
    expect(f.axis(74.2, 0.2), '74.2');
    expect(f.axis(74.5, 0.5), '74.5');
    expect(f.axis(75, 0.5), '75.0');
    expect(f.axis(76, 2), '76');
  });

  test('month names and the day of a tapped point (BODY-19, BODY-20)', () {
    expect(DateFormatter('en_GB').monthName(3), 'Mar');
    expect(DateFormatter('en_US').monthName(12), 'Dec');
    final day = LocalDate(2026, 11, 14);
    expect(DateFormatter('en_GB').weekdayDay(day), 'Sat, 14 Nov');
    expect(DateFormatter('en_US').weekdayDay(day), 'Sat, Nov 14');
  });

  group('set text (FMT-2)', () {
    test('reps and weight', () {
      expect(
        en.set(
          const SetData(reps: 8, weightKg: 88 * UnitConverter.kgPerLb),
          WeightUnit.lb,
          useWeight: true,
        ),
        '8 reps × 88 lb',
      );
      expect(
        en.set(
          const SetData(reps: 6, weightKg: 0),
          WeightUnit.kg,
          useWeight: true,
        ),
        '6 reps × 0 kg',
      );
    });

    test('reps only and singular', () {
      expect(
        en.set(const SetData(reps: 12), WeightUnit.lb, useWeight: false),
        '12 reps',
      );
      expect(
        en.set(const SetData(reps: 1), WeightUnit.lb, useWeight: false),
        '1 rep',
      );
    });

    test('Use weight off hides a saved weight; on, a set without one reads '
        'as reps only (TIME-3)', () {
      const s = SetData(reps: 8, weightKg: 40);
      expect(en.set(s, WeightUnit.kg, useWeight: false), '8 reps');
      expect(
        en.set(const SetData(reps: 8), WeightUnit.kg, useWeight: true),
        '8 reps',
      );
    });

    test('a time set reads 0:45, or 0:45 × 10 kg (TIME-4, TIME-14)', () {
      const s = SetData.timed(durationSeconds: 45);
      const w = SetData.timed(durationSeconds: 45, weightKg: 10);
      expect(en.set(s, WeightUnit.kg, useWeight: false), '0:45');
      expect(en.set(w, WeightUnit.kg, useWeight: true), '0:45 × 10 kg');
      expect(en.set(w, WeightUnit.kg, useWeight: false), '0:45');
      expect(en.topSet(w, WeightUnit.kg, useWeight: true), '0:45 × 10 kg');
      expect(en.recordWeightHeld(12.5, 30, WeightUnit.kg), '12.5 kg × 0:30');
    });

    test('formatHold: m:ss without a leading zero', () {
      expect(formatHold(0), '0:00');
      expect(formatHold(45), '0:45');
      expect(formatHold(60), '1:00');
      expect(formatHold(135), '2:15');
      expect(formatHold(3599), '59:59');
    });
  });

  group('top set (wireframe 3)', () {
    test('with unit, or reps only', () {
      expect(
        en.topSet(
          const SetData(reps: 8, weightKg: 11 * UnitConverter.kgPerLb),
          WeightUnit.lb,
          useWeight: true,
        ),
        '8 × 11 lb',
      );
      expect(
        en.topSet(const SetData(reps: 12), WeightUnit.lb, useWeight: false),
        '12 reps',
      );
    });
  });

  group('formatMinutesSeconds (SET-3)', () {
    for (final (s, text) in [
      (105, '01:45'),
      (15, '00:15'),
      (600, '10:00'),
      (0, '00:00'),
      (-5, '00:00'),
    ]) {
      test('$s s = $text', () => expect(formatMinutesSeconds(s), text));
    }
  });

  group('DateFormatter (TIME-7)', () {
    test('entry header (FMT-3) and chart day/month labels', () {
      final d = LocalDate(2025, 11, 21);
      expect(DateFormatter('en_GB').entryDate(d), 'Fri, 21 Nov 2025');
      expect(DateFormatter('en_US').entryDate(d), 'Fri, Nov 21, 2025');
      expect(DateFormatter('en_GB').dayMonth(LocalDate(2026, 7, 20)), '20/07');
      expect(DateFormatter('en_US').dayMonth(LocalDate(2026, 7, 20)), '7/20');
      expect(DateFormatter('en_GB').monthYear(2026, 10), 'Oct 2026');
      expect(
        [for (var d = 1; d <= 7; d++) DateFormatter('en_GB').weekdayHeader(d)],
        ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
      );
      expect(
        DateFormatter('en_GB').dayMonthShort(LocalDate(2026, 2, 24)),
        '24 Feb',
      );
      final sun = LocalDate(2026, 10, 11);
      expect(DateFormatter('en_GB').weekdayDayMonth(sun), 'Sun 11 Oct');
      expect(DateFormatter('en_US').weekdayDayMonth(sun), 'Sun, Oct 11');
    });

    test('follows the locale', () {
      final d = LocalDate(2023, 3, 14);
      expect(DateFormatter('en_GB').mediumDate(d), '14 Mar 2023');
      expect(DateFormatter('en_US').mediumDate(d), 'Mar 14, 2023');
    });
  });

  group('chips date and time (TIME-2, TIME-7)', () {
    // 17:00 at +02:00 = 15:00 UTC.
    final i = ZonedInstant(
      DateTime.utc(2026, 10, 12, 15).millisecondsSinceEpoch,
      120,
    );

    test('short date follows the locale', () {
      expect(DateFormatter('en_GB').shortDate(i.localDate), '12/10/2026');
      expect(DateFormatter('en_US').shortDate(i.localDate), '10/12/2026');
    });

    test('time uses the stored offset and the locale style', () {
      expect(DateFormatter('en_GB').time(i), '17:00');
      expect(DateFormatter('en_US').time(i), '5:00 PM');
      expect(DateFormatter('en_US').time(i, force24h: true), '17:00');
    });
  });
}
