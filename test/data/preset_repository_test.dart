import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/data/repositories/drift_preset_repository.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/presets.dart';
import 'package:workoutlog/domain/repositories.dart';

import '../helpers/test_db.dart';

const gym = PresetPack.gymBasics;
const body = PresetPack.bodyweight;
const cardio = PresetPack.cardioMachines;
const routines = PresetPack.routines;

/// A routine repository whose writes fail, to prove the rollback.
final class _FailingRoutines implements RoutineRepository {
  @override
  Future<Routine> create({
    required String name,
    required List<String> exerciseIds,
    Set<String> linkedNext = const {},
  }) => throw StateError('disk full');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  Future<({int exercises, int categories, int routines, int fields})>
  counts() async => (
    exercises: (await r.db.select(r.db.exercises).get()).length,
    categories: (await r.db.select(r.db.categories).get()).length,
    routines: (await r.db.select(r.db.routines).get()).length,
    fields: (await r.db.select(r.db.cardioFields).get()).length,
  );

  Future<Exercise> byName(String name) async {
    final row = await (r.db.select(
      r.db.exercises,
    )..where((e) => e.name.equals(name))).getSingle();
    return (await r.exercises.byId(row.id))!;
  }

  /// SAMPLE_DATA_SPRINT4 section 3 (screens 63, 64).
  Future<Exercise> settingsProfile() async {
    final ids = {
      for (final n in ['Chest', 'Back', 'Biceps', 'Legs', 'Abs'])
        n: (await r.categories.create(n)).id,
    };
    final bench = await r.exercises.create(
      name: 'Bench Press',
      categoryId: ids['Chest'],
    );
    await r.exercises.create(name: 'Back Squat', categoryId: ids['Legs']);
    return bench;
  }

  test(
    'the Settings profile: 22 + 6 + 4 added, 2 categories, 2 skipped',
    () async {
      final bench = await settingsProfile();
      final inventory = await r.presets.watchInventory().first;
      expect(PresetRules.count(gym, inventory).existing, 2);

      final plan = await r.presets.load({gym, cardio, routines});
      expect(
        (
          plan.exercises.length,
          plan.activities.length,
          plan.routines.length,
          plan.skipped,
        ),
        (22, 6, 4, 2),
      );
      expect(plan.categories, ['Shoulders', 'Triceps']);
      expect(await counts(), (
        exercises: 30,
        categories: 7,
        routines: 4,
        // Treadmill and Rowing machine 3, the other four 2 (PRE-6).
        fields: 3 + 3 + 2 + 2 + 2 + 2,
      ));
      // Push and Full body point at the Bench Press that existed (PRE-4).
      final all = await r.routines.watchAll().first;
      final push = all.singleWhere((x) => x.name == 'Push');
      expect(push.exerciseIds.first, bench.id);
      expect(
        all.singleWhere((x) => x.name == 'Full body').exerciseIds[1],
        bench.id,
      );
      // New exercises are Reps & weight in their category (PRE-5, Q38).
      final press = await byName('Overhead Press');
      expect(press.type, ExerciseType.repsWeight);
      expect((await r.categories.byId(press.categoryId!))!.name, 'Shoulders');
    },
  );

  test(
    'cardio activities get their preset fields, no category (PRE-6)',
    () async {
      await r.presets.load({cardio});
      final treadmill = await byName('Treadmill');
      expect(treadmill.type, ExerciseType.cardio);
      expect(treadmill.categoryId, isNull);
      final fields = await r.cardioFields.fields(treadmill.id);
      expect(
        [for (final f in fields) f.preset],
        [CardioPreset.distance, CardioPreset.speed, CardioPreset.incline],
      );
      expect(fields.every((f) => !f.hidden), isTrue);
    },
  );

  test(
    'names match case-insensitively, hidden items included (PRE-4, PRE-5)',
    () async {
      final chest = await r.categories.create('chest');
      final bench = await r.exercises.create(
        name: 'bench press',
        categoryId: chest.id,
      );
      await r.exercises.setHidden(bench.id, hidden: true);
      await r.routines.create(name: 'PUSH', exerciseIds: [bench.id]);

      final plan = await r.presets.load({routines});
      expect(plan.skipped, 2);
      expect(plan.categories, isNot(contains('Chest')));
      final cablefly = await byName('Cable Fly');
      expect(cablefly.categoryId, chest.id);
      final legs = (await r.routines.watchAll().first).singleWhere(
        (x) => x.name == 'Full body',
      );
      expect(legs.exerciseIds[1], bench.id);
      expect(
        (await r.db.select(r.db.routines).get()).map((x) => x.name),
        containsAll(['PUSH', 'Pull', 'Legs', 'Full body']),
      );
    },
  );

