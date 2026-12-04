import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/presets.dart';
import 'package:workoutlog/domain/validation/names.dart';

const gym = PresetPack.gymBasics;
const body = PresetPack.bodyweight;
const cardio = PresetPack.cardioMachines;
const routines = PresetPack.routines;

PresetInventory inventory({
  List<String> exercises = const [],
  List<String> categories = const [],
  List<String> routines = const [],
}) => PresetInventory(
  exerciseIds: {for (final n in exercises) NameRules.key(n): 'id-$n'},
  categoryIds: {for (final n in categories) NameRules.key(n): 'id-$n'},
  routineKeys: {for (final n in routines) NameRules.key(n)},
);

/// SAMPLE_DATA_SPRINT4 section 3 (screens 63, 64).
final settingsProfile = inventory(
  exercises: ['Bench Press', 'Back Squat'],
  categories: ['Chest', 'Back', 'Biceps', 'Legs', 'Abs'],
);

void main() {
  // PRE-18 (sprint 8) reverses PRE-17: Plank comes back as a timed
  // exercise, with Dead Hang (Q93: Abs and Back).
  test('Bodyweight is 7 Reps only plus Plank and Dead Hang, Time only '
      '(PRE-18)', () {
    final names = [for (final e in PresetCatalog.bodyweight) e.name];
    expect(names, hasLength(9));
    expect(names.sublist(7), ['Plank', 'Dead Hang']);
    expect(
      PresetCatalog.bodyweight
          .take(7)
          .every((e) => e.type == ExerciseType.repsOnly),
      isTrue,
    );
    expect(
      [for (final e in PresetCatalog.bodyweight.skip(7)) (e.category, e.type)],
      [('Abs', ExerciseType.timed), ('Back', ExerciseType.timed)],
    );
    // A95 (PROPOSED): Plank 1:00, Dead Hang 0:30.
    expect(PresetCatalog.goalSeconds, {'Plank': 60, 'Dead Hang': 30});
  });

  group('catalog (PRE-1, PRE-6, PRE-9)', () {
    test('counts: 24 + 9 exercises in 7 categories, 6 cardio, 4 routines', () {
      expect(PresetCatalog.gymBasics, hasLength(24));
      expect(PresetCatalog.bodyweight, hasLength(9));
      expect(PresetCatalog.cardioMachines, hasLength(6));
      expect(PresetCatalog.routines, hasLength(4));
      expect(
        {for (final e in PresetCatalog.gymBasics) e.category},
        {'Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps', 'Legs', 'Abs'},
      );
    });

    test('names are valid, unique and no category is "Cardio"', () {
      final names = [
        for (final p in [gym, body, cardio]) ...PresetCatalog.namesOf(p),
      ];
      expect({for (final n in names) NameRules.key(n)}, hasLength(39));
      for (final n in names) {
        expect(
          NameRules.validate(n, maxLength: NameRules.exerciseMaxLength),
          isNull,
        );
      }
      for (final e in [
        ...PresetCatalog.gymBasics,
        ...PresetCatalog.bodyweight,
      ]) {
        expect(NameRules.validateCategory(e.category), isNull);
      }
    });

    test('every routine exercise is in Gym basics (PRE-2)', () {
      final gymNames = PresetCatalog.namesOf(gym).toSet();
      for (final r in PresetCatalog.routines) {
        expect(gymNames.containsAll(r.exercises), isTrue, reason: r.name);
      }
    });

    test('equals docs/sprint5/presets.json', () {
      final json =
          jsonDecode(File('docs/sprint5/presets.json').readAsStringSync())
              as Map<String, dynamic>;
      final packs = json['packs'] as Map<String, dynamic>;
      List<Map<String, dynamic>> items(String pack, String key) => [
        for (final e in (packs[pack] as Map<String, dynamic>)[key] as List)
          e as Map<String, dynamic>,
      ];
      const types = {
        'reps_and_weight': ExerciseType.repsWeight,
        'reps_only': ExerciseType.repsOnly,
        'time_only': ExerciseType.timed,
      };
      List<Object> exercises(String pack) => [
        for (final e in items(pack, 'exercises'))
          [e['name'], e['category'], types[e['type']]],
      ];
      expect(exercises('gym_basics'), [
        for (final e in PresetCatalog.gymBasics) [e.name, e.category, e.type],
      ]);
      expect(exercises('bodyweight'), [
        for (final e in PresetCatalog.bodyweight) [e.name, e.category, e.type],
      ]);
      expect({
        for (final e in items('bodyweight', 'exercises'))
          if (e['goal_seconds'] != null) e['name']: e['goal_seconds'],
      }, PresetCatalog.goalSeconds);
      // Duration is always logged, not a field (U0 check 7).
      const keys = {
        'Distance': CardioPreset.distance,
        'Speed': CardioPreset.speed,
        'Incline': CardioPreset.incline,
        'Level': CardioPreset.level,
        'Calories': CardioPreset.calories,
        'Heart rate': CardioPreset.heart,
      };
      expect(
        [
          for (final a in items('cardio_machines', 'activities'))
            [
              a['name'],
              for (final f in a['fields'] as List)
                if (f != 'Duration') keys[f],
            ],
        ],
        [
          for (final a in PresetCatalog.cardioMachines) [a.name, ...a.fields],
        ],
      );
      expect(
        [
          for (final r in items('routines', 'routines'))
            [r['name'], ...r['exercises'] as List],
        ],
        [
          for (final r in PresetCatalog.routines) [r.name, ...r.exercises],
        ],
      );
    });
  });

  group('ticking (PRE-2)', () {
    test('ticking Routines ticks Gym basics, which is then locked', () {
      final t = PresetRules.toggle({}, routines);
      expect(t, {routines, gym});
      expect(PresetRules.isLocked(t, gym), isTrue);
      expect(PresetRules.toggle(t, gym), t);
      final off = PresetRules.toggle(t, routines);
      expect(off, {gym});
      expect(PresetRules.isLocked(off, gym), isFalse);
      expect(PresetRules.toggle(off, gym), isEmpty);
    });

    test('the default ticks are Gym basics, Cardio machines and Routines', () {
      expect(PresetRules.initial(const PresetInventory()), {
        gym,
        cardio,
        routines,
      });
    });

    test('a pack with nothing new starts unticked', () {
      final inv = inventory(
        exercises: PresetCatalog.namesOf(cardio),
        routines: PresetCatalog.namesOf(routines),
      );
      expect(PresetRules.initial(inv), {gym});
    });

    test('Gym basics with nothing new stays ticked for new routines', () {
      final inv = inventory(exercises: PresetCatalog.namesOf(gym));
      expect(PresetRules.count(gym, inv).fresh, 0);
      expect(PresetRules.initial(inv), {gym, cardio, routines});
    });
  });

  group('counts and plan (PRE-4, PRE-5, PRE-8, PRE-11)', () {
    test('first run: nothing exists, "Add 34 items" (PRE-10)', () {
      const inv = PresetInventory();
      final plan = PresetRules.plan(PresetRules.initial(inv), inv);
      expect(plan.items, 34);
      expect(plan.categories, hasLength(7));
      expect(plan.skipped, 0);
      expect(PresetRules.count(gym, inv).total, 24);
      expect(PresetRules.count(gym, inv).fresh, 24);
    });

    test('the Settings profile: 22 new, 2 exist, 6, 4 and 2 categories', () {
      final gymCount = PresetRules.count(gym, settingsProfile);
      expect((gymCount.total, gymCount.existing, gymCount.fresh), (24, 2, 22));
      expect(PresetRules.count(body, settingsProfile).fresh, 9);
      expect(PresetRules.count(cardio, settingsProfile).fresh, 6);
      expect(PresetRules.count(routines, settingsProfile).fresh, 4);
      final plan = PresetRules.plan({gym, cardio, routines}, settingsProfile);
      expect(plan.exercises, hasLength(22));
      expect(plan.activities, hasLength(6));
      expect(plan.routines, hasLength(4));
      expect(plan.categories, ['Shoulders', 'Triceps']);
      expect(plan.skipped, 2);
    });

    test('names match case-insensitively, across exercises and cardio', () {
      // A strength exercise named like a cardio preset blocks it (PRE-4).
      final inv = inventory(
        exercises: ['bench press', 'TREADMILL'],
        categories: ['chest'],
        routines: ['push'],
      );
      final plan = PresetRules.plan({gym, cardio, routines}, inv);
      expect(plan.exercises.map((e) => e.name), isNot(contains('Bench Press')));
      expect(plan.activities.map((a) => a.name), isNot(contains('Treadmill')));
      expect(plan.routines.map((r) => r.name), ['Pull', 'Legs', 'Full body']);
      expect(plan.categories, isNot(contains('Chest')));
      expect(plan.skipped, 3);
    });

    test('a category is created only when a new exercise needs it', () {
      final inv = inventory(
        exercises: ['Cable Crunch', 'Ab Machine'],
        categories: ['Chest'],
      );
      final plan = PresetRules.plan({gym}, inv);
      expect(plan.categories, [
        'Back',
        'Shoulders',
        'Biceps',
        'Triceps',
        'Legs',
      ]);
    });

    test('Bodyweight reuses the categories Gym basics creates', () {
      final plan = PresetRules.plan({gym, body}, const PresetInventory());
      expect(plan.exercises, hasLength(33));
      expect(plan.categories, hasLength(7));
    });

    test('Routines alone brings Gym basics (PRE-2)', () {
      final plan = PresetRules.plan({routines}, const PresetInventory());
      expect(plan.exercises, hasLength(24));
      expect(plan.routines, hasLength(4));
    });

    test('everything already there: the plan adds nothing (PRE-8)', () {
      final inv = inventory(
        exercises: [
          ...PresetCatalog.namesOf(gym),
          ...PresetCatalog.namesOf(body),
          ...PresetCatalog.namesOf(cardio),
        ],
        categories: [for (final e in PresetCatalog.gymBasics) e.category],
        routines: PresetCatalog.namesOf(routines),
      );
      final plan = PresetRules.plan(PresetPack.values.toSet(), inv);
      expect(plan.items, 0);
      expect(plan.categories, isEmpty);
      expect(plan.skipped, 43);
    });
  });
}
