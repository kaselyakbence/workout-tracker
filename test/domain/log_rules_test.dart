import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/log_rules.dart';
import 'package:workoutlog/domain/models/models.dart';
import '../helpers/exercises.dart';

void main() {
  // Pre-fill (LOG-3', replacing LOG-3 / Q8): see prefill_test.dart.

  group('editing a set (FIX-33b)', () {
    test('loads the set into the steppers; no weight shows as 0', () {
      expect(LogRules.valuesOf(const SetData(reps: 6, weightKg: 39.9)), (
        reps: 6,
        weightKg: 39.9,
      ));
      expect(LogRules.valuesOf(const SetData(reps: 12)), (
        reps: 12,
        weightKg: 0.0,
      ));
    });

    test('saving goes through the same check as Add set', () {
      final edited = LogRules.valuesOf(const SetData(reps: 6, weightKg: 40));
      expect(
        LogRules.setToAdd(edited, repsWeight),
        const SetData(reps: 6, weightKg: 40),
      );
      expect(LogRules.setToAdd((reps: 0, weightKg: 40), repsWeight), isNull);
    });
  });

  group('timed exercises (TIME-3, TIME-4 (sprint 8))', () {
    test('Use weight decides whether the weight is saved', () {
      final on = exerciseOf(ExerciseType.repsOnly, useWeight: true);
      final off = exerciseOf(ExerciseType.repsWeight, useWeight: false);
      expect(
        LogRules.setToAdd((reps: 8, weightKg: 20), on),
        const SetData(reps: 8, weightKg: 20),
      );
      expect(
        LogRules.setToAdd((reps: 8, weightKg: 20), off),
        const SetData(reps: 8),
      );
    });

    test('a time set: at least 1 second, the weight only with Use weight', () {
      expect(
        LogRules.setToAdd((reps: 0, weightKg: 10), timeOnly, seconds: 45),
        const SetData.timed(durationSeconds: 45),
      );
      expect(
        LogRules.setToAdd((reps: 0, weightKg: 10), timeWeight, seconds: 45),
        const SetData.timed(durationSeconds: 45, weightKg: 10),
      );
      expect(
        LogRules.setToAdd((reps: 0, weightKg: 10), timeOnly, seconds: 0),
        isNull,
      );
    });

    test('the Time card steps 5 s within 0:00 to 59:59', () {
      expect(LogRules.stepHold(45, 1), 50);
      expect(LogRules.stepHold(45, -1), 40);
      expect(LogRules.stepHold(3, -1), 0);
      expect(LogRules.stepHold(0, -1), 0);
      expect(LogRules.stepHold(3597, 1), 3599);
    });

    test('the goal: the stored one, else 1:00 (A95); 0 = no target', () {
      expect(LogRules.holdGoal(timeOnly), 60);
      expect(
        LogRules.holdGoal(exerciseOf(ExerciseType.timed, timeGoalSeconds: 0)),
        0,
      );
      expect(
        LogRules.holdGoal(exerciseOf(ExerciseType.timed, timeGoalSeconds: 30)),
        30,
      );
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
      expect(LogRules.setToAdd((reps: 0, weightKg: 40), repsWeight), isNull);
      expect(
        LogRules.setToAdd((reps: 8, weightKg: 40), repsWeight),
        const SetData(reps: 8, weightKg: 40),
      );
      expect(
        LogRules.setToAdd((reps: 12, weightKg: 40), repsOnly),
        const SetData(reps: 12),
      );
      // Bodyweight: 0 kg is valid.
      expect(
        LogRules.setToAdd((reps: 6, weightKg: 0), repsWeight),
        const SetData(reps: 6, weightKg: 0),
      );
    });
  });

  group('kg | lb switch (UNIT-13)', () {
    // The steppers hold kg; a switch changes only the unit shown, so the
    // weight stays the same and switching back restores the number.
    final kg88lb = UnitConverter.displayToKg(88, WeightUnit.lb);

    test('88 lb shows as 39.9 kg, and back as 88 lb (FIX-28c)', () {
      expect(LogRules.displayWeight(kg88lb, WeightUnit.kg), 39.9);
      expect(LogRules.displayWeight(kg88lb, WeightUnit.lb), 88);
    });

    test('8 kg shows as 17.6 lb, and back as 8 kg (FIX-28a, b)', () {
      final kg = LogRules.typedWeightKg(8, WeightUnit.kg);
      expect(LogRules.displayWeight(kg, WeightUnit.lb), 17.6);
      expect(LogRules.displayWeight(kg, WeightUnit.kg), 8);
    });

    test('many switches never drift', () {
      for (final start in [88.0, 112.5, 63.55, 17.64, 0.0, 9999.0]) {
        for (final typedIn in WeightUnit.values) {
          final kg = LogRules.typedWeightKg(start, typedIn);
          var shown = 0.0;
          for (var i = 0; i < 11; i++) {
            final unit = WeightUnit.values[(typedIn.index + i) % 2];
            shown = LogRules.displayWeight(kg, unit);
          }
          expect(shown, start, reason: '$start $typedIn');
        }
      }
    });

    test('after a switch the steppers step from the number shown', () {
      final up = LogRules.stepWeightKg(kg88lb, 1, WeightUnit.kg);
      expect(LogRules.displayWeight(up, WeightUnit.kg), 40.9);
      final upLb = LogRules.stepWeightKg(8, 1, WeightUnit.lb);
      expect(LogRules.displayWeight(upLb, WeightUnit.lb), 18.6);
      final downLb = LogRules.stepWeightKg(upLb, -1, WeightUnit.lb);
      expect(LogRules.displayWeight(downLb, WeightUnit.lb), 17.6);
      expect(LogRules.displayWeight(downLb, WeightUnit.kg), 8);
    });

    test('confirming the number shown keeps the stored weight (FIX-28b)', () {
      expect(LogRules.typedWeightKg(17.6, WeightUnit.lb, currentKg: 8), 8);
      expect(
        LogRules.typedWeightKg(18, WeightUnit.lb, currentKg: 8),
        UnitConverter.displayToKg(18, WeightUnit.lb),
      );
      expect(
        LogRules.typedWeightKg(17.6, WeightUnit.lb),
        UnitConverter.displayToKg(17.6, WeightUnit.lb),
      );
    });
  });

  group('suggestion from the original measurement (FIX-29a)', () {
    test('8 kg logged earlier is suggested as 17.6 lb', () {
      final v = LogRules.prefill(
        lastSession: const [SetData(reps: 8, weightKg: 8)],
        current: const [],
      );
      expect(v.weightKg, 8);
      expect(LogRules.displayWeight(v.weightKg, WeightUnit.lb), 17.6);
      expect(LogRules.displayWeight(v.weightKg, WeightUnit.kg), 8);
    });

    test('88 lb logged earlier is suggested as 39.9 kg', () {
      final kg88lb = UnitConverter.displayToKg(88, WeightUnit.lb);
      final v = LogRules.prefill(
        lastSession: [SetData(reps: 8, weightKg: kg88lb)],
        current: const [],
      );
      expect(LogRules.displayWeight(v.weightKg, WeightUnit.kg), 39.9);
      expect(LogRules.displayWeight(v.weightKg, WeightUnit.lb), 88);
    });
  });

  group('session time marker (LOG-12, A58)', () {
    final created = DateTime.utc(2026, 10, 12, 15).millisecondsSinceEpoch;
    ZonedInstant at(int offsetSeconds) =>
        ZonedInstant(created + offsetSeconds * 1000, 120);

    test('less than a minute from the reference is not changed', () {
      expect(LogRules.isTimeChanged(at(0), created), isFalse);
      expect(LogRules.isTimeChanged(at(59), created), isFalse);
      expect(LogRules.isTimeChanged(at(-59), created), isFalse);
    });

    test('a minute or more, earlier or later, is changed', () {
      expect(LogRules.isTimeChanged(at(60), created), isTrue);
      expect(LogRules.isTimeChanged(at(-60), created), isTrue);
      expect(LogRules.isTimeChanged(at(-2 * 86400), created), isTrue);
    });

    test('the offset does not matter, only the instant', () {
      expect(
        LogRules.isTimeChanged(ZonedInstant(created, -300), created),
        isFalse,
      );
    });

    test('changedAt: a draft marks its time only when moved a minute', () {
      ZonedInstant? changed(ZonedInstant performed, {ZonedInstant? picked}) =>
          LogRules.changedAt(
            draftPerformedAt: performed,
            draftCreatedAtMillis: created,
            pickedAt: picked,
          );
      expect(changed(at(30)), isNull);
      expect(changed(at(-3600)), at(-3600));
      // With a draft, a time picked before it existed no longer counts.
      expect(changed(at(0), picked: at(-7200)), isNull);
    });

    test('changedAt: without a draft, the picked time (or nothing)', () {
      expect(
        LogRules.changedAt(
          draftPerformedAt: null,
          draftCreatedAtMillis: null,
          pickedAt: at(-600),
        ),
        at(-600),
      );
      expect(
        LogRules.changedAt(
          draftPerformedAt: null,
          draftCreatedAtMillis: null,
          pickedAt: null,
        ),
        isNull,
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
