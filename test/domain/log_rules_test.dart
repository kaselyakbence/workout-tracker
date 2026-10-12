import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/log_rules.dart';
import 'package:workoutlog/domain/models/models.dart';

void main() {
  group('initial values (LOG-3, Q8)', () {
    test('draft last set wins, then last finished set, then 0', () {
      expect(
        LogRules.initialValues(
          draftLastSet: const SetData(reps: 6, weightKg: 40),
          lastFinishedSet: const SetData(reps: 8, weightKg: 50),
        ),
        (reps: 6, weightKg: 40.0),
      );
      expect(
        LogRules.initialValues(
          lastFinishedSet: const SetData(reps: 8, weightKg: 50),
        ),
        (reps: 8, weightKg: 50.0),
      );
      expect(LogRules.initialValues(), (reps: 0, weightKg: 0.0));
      expect(LogRules.initialValues(lastFinishedSet: const SetData(reps: 12)), (
        reps: 12,
        weightKg: 0.0,
      ));
    });
  });

  group('steppers (LOG-2, UNIT-5)', () {
    test('reps step by 1 within 0..9999', () {
      expect(LogRules.stepReps(8, 1), 9);
      expect(LogRules.stepReps(0, -1), 0);
      expect(LogRules.stepReps(9999, 1), 9999);
    });

    test('weight steps by 1 in the display unit', () {
      final kg88lb = UnitConverter.displayToKg(88, WeightUnit.lb);
      final up = LogRules.stepWeightKg(kg88lb, 1, WeightUnit.lb);
      expect(LogRules.displayWeight(up, WeightUnit.lb), 89);
      expect(LogRules.stepWeightKg(40, -1, WeightUnit.kg), 39);
    });

    test('weight keeps typed decimals and stops at 0', () {
      expect(LogRules.stepWeightKg(62.5, 1, WeightUnit.kg), 63.5);
      expect(LogRules.stepWeightKg(0.5, -1, WeightUnit.kg), 0);
      expect(LogRules.stepWeightKg(0, -1, WeightUnit.lb), 0);
    });

    test('typed weight is converted once and round-trips (UNIT-7)', () {
      final kg = LogRules.typedWeightKg(88, WeightUnit.lb);
      expect(LogRules.displayWeight(kg, WeightUnit.lb), 88);
      expect(LogRules.typedWeightKg(112.5, WeightUnit.kg), 112.5);
    });

    test('setToAdd needs reps >= 1 and drops weight for reps-only', () {
      expect(
        LogRules.setToAdd((reps: 0, weightKg: 40), ExerciseType.repsWeight),
        isNull,
      );
      expect(
        LogRules.setToAdd((reps: 8, weightKg: 40), ExerciseType.repsWeight),
        const SetData(reps: 8, weightKg: 40),
      );
      expect(
        LogRules.setToAdd((reps: 12, weightKg: 40), ExerciseType.repsOnly),
        const SetData(reps: 12),
      );
      // Bodyweight: 0 kg is valid.
      expect(
        LogRules.setToAdd((reps: 6, weightKg: 0), ExerciseType.repsWeight),
        const SetData(reps: 6, weightKg: 0),
      );
    });
  });

  group('date/time chips (TIME-4, TIME-5)', () {
    const zone = FixedOffsetZone(120);
    // Now: 12 Oct 2026 17:00 at +02:00.
    final now = zone.fromWallClock(DateTime(2026, 10, 12, 17));
    final current = zone.fromWallClock(DateTime(2026, 10, 12, 9, 30));

    test('new date keeps the time of day', () {
      final t = LogRules.withDate(current, LocalDate(2026, 10, 10), zone, now);
      expect(t.localDate, LocalDate(2026, 10, 10));
      expect(t.wallClock.hour, 9);
      expect(t.wallClock.minute, 30);
    });

    test('new time keeps the date', () {
      final t = LogRules.withTime(current, 7, 5, zone, now);
      expect(t.localDate, LocalDate(2026, 10, 12));
      expect((t.wallClock.hour, t.wallClock.minute), (7, 5));
    });

    test('future values are clamped to now', () {
      final later = LogRules.withTime(current, 18, 0, zone, now);
      expect(later, now);
      expect(
        LogRules.isFuture(zone.fromWallClock(DateTime(2026, 10, 12, 18)), now),
        isTrue,
      );
      // A past date with a late time is fine.
      final yesterdayLate = LogRules.withDate(
        zone.fromWallClock(DateTime(2026, 10, 12, 23)),
        LocalDate(2026, 10, 11),
        zone,
        now,
      );
      expect(yesterdayLate.wallClock.hour, 23);
    });
  });
}
