import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/names.dart';

import '../helpers/test_db.dart';

void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  Matcher duplicate({required bool hidden}) => throwsA(
    isA<DuplicateNameException>().having(
      (e) => e.clashesWithHidden,
      'clashesWithHidden',
      hidden,
    ),
  );

  group('categories (EX-10, EX-11, EX-13)', () {
    test('create trims and lists alphabetically', () async {
      await r.categories.create('  Legs ');
      await r.categories.create('abs');
      await r.categories.create('Chest');
      final names = [
        for (final c in await r.categories.watchVisible().first) c.name,
      ];
      expect(names, ['abs', 'Chest', 'Legs']);
    });

    test('names are unique case-insensitively, including hidden', () async {
      final legs = await r.categories.create('Legs');
      await expectLater(r.categories.create('LEGS'), duplicate(hidden: false));
      await r.categories.setHidden(legs.id, hidden: true);
      await expectLater(r.categories.create('legs '), duplicate(hidden: true));
    });

    test('rename: own name in another case is fine, a clash is not', () async {
      final legs = await r.categories.create('Legs');
      await r.categories.create('Back');
      await r.categories.rename(legs.id, 'LEGS');
      expect((await r.categories.byId(legs.id))!.name, 'LEGS');
      await expectLater(
        r.categories.rename(legs.id, 'back'),
        duplicate(hidden: false),
      );
    });

    Matcher reserved() => throwsA(
      isA<InvalidNameException>().having(
        (e) => e.error,
        'error',
        NameError.reserved,
      ),
    );

    test('no category may be created or renamed "Cardio" (FIX-30d)', () async {
      await expectLater(r.categories.create('Cardio'), reserved());
      await expectLater(r.categories.create(' CARDIO '), reserved());
      final legs = await r.categories.create('Legs');
      await expectLater(r.categories.rename(legs.id, 'cardio'), reserved());
      expect((await r.categories.byId(legs.id))!.name, 'Legs');
      // Names that only contain the word are fine.
      await r.categories.create('Cardio day');
    });

    test('a category already named Cardio keeps its name (Q37)', () async {
      // Created before sprint 4, when the name was allowed.
      await r.db
          .into(r.db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'old',
              name: 'Cardio',
              nameKey: 'cardio',
              createdAt: 0,
            ),
          );
      await r.categories.rename('old', 'Cardio');
      await r.categories.rename('old', 'CARDIO');
      expect((await r.categories.byId('old'))!.name, 'CARDIO');
      await r.categories.rename('old', 'Running');
      // Once renamed, the name is not available again.
      await expectLater(r.categories.rename('old', 'Cardio'), reserved());
    });

    test('rename to the name of a hidden category clashes (EX-10)', () async {
      final legs = await r.categories.create('Legs');
      final forearm = await r.categories.create('Forearm');
      await r.categories.setHidden(forearm.id, hidden: true);
      await expectLater(
        r.categories.rename(legs.id, 'FOREARM'),
        duplicate(hidden: true),
      );
      expect((await r.categories.byId(legs.id))!.name, 'Legs');
    });

    test('invalid names', () async {
      await expectLater(
        r.categories.create('  '),
        throwsA(isA<InvalidNameException>()),
      );
      await expectLater(
        r.categories.create('x' * (NameRules.categoryMaxLength + 1)),
        throwsA(isA<InvalidNameException>()),
      );
    });

    test('hide and restore move a category between lists', () async {
      final c = await r.categories.create('Abs');
      await r.categories.setHidden(c.id, hidden: true);
      expect(await r.categories.watchVisible().first, isEmpty);
      expect((await r.categories.watchHidden().first).single.id, c.id);
      await r.categories.setHidden(c.id, hidden: false);
      expect((await r.categories.watchVisible().first).single.id, c.id);
    });

    test('counts only visible exercises', () async {
      final chest = await r.categories.create('Chest');
      await r.categories.create('Empty');
      await r.exercises.create(name: 'Bench', categoryId: chest.id);
      final fly = await r.exercises.create(name: 'Fly', categoryId: chest.id);
      await r.exercises.create(name: 'Dips', categoryId: chest.id);
      await r.exercises.setHidden(fly.id, hidden: true);
      final counts = {
        for (final c in await r.categories.watchVisibleWithCounts().first)
          c.category.name: c.exerciseCount,
      };
      expect(counts, {'Chest': 2, 'Empty': 0});
    });

    test(
      'hidden category: exercises show without it; restore re-links',
      () async {
        final chest = await r.categories.create('Chest');
        final bench = await r.exercises.create(
          name: 'Bench',
          categoryId: chest.id,
        );
        await r.categories.setHidden(chest.id, hidden: true);

        var summary = (await r.exercises.watchSummaries().first).single;
        expect(summary.category, isNull);
        // The link is kept (EX-11).
        expect((await r.exercises.byId(bench.id))!.categoryId, chest.id);

        await r.categories.setHidden(chest.id, hidden: false);
        summary = (await r.exercises.watchSummaries().first).single;
        expect(summary.category?.id, chest.id);
      },
    );
  });

  group('exercises (EX-1..EX-8)', () {
    test('create with defaults', () async {
      final x = await r.exercises.create(name: ' Bench Press ');
      expect(x.name, 'Bench Press');
      expect(x.type, ExerciseType.repsWeight);
      expect(x.categoryId, isNull);
      expect(x.hidden, isFalse);
      expect(x.createdAtMillis, r.clock.now().millisecondsSinceEpoch);
    });

    test('unique across hidden ones, with the hidden flag (EX-2)', () async {
      final x = await r.exercises.create(name: 'Bench Press');
      await expectLater(
        r.exercises.create(name: 'bench press'),
        duplicate(hidden: false),
      );
      await r.exercises.setHidden(x.id, hidden: true);
      await expectLater(
        r.exercises.create(name: 'BENCH PRESS'),
        duplicate(hidden: true),
      );
    });

    test('name length limit', () async {
      await r.exercises.create(name: 'x' * NameRules.exerciseMaxLength);
      await expectLater(
        r.exercises.create(name: 'y' * (NameRules.exerciseMaxLength + 1)),
        throwsA(isA<InvalidNameException>()),
      );
    });

    test('unknown category is rejected', () async {
      await expectLater(
        r.exercises.create(name: 'X', categoryId: 'nope'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('update renames and re-categorises; type never changes', () async {
      final legs = await r.categories.create('Legs');
      final x = await r.exercises.create(
        name: 'Squat',
        type: ExerciseType.repsOnly,
      );
      await r.exercises.update(x.id, name: 'Air Squat', categoryId: legs.id);
      final updated = (await r.exercises.byId(x.id))!;
      expect(updated.name, 'Air Squat');
      expect(updated.categoryId, legs.id);
      expect(updated.type, ExerciseType.repsOnly);
      await r.exercises.update(x.id, name: 'Air Squat', categoryId: null);
      expect((await r.exercises.byId(x.id))!.categoryId, isNull);
    });

    test(
      'hidden exercises leave the list and come back (EX-5, EX-6)',
      () async {
        final x = await r.exercises.create(name: 'Bench');
        await r.exercises.setHidden(x.id, hidden: true);
        expect(await r.exercises.watchSummaries().first, isEmpty);
        expect((await r.exercises.watchHidden().first).single.id, x.id);
        await r.exercises.setHidden(x.id, hidden: false);
        expect(
          (await r.exercises.watchSummaries().first).single.exercise.id,
          x.id,
        );
      },
    );

    test('list order, last completed and top set (EX-8)', () async {
      final bench = await r.exercises.create(name: 'Bench');
      final curl = await r.exercises.create(name: 'curl');
      await r.exercises.create(name: 'Zercher'); // never logged
      await r.exercises.create(name: 'Abs roll'); // never logged
      final pushups = await r.exercises.create(
        name: 'Pushups',
        type: ExerciseType.repsOnly,
      );

      Future<void> log(String id, DateTime when, List<SetData> sets) async {
        final at0 = at(when.year, when.month, when.day, when.hour);
        for (final s in sets) {
          await r.entries.addDraftSet(exerciseId: id, set: s, performedAt: at0);
        }
        await r.entries.finishDraft((await r.entries.draftFor(id))!.entry.id);
      }

      // Older bench session has the heavier set; the latest one counts.
      await log(bench.id, DateTime(2026, 9, 1, 10), const [
        SetData(reps: 5, weightKg: 100),
      ]);
      await log(bench.id, DateTime(2026, 10, 10, 10), const [
        SetData(reps: 8, weightKg: 60),
        SetData(reps: 10, weightKg: 60),
        SetData(reps: 12, weightKg: 50),
      ]);
      await log(curl.id, DateTime(2026, 10, 11, 10), const [
        SetData(reps: 10, weightKg: 12),
      ]);
      await log(pushups.id, DateTime(2026, 10, 1, 10), const [
        SetData(reps: 20),
        SetData(reps: 25),
      ]);
      // A newer draft must not count (DRAFT-3).
      await r.entries.addDraftSet(
        exerciseId: bench.id,
        set: const SetData(reps: 1, weightKg: 200),
        performedAt: at(2026, 10, 12, 9),
      );

      final list = await r.exercises.watchSummaries().first;
      expect(
        [for (final s in list) s.exercise.name],
        ['curl', 'Bench', 'Pushups', 'Abs roll', 'Zercher'],
      );
      final b = list[1];
      expect(b.lastCompleted, at(2026, 10, 10, 10));
      expect(b.topSet, const SetData(reps: 10, weightKg: 60));
      expect(list[2].topSet, const SetData(reps: 25));
      expect(list[3].lastCompleted, isNull);
      expect(list[3].topSet, isNull);
    });

    test(
      'hidden summaries: only hidden, alphabetical, with last entry',
      () async {
        final chest = await r.categories.create('Chest');
        final zz = await r.exercises.create(
          name: 'Zz Hidden',
          categoryId: chest.id,
        );
        final aa = await r.exercises.create(name: 'aa hidden');
        await r.exercises.create(name: 'Visible');
        final when = at(2023, 3, 14, 18);
        await r.entries.addDraftSet(
          exerciseId: zz.id,
          set: const SetData(reps: 12, weightKg: 0),
          performedAt: when,
        );
        await r.entries.finishDraft(
          (await r.entries.draftFor(zz.id))!.entry.id,
        );
        await r.exercises.setHidden(zz.id, hidden: true);
        await r.exercises.setHidden(aa.id, hidden: true);

        final hidden = await r.exercises.watchHiddenSummaries().first;
        expect(
          [for (final s in hidden) s.exercise.name],
          ['aa hidden', 'Zz Hidden'],
        );
        expect(hidden[1].category?.name, 'Chest');
        expect(hidden[1].lastCompleted, when);
        expect(hidden[0].lastCompleted, isNull);
        // The visible list is unaffected.
        expect(
          [
            for (final s in await r.exercises.watchSummaries().first)
              s.exercise.name,
          ],
          ['Visible'],
        );
      },
    );

    test('all categories with counts of visible exercises (CAT-5)', () async {
      final forearm = await r.categories.create('Forearm');
      await r.exercises.create(name: 'Wrist Curl', categoryId: forearm.id);
      await r.exercises.create(name: 'Reverse Curl', categoryId: forearm.id);
      final gone = await r.exercises.create(
        name: 'Gone',
        categoryId: forearm.id,
      );
      await r.exercises.setHidden(gone.id, hidden: true);
      await r.categories.setHidden(forearm.id, hidden: true);
      final abs = await r.categories.create('abs');
      final all = await r.categories.watchAllWithCounts().first;
      // Alphabetical, hidden included, counting only visible exercises.
      expect(
        [for (final c in all) (c.category.name, c.category.hidden)],
        [('abs', false), ('Forearm', true)],
      );
      expect([for (final c in all) c.exerciseCount], [0, 2]);
      expect(
        [
          for (final c in await r.categories.watchVisibleWithCounts().first)
            c.category.id,
        ],
        [abs.id],
      );

      // CAT-5: showing it again re-links its exercises (EX-11).
      await r.categories.setHidden(forearm.id, hidden: false);
      final summaries = await r.exercises.watchSummaries().first;
      expect(
        {for (final s in summaries) s.exercise.name: s.category?.name},
        {'Reverse Curl': 'Forearm', 'Wrist Curl': 'Forearm'},
      );
    });

    test('summaries never list cardio activities (CARDIO-1)', () async {
      await r.exercises.create(name: 'Bench');
      await r.exercises.create(name: 'Rower', type: ExerciseType.cardio);
      final bike = await r.exercises.create(
        name: 'Bike',
        type: ExerciseType.cardio,
      );
      final dips = await r.exercises.create(name: 'Dips');
      await r.exercises.setHidden(bike.id, hidden: true);
      await r.exercises.setHidden(dips.id, hidden: true);
      expect(
        [
          for (final s in await r.exercises.watchSummaries().first)
            s.exercise.name,
        ],
        ['Bench'],
      );
      expect(
        [
          for (final s in await r.exercises.watchHiddenSummaries().first)
            s.exercise.name,
        ],
        ['Dips'],
      );
    });

    test('summaries stream re-emits after a change', () async {
      final stream = r.exercises.watchSummaries();
      final names = stream.map((l) => [for (final s in l) s.exercise.name]);
      final expectation = expectLater(
        names,
        emitsInOrder([
          <String>[],
          ['Bench'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await r.exercises.create(name: 'Bench');
      await expectation;
    });
  });

  group('Count and Use weight (TIME-1, TIME-2, TIME-4 (sprint 8))', () {
    test('Use weight defaults by type; a timed exercise starts without '
        'weight', () async {
      final a = await r.exercises.create(name: 'Bench');
      final b = await r.exercises.create(
        name: 'Dips',
        type: ExerciseType.repsOnly,
      );
      final c = await r.exercises.create(
        name: 'Plank',
        type: ExerciseType.timed,
      );
      expect([a.useWeight, b.useWeight, c.useWeight], [true, false, false]);
      expect(c.timeGoalSeconds, isNull);
    });

    test('Use weight changes freely; the type never does', () async {
      final x = await r.exercises.create(
        name: 'Dips',
        type: ExerciseType.repsOnly,
      );
      await r.exercises.setUseWeight(x.id, useWeight: true);
      final on = (await r.exercises.byId(x.id))!;
      expect((on.type, on.useWeight), (ExerciseType.repsOnly, true));
      await r.exercises.setUseWeight(x.id, useWeight: false);
      expect((await r.exercises.byId(x.id))!.useWeight, isFalse);
    });

    test('the time goal: 0 to 59:59, a timed exercise only', () async {
      final plank = await r.exercises.create(
        name: 'Plank',
        type: ExerciseType.timed,
        timeGoalSeconds: 60,
      );
      expect(plank.timeGoalSeconds, 60);
      await r.exercises.setTimeGoal(plank.id, 0);
      expect((await r.exercises.byId(plank.id))!.timeGoalSeconds, 0);
      await r.exercises.setTimeGoal(plank.id, 3599);
      expect((await r.exercises.byId(plank.id))!.timeGoalSeconds, 3599);
      await expectLater(
        r.exercises.setTimeGoal(plank.id, 3600),
        throwsA(anything),
      );
      final bench = await r.exercises.create(name: 'Bench');
      await expectLater(
        r.exercises.setTimeGoal(bench.id, 30),
        throwsA(anything),
      );
      await expectLater(
        r.exercises.create(
          name: 'Run',
          type: ExerciseType.cardio,
          useWeight: true,
        ),
        throwsA(anything),
      );
    });
  });
}