  test('Bodyweight is 7 Reps only exercises plus Plank and Dead Hang, Time '
      'only (PRE-14, PRE-15, PRE-18)', () async {
    final plan = await r.presets.load({body});
    expect(
      [for (final e in plan.exercises) e.name],
      [
        'Push-Up',
        'Pull-Up',
        'Chin-Up',
        'Dip',
        'Bodyweight Squat',
        'Lunge',
        'Sit-Up',
        'Plank',
        'Dead Hang',
      ],
    );
    for (final e in plan.exercises.take(7)) {
      final x = await byName(e.name);
      expect(x.type, ExerciseType.repsOnly, reason: e.name);
      expect(x.useWeight, isFalse, reason: e.name);
    }
    final plank = await byName('Plank');
    final hang = await byName('Dead Hang');
    expect((plank.type, plank.useWeight), (ExerciseType.timed, false));
    expect((hang.type, hang.useWeight), (ExerciseType.timed, false));
    expect((plank.timeGoalSeconds, hang.timeGoalSeconds), (60, 30));
    expect(await counts(), (
      exercises: 9,
      categories: 6,
      routines: 0,
      fields: 0,
    ));
  });

  test('loading Bodyweight again on the old 7 adds only Plank and Dead '
      'Hang (PRE-19)', () async {
    // The sprint 5 to 7 pack: 7 Reps only exercises.
    for (final e in PresetCatalog.bodyweight.take(7)) {
      await r.exercises.create(name: e.name, type: e.type);
    }
    final before = {
      for (final x in await r.db.select(r.db.exercises).get()) x.id: x,
    };
    final plan = await r.presets.load({body});
    expect([for (final e in plan.exercises) e.name], ['Plank', 'Dead Hang']);
    expect(plan.skipped, 7);
    for (final x in await r.db.select(r.db.exercises).get()) {
      if (before[x.id] case final old?) expect(x, old, reason: x.name);
    }
  });

  test("a user's own Plank (Reps) is kept and the preset skipped "
      '(PRE-19)', () async {
    final own = await r.exercises.create(
      name: 'plank',
      type: ExerciseType.repsOnly,
    );
    final plan = await r.presets.load({body});
    expect(plan.exercises.map((e) => e.name), isNot(contains('Plank')));
    expect(plan.skipped, 1);
    final kept = (await r.exercises.byId(own.id))!;
    expect((kept.name, kept.type), ('plank', ExerciseType.repsOnly));
  });

  test('an old Bodyweight pack keeps Plank and its types (PRE-16)', () async {
    // Loaded by sprint 4: Reps & weight, with Plank.
    final pushUp = await r.exercises.create(name: 'Push-Up');
    await r.exercises.create(name: 'Plank');
    final plan = await r.presets.load({body});
    expect(plan.exercises, hasLength(7));
    expect(plan.skipped, 2);
    expect((await r.exercises.byId(pushUp.id))!.type, ExerciseType.repsWeight);
    expect((await byName('Plank')).hidden, isFalse);
  });

  test('loading twice adds nothing (PRE-8)', () async {
    await r.presets.load(PresetPack.values.toSet());
    final before = await counts();
    expect(before.exercises, 39);
    final again = await r.presets.load(PresetPack.values.toSet());
    expect(again.items, 0);
    expect(again.categories, isEmpty);
    expect(again.skipped, 43);
    expect(await counts(), before);
  });

  test('a failure rolls everything back', () async {
    await settingsProfile();
    final before = await counts();
    final failing = DriftPresetRepository(
      r.db,
      r.categories,
      r.exercises,
      _FailingRoutines(),
    );
    await expectLater(
      failing.load({gym, cardio, routines}),
      throwsA(isA<StateError>()),
    );
    expect(await counts(), before);
  });

  test('loaded items are ordinary: hide, rename, delete (PRE-3)', () async {
    await r.presets.load({gym, body, routines});
    final situp = await byName('Sit-Up');
    await r.exercises.setHidden(situp.id, hidden: true);
    expect((await r.exercises.byId(situp.id))!.hidden, isTrue);
    final dip = await byName('Dip');
    await r.exercises.update(dip.id, name: 'Weighted Dip', categoryId: null);
    expect((await r.exercises.byId(dip.id))!.name, 'Weighted Dip');
    final push = (await r.routines.watchAll().first).first;
    await r.routines.delete(push.id);
    expect(await r.routines.byId(push.id), isNull);
    // Loading again brings back only what was renamed or deleted.
    final again = await r.presets.load({gym, body, routines});
    expect([for (final e in again.exercises) e.name], ['Dip']);
    expect([for (final x in again.routines) x.name], [push.name]);
  });

  test('the inventory stream follows writes', () async {
    final emissions = <int>[];
    final sub = r.presets.watchInventory().listen(
      (i) => emissions.add(i.exerciseIds.length),
    );
    addTearDown(sub.cancel);
    await pumpEventQueue();
    await r.presets.load({body});
    await pumpEventQueue();
    expect(emissions.first, 0);
    expect(emissions.last, 9);
  });
}
