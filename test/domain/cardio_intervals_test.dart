import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/cardio.dart';
import 'package:workoutlog/domain/cardio_intervals.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/cardio_rules.dart';
import 'package:workoutlog/domain/validation/number_input.dart';

CardioField preset(CardioPreset p, {bool hidden = false}) => CardioField(
  id: p.name,
  exerciseId: 'x',
  preset: p,
  position: p.index + 1,
  hidden: hidden,
);

CardioField custom(String name, {CardioScope? scope, bool hidden = false}) =>
    CardioField(
      id: name,
      exerciseId: 'x',
      name: name,
      step: 1,
      position: 10,
      hidden: hidden,
      customScope: scope,
    );

CardioInterval iv(int seconds, [Map<String, double> values = const {}]) =>
    CardioInterval(durationSeconds: seconds, values: values);

void main() {
  // The Stairmaster sample (WIREFRAME_SAMPLE_DATA, sprint 8, 5).
  final level = preset(CardioPreset.level);
  final calories = preset(CardioPreset.calories);
  final floors = custom('floors', scope: CardioScope.session);
  final fields = [level, calories, floors];
  final stairs = CardioData.ofIntervals(
    [
      iv(60, {'level': 6}),
      iv(120, {'level': 8}),
      iv(600, {'level': 10}),
    ],
    values: {'calories': 142, 'floors': 38},
  );

  group('scope (INT-6)', () {
    test('presets: Distance, Calories, Heart rate per session', () {
      expect(
        {for (final p in CardioPreset.values) p: p.scope},
        {
          CardioPreset.distance: CardioScope.session,
          CardioPreset.speed: CardioScope.interval,
          CardioPreset.incline: CardioScope.interval,
          CardioPreset.level: CardioScope.interval,
          CardioPreset.heart: CardioScope.session,
          CardioPreset.calories: CardioScope.session,
        },
      );
    });

    test('custom fields default to per interval', () {
      expect(custom('a').scope, CardioScope.interval);
      expect(floors.scope, CardioScope.session);
    });
  });

  group('CardioSummary (INT-7, INT-12)', () {
    test('the total duration is the sum of the intervals', () {
      expect(stairs.durationSeconds, 780);
    });

    test('Level is the duration-weighted average, whole-session as typed', () {
      final v = CardioSummary.values(stairs, fields);
      expect(v['level'], closeTo(122 / 13, 1e-9));
      expect(v['calories'], 142);
      expect(v['floors'], 38);
      expect(CardioSummary.isAverage(stairs, level), isTrue);
      expect(CardioSummary.isAverage(stairs, calories), isFalse);
      expect(CardioSummary.hasIntervalsRow(stairs), isTrue);
    });

    test('Distance and Calories in intervals are summed', () {
      final data = CardioData.ofIntervals([
        iv(60, {'distance': 200, 'speed': 6}),
        iv(180, {'distance': 600, 'speed': 10}),
      ]);
      final f = [preset(CardioPreset.distance), preset(CardioPreset.speed)];
      final v = CardioSummary.values(data, f);
      expect(v['distance'], 800);
      expect(v['speed'], 9);
    });

    test('an average skips intervals without a value', () {
      final data = CardioData.ofIntervals([
        iv(60, {'level': 4}),
        iv(600),
      ]);
      expect(CardioSummary.values(data, fields)['level'], 4);
    });

    test('an old session reads as one interval; nothing is rewritten', () {
      const old = CardioData(
        durationSeconds: 1500,
        values: {'level': 8, 'calories': 280, 'floors': 52},
      );
      expect(CardioSummary.intervalsOf(old, fields), [
        iv(1500, {'level': 8}),
      ]);
      expect(CardioSummary.sessionValuesOf(old, fields), {
        'calories': 280,
        'floors': 52,
      });
      expect(CardioSummary.values(old, fields), old.values);
      expect(CardioSummary.isAverage(old, level), isFalse);
      expect(CardioSummary.hasIntervalsRow(old), isFalse);
    });

    test('one interval shows no avg and no Intervals row', () {
      final one = CardioData.ofIntervals([
        iv(600, {'level': 7}),
      ]);
      expect(CardioSummary.isAverage(one, level), isFalse);
      expect(CardioSummary.hasIntervalsRow(one), isFalse);
    });

    test('a scope changed later keeps saved values where they were', () {
      // Floors was per interval when the session was saved.
      final data = CardioData.ofIntervals([
        iv(60, {'floors': 5}),
        iv(60, {'floors': 7}),
      ]);
      expect(CardioSummary.values(data, fields)['floors'], 6);
      expect(CardioSummary.sessionValuesOf(data, fields), isEmpty);
    });
  });

  group('CardioIntervalLog (INT-2 to INT-5, INT-10)', () {
    test('cards: visible per-interval fields; sheet: whole-session ones', () {
      final all = [
        ...fields,
        preset(CardioPreset.speed, hidden: true),
        preset(CardioPreset.distance),
      ];
      expect(CardioIntervalLog.cardFields(all), [level]);
      expect(
        [for (final f in CardioIntervalLog.sessionFields(all)) f.id],
        ['distance', 'calories', 'floors'],
      );
    });

    test('prefill: the last interval of the previous session', () {
      expect(
        CardioIntervalLog.prefill(fields: fields, last: stairs),
        iv(600, {'level': 10}),
      );
    });

    test('prefill: an old session gives its duration and Level', () {
      expect(
        CardioIntervalLog.prefill(
          fields: fields,
          last: const CardioData(
            durationSeconds: 1500,
            values: {'level': 8, 'calories': 280},
          ),
        ),
        iv(1500, {'level': 8}),
      );
    });

    test('prefill: a draft wins; nothing gives 00:00', () {
      final draft = CardioData.ofIntervals([
        iv(60, {'level': 6}),
      ]);
      expect(
        CardioIntervalLog.prefill(fields: fields, draft: draft, last: stairs),
        iv(60, {'level': 6}),
      );
      expect(CardioIntervalLog.prefill(fields: fields), iv(0));
    });

    test('Add interval needs a duration and stays within 24 hours', () {
      expect(CardioIntervalLog.canAdd(const [], iv(0)), isFalse);
      expect(CardioIntervalLog.canAdd(const [], iv(60)), isTrue);
      final long = [iv(CardioRules.maxDurationSeconds - 60)];
      expect(CardioIntervalLog.canAdd(long, iv(60)), isTrue);
      expect(CardioIntervalLog.canAdd(long, iv(61)), isFalse);
      // Save interval 1 replaces its own duration.
      expect(CardioIntervalLog.canAdd(long, iv(120), replacing: 0), isTrue);
    });

    test('Finish with an empty list saves the cards as one interval', () {
      expect(
        CardioIntervalLog.toFinish(const [], iv(600, {'level': 6}), fields),
        [
          iv(600, {'level': 6}),
        ],
      );
      expect(CardioIntervalLog.toFinish(const [], iv(0), fields), isNull);
    });

    test('Finish with a list ignores the cards (decision 2A)', () {
      final list = [
        iv(60, {'level': 6}),
      ];
      expect(
        CardioIntervalLog.toFinish(list, iv(900, {'level': 12}), fields),
        list,
      );
      expect(CardioIntervalLog.finishTotal(list, iv(900)), 60);
      expect(CardioIntervalLog.finishTotal(const [], iv(900)), 900);
    });

    test('a draft holds the intervals and the kept session values', () {
      final data = CardioIntervalLog.toSave(
        intervals: [
          iv(60, {'level': 6}),
        ],
        card: iv(120, {'level': 8}),
        sessionValues: const {'calories': 100},
        fields: fields,
      );
      expect(data!.intervals, [
        iv(60, {'level': 6}),
      ]);
      expect(data.durationSeconds, 60);
      expect(data.values, {'calories': 100});
    });

    test('a draft without a list is the cards; 00:00 is no draft', () {
      final data = CardioIntervalLog.toSave(
        intervals: const [],
        card: iv(120, {'level': 8, 'calories': 3}),
        sessionValues: const {},
        fields: fields,
      );
      expect(
        data,
        const CardioData(durationSeconds: 120, values: {'level': 8}),
      );
      expect(
        CardioIntervalLog.toSave(
          intervals: const [],
          card: iv(0),
          sessionValues: const {},
          fields: fields,
        ),
        isNull,
      );
    });

    test('a draft reopened keeps its session values for the sheet', () {
      const old = CardioData(
        durationSeconds: 600,
        values: {'level': 8, 'calories': 90},
      );
      expect(CardioIntervalLog.draftSessionValues(old, fields), {
        'calories': 90,
      });
      expect(CardioIntervalLog.draftIntervals(old), isEmpty);
    });
  });

  group('CardioRules.checkSession with intervals', () {
    test('accepts the sample', () {
      CardioRules.checkSession(stairs, fields);
    });

    test('refuses a wrong total and an interval under 1 second', () {
      expect(
        () => CardioRules.checkSession(
          CardioData(durationSeconds: 61, intervals: [iv(60)]),
          fields,
        ),
        throwsA(isA<InvalidCardioValueException>()),
      );
      expect(
        () => CardioRules.checkSession(
          CardioData.ofIntervals([iv(60), iv(0)]),
          fields,
        ),
        throwsA(isA<InvalidCardioValueException>()),
      );
    });

    test('refuses an interval value of an unknown field', () {
      expect(
        () => CardioRules.checkSession(
          CardioData.ofIntervals([
            iv(60, {'nope': 1}),
          ]),
          fields,
        ),
        throwsA(isA<InvalidCardioValueException>()),
      );
    });
  });

  group('CardioSessionEdit with intervals (INT-9)', () {
    CardioFieldInput input(
      CardioField f,
      String text, {
      String? initial,
      double? stored,
    }) => (field: f, text: text, initialText: initial ?? text, stored: stored);

    test('columns: per-interval fields; WHOLE SESSION: the others', () {
      expect(CardioSessionEdit.intervalFields(fields, stairs), [level]);
      expect(CardioSessionEdit.sessionFields(fields, stairs), [
        calories,
        floors,
      ]);
    });

    test('a hidden field or a changed scope with a value stays editable', () {
      final hiddenSpeed = preset(CardioPreset.speed, hidden: true);
      final data = CardioData.ofIntervals([
        iv(60, {'speed': 8, 'floors': 3}),
      ]);
      expect(CardioSessionEdit.intervalFields([...fields, hiddenSpeed], data), [
        hiddenSpeed,
        level,
        floors,
      ]);
    });

    test('an old session edits as one interval', () {
      const old = CardioData(
        durationSeconds: 1500,
        values: {'level': 8, 'calories': 280, 'floors': 52},
      );
      expect(CardioSessionEdit.intervalFields(fields, old), [level]);
      expect(CardioSessionEdit.sessionFields(fields, old), [calories, floors]);
    });

    test('valid rows give the session; untouched values stay exact', () {
      final r = CardioSessionEdit.validate(
        intervals: [
          (seconds: 60, fields: [input(level, '6', stored: 6)]),
          (seconds: 120, fields: [input(level, '9', initial: '8', stored: 8)]),
        ],
        session: [
          input(calories, '142', stored: 142),
          input(floors, '', initial: '38', stored: 38),
        ],
        distanceUnit: DistanceUnit.km,
      );
      expect(
        r.data,
        CardioData.ofIntervals(
          [
            iv(60, {'level': 6}),
            iv(120, {'level': 9}),
          ],
          values: {'calories': 142},
        ),
      );
    });

    test('errors: a row under 1 s, a bad value, no rows, over 24 h', () {
      final r = CardioSessionEdit.validate(
        intervals: [
          (seconds: 0, fields: [input(level, 'x', initial: '6')]),
        ],
        session: const [],
        distanceUnit: DistanceUnit.km,
      );
      expect(r.data, isNull);
      expect(r.durationErrors, {0: NumberInputError.tooSmall});
      expect(r.valueErrors[0]!.keys, ['level']);
      final none = CardioSessionEdit.validate(
        intervals: const [],
        session: const [],
        distanceUnit: DistanceUnit.km,
      );
      expect((none.data, none.noIntervals), (null, true));
      final long = CardioSessionEdit.validate(
        intervals: [
          (seconds: CardioRules.maxDurationSeconds, fields: const []),
          (seconds: 1, fields: const []),
        ],
        session: const [],
        distanceUnit: DistanceUnit.km,
      );
      expect((long.data, long.tooLong), (null, true));
    });
  });
}
