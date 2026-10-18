import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/cardio_rules.dart';

CardioField preset(CardioPreset p, {int position = 1, String? id}) =>
    CardioField(
      id: id ?? p.name,
      exerciseId: 'x',
      preset: p,
      position: position,
      hidden: false,
    );

CardioField custom(
  String name, {
  int position = 1,
  double step = 1,
  String? unit,
}) => CardioField(
  id: name,
  exerciseId: 'x',
  name: name,
  unit: unit,
  step: step,
  position: position,
  hidden: false,
);

Matcher throwsField(String reason) => throwsA(
  isA<InvalidCardioFieldException>().having((e) => e.reason, 'reason', reason),
);

Matcher throwsValue(String reason) => throwsA(
  isA<InvalidCardioValueException>().having((e) => e.reason, 'reason', reason),
);

void main() {
  group('custom fields (CARDIO-3)', () {
    test('name 1 to 30 characters, trimmed; unit up to 12, empty is none', () {
      final f = CardioRules.custom(
        name: '  Floors ',
        unit: ' floors ',
        step: 1,
        takenNameKeys: const {},
      );
      expect((f.name, f.unit, f.step), ('Floors', 'floors', 1.0));
      expect(
        CardioRules.custom(
          name: 'Floors',
          unit: '   ',
          step: 1,
          takenNameKeys: const {},
        ).unit,
        isNull,
      );
      expect(
        () => CardioRules.custom(name: '  ', step: 1, takenNameKeys: const {}),
        throwsField('name'),
      );
      expect(
        () => CardioRules.custom(
          name: 'x' * 31,
          step: 1,
          takenNameKeys: const {},
        ),
        throwsField('name'),
      );
      expect(
        CardioRules.custom(
          name: 'x' * 30,
          unit: 'u' * 12,
          step: 1,
          takenNameKeys: const {},
        ).name,
        hasLength(30),
      );
      expect(
        () => CardioRules.custom(
          name: 'Floors',
          unit: 'u' * 13,
          step: 1,
          takenNameKeys: const {},
        ),
        throwsField('unit'),
      );
    });

    test('names are unique within the activity, case-insensitively', () {
      expect(
        () => CardioRules.custom(
          name: 'FLOORS',
          step: 1,
          takenNameKeys: const {'floors'},
        ),
        throwsField('duplicate'),
      );
    });

    test('step is 0.1, 1, 5 or 10', () {
      for (final step in [0.1, 1.0, 5.0, 10.0]) {
        expect(
          CardioRules.custom(
            name: 'A',
            step: step,
            takenNameKeys: const {},
          ).step,
          step,
        );
      }
      for (final step in [0.0, 0.5, 2.0, 100.0, double.nan]) {
        expect(
          () => CardioRules.custom(
            name: 'A',
            step: step,
            takenNameKeys: const {},
          ),
          throwsField('step'),
        );
      }
    });
  });

  group('values (CARDIO-6, UNIT-5)', () {
    test('duration is 1 second to 24 hours', () {
      CardioRules.checkDuration(1);
      CardioRules.checkDuration(24 * 3600);
      expect(() => CardioRules.checkDuration(0), throwsValue('duration'));
      expect(
        () => CardioRules.checkDuration(24 * 3600 + 1),
        throwsValue('duration'),
      );
    });

    test('values are 0 or more, finite, within the field\'s limit', () {
      CardioRules.checkValue(preset(CardioPreset.level), 0);
      CardioRules.checkValue(preset(CardioPreset.level), 9999);
      CardioRules.checkValue(custom('Floors'), 9999);
      expect(
        () => CardioRules.checkValue(preset(CardioPreset.level), -1),
        throwsValue('range'),
      );
      expect(
        () => CardioRules.checkValue(preset(CardioPreset.calories), 10000),
        throwsValue('range'),
      );
      expect(
        () => CardioRules.checkValue(custom('Floors'), double.infinity),
        throwsValue('range'),
      );
      expect(
        () => CardioRules.checkValue(preset(CardioPreset.level), double.nan),
        throwsValue('range'),
      );
    });

    test('distance and speed allow 9999 in the larger display unit', () {
      // 9999 mi in metres, 9999 mph in km/h (stored metric, CARDIO-14).
      CardioRules.checkValue(preset(CardioPreset.distance), 9999 * 1609.344);
      CardioRules.checkValue(preset(CardioPreset.speed), 9999 * 1.609344);
      expect(
        () => CardioRules.checkValue(
          preset(CardioPreset.distance),
          9999 * 1609.344 + 1,
        ),
        throwsValue('range'),
      );
    });

    test('heart rate is a whole number', () {
      CardioRules.checkValue(preset(CardioPreset.heart), 142);
      expect(
        () => CardioRules.checkValue(preset(CardioPreset.heart), 142.5),
        throwsValue('whole'),
      );
    });

    test('a session\'s values must belong to its fields', () {
      final fields = [preset(CardioPreset.level), custom('Floors')];
      CardioRules.checkSession(
        const CardioData(
          durationSeconds: 60,
          values: {'level': 8, 'Floors': 12},
        ),
        fields,
      );
      expect(
        () => CardioRules.checkSession(
          const CardioData(durationSeconds: 60, values: {'other': 1}),
          fields,
        ),
        throwsValue('field'),
      );
      expect(
        () => CardioRules.checkSession(
          const CardioData(durationSeconds: 0),
          fields,
        ),
        throwsValue('duration'),
      );
    });
  });

  group('field order (CARDIO-4)', () {
    test('presets in catalog order, then custom fields by position', () {
      final sorted = CardioFieldOrder.sorted([
        custom('B', position: 7),
        preset(CardioPreset.calories, position: 1),
        custom('A', position: 3),
        preset(CardioPreset.distance, position: 9),
        preset(CardioPreset.level, position: 2),
      ]);
      expect(
        [for (final f in sorted) f.id],
        ['distance', 'level', 'calories', 'A', 'B'],
      );
    });
  });
}
