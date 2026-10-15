import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/exercise_rules.dart';

import '../helpers/test_db.dart';

/// Schema v2 repositories (phase S4): per-exercise settings, cardio
/// intervals in entry details, routines.
void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  final badSettings = throwsA(isA<InvalidExerciseSettingsException>());

  group('exercise settings (EX-14, UNIT-10, CARD-2)', () {
    test('a new exercise follows Settings (all null)', () async {
      final x = await r.exercises.create(name: 'Bench');
      final read = (await r.exercises.byId(x.id))!;
      expect(read.restSeconds, isNull);
      expect(read.weightUnit, isNull);
      expect(read.cardioMetrics, isNull);
    });

    test('rest time and unit are stored and can go back to null', () async {
      final x = await r.exercises.create(
        name: 'Bench',
        restSeconds: 120,
        weightUnit: WeightUnit.lb,
      );
      expect((await r.exercises.byId(x.id))!.restSeconds, 120);
      await r.exercises.setRestSeconds(x.id, 90);
      await r.exercises.setWeightUnit(x.id, WeightUnit.kg);
      var read = (await r.exercises.byId(x.id))!;
      expect((read.restSeconds, read.weightUnit), (90, WeightUnit.kg));
      await r.exercises.setRestSeconds(x.id, null);
      await r.exercises.setWeightUnit(x.id, null);
      read = (await r.exercises.byId(x.id))!;
      expect((read.restSeconds, read.weightUnit), (null, null));
    });

    test('rules: rest-time range, nothing strength-only on cardio', () async {
      final bench = await r.exercises.create(name: 'Bench');
      await expectLater(r.exercises.setRestSeconds(bench.id, 5), badSettings);
      await expectLater(
        r.exercises.setCardioMetrics(bench.id, const [CardioMetric.level]),
        badSettings,
      );
      final stairs = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
      );
      await expectLater(r.exercises.setRestSeconds(stairs.id, 60), badSettings);
      await expectLater(
        r.exercises.setWeightUnit(stairs.id, WeightUnit.lb),
        badSettings,
      );
    });

    test('cardio metrics are kept in catalog order', () async {
      final x = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
        cardioMetrics: const [CardioMetric.calories, CardioMetric.level],
      );
      expect((await r.exercises.byId(x.id))!.cardioMetrics, [
        CardioMetric.level,
        CardioMetric.calories,
      ]);
      await r.exercises.setCardioMetrics(x.id, const [CardioMetric.heart]);
      expect((await r.exercises.byId(x.id))!.cardioMetrics, [
        CardioMetric.heart,
      ]);
      final plain = await r.exercises.create(
        name: 'Rower',
        type: ExerciseType.cardio,
      );
      expect((await r.exercises.byId(plain.id))!.cardioMetrics, isEmpty);
    });

    test('the type stays immutable for cardio too (EX-3)', () async {
      final x = await r.exercises.create(
        name: 'Rower',
        type: ExerciseType.cardio,
      );
      await expectLater(
        r.db.customStatement(
          "UPDATE exercises SET type = 'repsWeight' WHERE id = '${x.id}'",
        ),
        throwsA(anything),
      );
    });
  });

  group('cardio intervals in entry details (CARD-3)', () {
    test('a cardio entry loads its intervals in order, and no sets', () async {
      final x = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
        cardioMetrics: const [CardioMetric.level, CardioMetric.calories],
      );
      await r.db
          .into(r.db.entries)
          .insert(
            EntriesCompanion.insert(
              id: 'e1',
              exerciseId: x.id,
              status: EntryStatus.finished,
              performedAt: at(2026, 10, 11, 16, 5, 120).utcMillis,
              utcOffsetMinutes: 120,
              createdAt: 0,
            ),
          );
      for (final (pos, seconds, level) in [(2, 300, 8.0), (1, 1200, 6.0)]) {
        await r.db
            .into(r.db.cardioIntervals)
            .insert(
              CardioIntervalsCompanion.insert(
                id: 'i$pos',
                entryId: 'e1',
                position: pos,
                durationSeconds: seconds,
                level: Value(level),
              ),
            );
      }
      final detail = (await r.entries.byId('e1'))!;
      expect(detail.sets, isEmpty);
      expect(
        [for (final i in detail.intervals) i.data.durationSeconds],
        [1200, 300],
      );
      expect(detail.intervals.first.data.level, 6);
      expect(detail.intervals.first.data.caloriesKcal, isNull);
    });
  });

  group('routines (ROUT-1, ROUT-3)', () {
    late Exercise a;
    late Exercise b;
    late Exercise c;

    setUp(() async {
      a = await r.exercises.create(name: 'Bench Press');
      b = await r.exercises.create(name: 'Incline Press');
      c = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
      );
    });

    test('create keeps order; strength and cardio allowed', () async {
      final push = await r.routines.create(
        name: ' Push day ',
        exerciseIds: [b.id, a.id, c.id],
      );
      final read = (await r.routines.byId(push.id))!;
      expect(read.name, 'Push day');
      expect(read.exerciseIds, [b.id, a.id, c.id]);
      expect(await r.routines.watchAll().first, hasLength(1));
    });

    test('names: 1 to 40 characters, unique case-insensitively', () async {
      await r.routines.create(name: 'Push day', exerciseIds: [a.id]);
      await expectLater(
        r.routines.create(name: 'PUSH DAY', exerciseIds: [a.id]),
        throwsA(isA<DuplicateNameException>()),
      );
      await expectLater(
        r.routines.create(name: '', exerciseIds: [a.id]),
        throwsA(isA<InvalidNameException>()),
      );
      await expectLater(
        r.routines.create(name: 'x' * 41, exerciseIds: [a.id]),
        throwsA(isA<InvalidNameException>()),
      );
    });

    test('at least one exercise, each once, all existing', () async {
      await expectLater(
        r.routines.create(name: 'Empty', exerciseIds: const []),
        throwsA(isA<InvalidRoutineException>()),
      );
      await expectLater(
        r.routines.create(name: 'Twice', exerciseIds: [a.id, a.id]),
        throwsA(isA<InvalidRoutineException>()),
      );
      await expectLater(
        r.routines.create(name: 'Ghost', exerciseIds: [a.id, 'nope']),
        throwsA(isA<NotFoundException>()),
      );
    });

    test(
      'update renames and reorders; delete leaves exercises alone',
      () async {
        final push = await r.routines.create(
          name: 'Push day',
          exerciseIds: [a.id, b.id],
        );
        await r.routines.update(push.id, name: 'push day', exerciseIds: [b.id]);
        final read = (await r.routines.byId(push.id))!;
        expect(read.name, 'push day');
        expect(read.exerciseIds, [b.id]);
        await r.routines.delete(push.id);
        expect(await r.routines.byId(push.id), isNull);
        expect(await r.exercises.byId(a.id), isNotNull);
        final items = await r.db.select(r.db.routineItems).get();
        expect(items, isEmpty);
      },
    );
  });
}
