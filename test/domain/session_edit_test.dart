import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/session_edit.dart';
import 'package:workoutlog/domain/unusual_values.dart';
import 'package:workoutlog/domain/validation/number_input.dart';
import '../helpers/exercises.dart';

void main() {
  final rw = repsWeight;

  group('validate (HIST-3)', () {
    test('valid rows become sets in order, weights stored in kg', () {
      final r = SessionEdit.validate(
        const [
          SessionSetInput(reps: '8', weight: '88'),
          SessionSetInput(reps: '6', weight: '112,5'),
        ],
        rw,
        WeightUnit.lb,
      );
      expect(r.isValid, isTrue);
      expect(r.sets!.map((s) => s.reps), [8, 6]);
      expect(
        r.sets!.first.weightKg,
        UnitConverter.displayToKg(88, WeightUnit.lb),
      );
      expect(
        r.sets!.last.weightKg,
        UnitConverter.displayToKg(112.5, WeightUnit.lb),
      );
    });

    test('zero sets cannot be saved', () {
      final r = SessionEdit.validate(const [], rw, WeightUnit.kg);
      expect(r.isValid, isFalse);
      expect(r.noSets, isTrue);
    });

    test('reps must be whole numbers of at least 1 (LOG-4)', () {
      final r = SessionEdit.validate(
        const [
          SessionSetInput(reps: '0', weight: '10'),
          SessionSetInput(reps: '2.5', weight: '10'),
          SessionSetInput(reps: '', weight: '10'),
          SessionSetInput(reps: '5', weight: '10'),
        ],
        rw,
        WeightUnit.kg,
      );
      expect(r.isValid, isFalse);
      expect(r.rowErrors.map((e) => e.reps), [
        NumberInputError.tooSmall,
        NumberInputError.notWhole,
        NumberInputError.empty,
        null,
      ]);
    });

    test('weights follow UNIT-5; 0 is allowed (bodyweight)', () {
      final r = SessionEdit.validate(
        const [
          SessionSetInput(reps: '5', weight: '-1'),
          SessionSetInput(reps: '5', weight: '1.234'),
          SessionSetInput(reps: '5', weight: '10000'),
          SessionSetInput(reps: '5', weight: ''),
          SessionSetInput(reps: '5', weight: '0'),
        ],
        rw,
        WeightUnit.kg,
      );
      expect(r.rowErrors.map((e) => e.weight), [
        NumberInputError.negative,
        NumberInputError.tooManyDecimals,
        NumberInputError.tooLarge,
        NumberInputError.empty,
        null,
      ]);
    });

    test('repsOnly ignores the weight column', () {
      final r = SessionEdit.validate(
        const [SessionSetInput(reps: '12')],
        repsOnly,
        WeightUnit.kg,
      );
      expect(r.sets!.single.weightKg, isNull);
    });

    test('an untouched weight keeps its stored kg (UNIT-6/7)', () {
      // 40 kg shows as 88.18 lb; re-parsing 88.18 lb would store 39.997.
      const original = SetData(reps: 8, weightKg: 40);
      final r = SessionEdit.validate(
        const [
          SessionSetInput(
            reps: '9',
            weight: '88.18',
            original: original,
            originalWeight: '88.18',
          ),
        ],
        rw,
        WeightUnit.lb,
      );
      expect(r.sets!.single.weightKg, 40);
      expect(r.sets!.single.reps, 9);
    });

    test('an edited weight is parsed in the display unit', () {
      const original = SetData(reps: 8, weightKg: 40);
      final r = SessionEdit.validate(
        const [
          SessionSetInput(
            reps: '8',
            weight: '90',
            original: original,
            originalWeight: '88.18',
          ),
        ],
        rw,
        WeightUnit.lb,
      );
      expect(
        r.sets!.single.weightKg,
        UnitConverter.displayToKg(90, WeightUnit.lb),
      );
    });
  });

  group('warnValues (WARN-5, WARN-8)', () {
    test('weights in kg; an untouched row keeps its stored kg', () {
      const rows = [
        SessionSetInput(
          reps: '8',
          weight: '132.3',
          original: SetData(reps: 8, weightKg: 60),
          originalWeight: '132.3',
        ),
        SessionSetInput(reps: '8', weight: '1320'),
        SessionSetInput(reps: '8', weight: 'x'),
        SessionSetInput(reps: '8'),
      ];
      final values = SessionEdit.warnValues(
        rows,
        UnusualKind.weight,
        WeightUnit.lb,
      );
      expect(values[0], 60);
      expect(values[1], closeTo(598.7, 0.1));
      expect(values.sublist(2), [null, null]);
    });

    test('Reps only checks the reps', () {
      final values = SessionEdit.warnValues(
        const [
          SessionSetInput(reps: '12'),
          SessionSetInput(reps: '0'),
          SessionSetInput(reps: ''),
        ],
        UnusualKind.reps,
        WeightUnit.kg,
      );
      expect(values, [12, null, null]);
    });
  });

  group('firstWarning (WARN-5, WARN-8)', () {
    final refs = {
      UnusualKind.duration: UnusualReference.of(const [45, 50, 40])!,
      UnusualKind.weight: UnusualReference.of(const [10, 10, 12])!,
    };

    test('Time and weight: an unusual weight is found too, with its kind', () {
      final found = SessionEdit.firstWarning(
        const [
          SessionSetInput(reps: '0:45', weight: '10'),
          SessionSetInput(reps: '0:50', weight: '100'),
        ],
        timeWeight,
        WeightUnit.kg,
        refs,
      )!;
      expect((found.index, found.kind), (1, UnusualKind.weight));
      expect(found.warning.direction, UnusualDirection.high);
    });

    test('the first unusual row wins; in one row the time comes first', () {
      final found = SessionEdit.firstWarning(
        const [
          SessionSetInput(reps: '0:45', weight: '10'),
          SessionSetInput(reps: '9:00', weight: '100'),
          SessionSetInput(reps: '9:00', weight: '10'),
        ],
        timeWeight,
        WeightUnit.kg,
        refs,
      )!;
      expect((found.index, found.kind), (1, UnusualKind.duration));
    });

    test('Time only never checks a weight; nothing unusual is null', () {
      expect(
        SessionEdit.firstWarning(
          const [SessionSetInput(reps: '0:45', weight: '100')],
          timeOnly,
          WeightUnit.kg,
          refs,
        ),
        isNull,
      );
    });
  });

  group('new row (+ Add set)', () {
    test('copies the last row, or is empty', () {
      expect(SessionEdit.newRow(const []).reps, '');
      final row = SessionEdit.newRow(const [
        SessionSetInput(reps: '8', weight: '88'),
        SessionSetInput(reps: '6', weight: '90'),
      ]);
      expect((row.reps, row.weight, row.original), ('6', '90', null));
    });
  });

  group('dirty check (HIST-5)', () {
    const at = ZonedInstant(1000, 120);
    const rows = [
      SessionSetInput(reps: '8', weight: '88'),
      SessionSetInput(reps: '6', weight: '88'),
    ];

    bool dirty({ZonedInstant time = at, List<SessionSetInput> now = rows}) =>
        SessionEdit.isDirty(
          initialAt: at,
          at: time,
          initialRows: rows,
          rows: now,
        );

    test('unchanged', () {
      expect(dirty(), isFalse);
      expect(
        dirty(
          now: [
            rows[0].copyWith(reps: ' 8 '),
            rows[1],
          ],
        ),
        isFalse,
        reason: 'whitespace only',
      );
    });

    test('time, offset, values, added or removed rows', () {
      expect(dirty(time: const ZonedInstant(2000, 120)), isTrue);
      expect(dirty(time: const ZonedInstant(1000, 60)), isTrue);
      expect(
        dirty(
          now: [
            rows[0],
            rows[1].copyWith(weight: '90'),
          ],
        ),
        isTrue,
      );
      expect(dirty(now: [rows[0]]), isTrue);
      expect(dirty(now: [...rows, SessionEdit.newRow(rows)]), isTrue);
    });
  });
}
