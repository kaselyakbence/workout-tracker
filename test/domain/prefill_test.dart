import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/log_rules.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/prefill.dart';

/// LOG-3', LOG-3a, LOG-3b, LOG-3c (TEST_NOTES 9, D39).
void main() {
  SetData s(int reps, [double? kg]) => SetData(reps: reps, weightKg: kg);

  // The owner's Shrug: last session 12, 12, 10, 10 reps at 24 kg.
  final shrug = [s(12, 24), s(12, 24), s(10, 24), s(10, 24)];

  group('Prefill.next (generic: sets now, cardio intervals in S7)', () {
    test('item k comes from the last session\'s item k', () {
      expect(
        Prefill.next(lastSession: [1, 2, 3], current: <int>[], empty: 0),
        1,
      );
      expect(Prefill.next(lastSession: [1, 2, 3], current: [9], empty: 0), 2);
      expect(
        Prefill.next(lastSession: [1, 2, 3], current: [9, 9], empty: 0),
        3,
      );
    });

    test('beyond the last session: the item just added', () {
      expect(Prefill.next(lastSession: [1, 2], current: [7, 8], empty: 0), 8);
      expect(
        Prefill.next(lastSession: [1, 2], current: [7, 8, 5], empty: 0),
        5,
      );
    });

    test('no history and nothing added yet: empty', () {
      expect(Prefill.next(lastSession: <int>[], current: <int>[], empty: 0), 0);
    });

    test('no history, but sets added: the item just added', () {
      expect(Prefill.next(lastSession: <int>[], current: [4, 6], empty: 0), 6);
    });
  });

  group('LogRules.prefill (strength steppers)', () {
    test('the Shrug example: 12, 12, 10, 10, then the set just added', () {
      final added = <SetData>[];
      final shown = <StepperValues>[];
      for (var k = 0; k < 6; k++) {
        final v = LogRules.prefill(lastSession: shrug, current: added);
        shown.add(v);
        added.add(s(v.reps, v.weightKg));
      }
      expect(shown.map((v) => v.reps), [12, 12, 10, 10, 10, 10]);
      expect(shown.every((v) => v.weightKg == 24), isTrue);
    });

    test('a changed value does not carry to the next set (LOG-3a)', () {
      // Set 1 was done as 15 × 30 instead of 12 × 24.
      final v = LogRules.prefill(lastSession: shrug, current: [s(15, 30)]);
      expect(v, (reps: 12, weightKg: 24.0)); // last session's set 2
    });

    test('beyond the last session it follows the set just added', () {
      final v = LogRules.prefill(
        lastSession: [s(8, 40)],
        current: [s(8, 40), s(6, 42.5)],
      );
      expect(v, (reps: 6, weightKg: 42.5));
    });

    test('fewer sets than last time: set k still comes from last time', () {
      final v = LogRules.prefill(lastSession: shrug, current: [s(1, 1)]);
      expect(v.reps, 12);
    });

    test('no history: 0 and 0, then the previous set', () {
      expect(
        LogRules.prefill(
          lastSession: const <SetData>[],
          current: const <SetData>[],
        ),
        (reps: 0, weightKg: 0.0),
      );
      expect(
        LogRules.prefill(lastSession: const <SetData>[], current: [s(5, 20)]),
        (reps: 5, weightKg: 20.0),
      );
    });

    test('resuming a draft continues from its set count (LOG-3b)', () {
      final draft = [s(12, 24), s(11, 24)];
      expect(LogRules.prefill(lastSession: shrug, current: draft), (
        reps: 10,
        weightKg: 24.0,
      ));
    });

    test('reps-only sets pre-fill reps; weight stays 0 (LOG-3c)', () {
      final v = LogRules.prefill(lastSession: [s(10), s(8)], current: [s(10)]);
      expect(v, (reps: 8, weightKg: 0.0));
    });
  });
}
