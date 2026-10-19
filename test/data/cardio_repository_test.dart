import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/test_db.dart';

/// Phase T8: the Cardio area's queries and cardio inside a routine run
/// (CARDIO-2, CARDIO-7, CARDIO-12, CARDIO-13).
void main() {
  late TestRepos r;

  setUp(() => r = TestRepos(now: DateTime.utc(2026, 10, 12, 15)));
  tearDown(() => r.db.close());

  Future<Exercise> activity(
    String name, [
    List<CardioFieldSpec> fields = const [],
  ]) => r.exercises.create(
    name: name,
    type: ExerciseType.cardio,
    cardioFields: fields,
  );

  Future<String> session(
    Exercise x,
    ZonedInstant when,
    int seconds, {
    bool finish = true,
  }) async {
    final d = await r.entries.saveCardioDraft(
      exerciseId: x.id,
      data: CardioData(durationSeconds: seconds),
      performedAt: when,
    );
    if (finish) await r.entries.finishDraft(d.entry.id);
    return d.entry.id;
  }

  group('watchCardioSummaries (CARDIO-2)', () {
    test('activities only, newest session first, never-logged by name, '
        'with the last finished duration', () async {
      final stairs = await activity('Stairmaster', [
        const CardioFieldSpec.preset(CardioPreset.level),
      ]);
      final tread = await activity('Treadmill');
      await activity('Rowing machine');
      await activity('Bike');
      await r.exercises.create(name: 'Bench Press');
      await session(stairs, at(2026, 10, 7, 7), 1800);
      await session(stairs, at(2026, 10, 11, 16), 1500);
      await session(tread, at(2026, 10, 3, 7), 2400);
      // A newer draft never counts as the last session (DRAFT-3).
      await session(tread, at(2026, 10, 12, 7), 60, finish: false);

      final list = await r.exercises.watchCardioSummaries(hidden: false).first;
      expect(
        [for (final s in list) s.exercise.name],
        ['Stairmaster', 'Treadmill', 'Bike', 'Rowing machine'],
      );
      expect(
        [for (final s in list) s.lastDurationSeconds],
        [1500, 2400, null, null],
      );
      expect(list.first.lastCompleted, at(2026, 10, 11, 16));
      expect(list.every((s) => s.category == null && s.topSet == null), true);
      // And the Exercises list never shows them (CARDIO-1).
      final exercises = await r.exercises.watchSummaries().first;
      expect([for (final s in exercises) s.exercise.name], ['Bench Press']);
    });

    test('hidden activities are listed apart, alphabetically', () async {
      final b = await activity('Bike');
      final a = await activity('Arc trainer');
      await activity('Treadmill');
      await r.exercises.setHidden(b.id, hidden: true);
      await r.exercises.setHidden(a.id, hidden: true);
      final hidden = await r.exercises.watchCardioSummaries(hidden: true).first;
      expect(
        [for (final s in hidden) s.exercise.name],
        ['Arc trainer', 'Bike'],
      );
      final shown = await r.exercises.watchCardioSummaries(hidden: false).first;
      expect([for (final s in shown) s.exercise.name], ['Treadmill']);
    });

    test('live: a finished session updates the list', () async {
      final x = await activity('Treadmill');
      final stream = r.exercises.watchCardioSummaries(hidden: false);
      final seen = <int?>[];
      final sub = stream.listen((l) => seen.add(l.single.lastDurationSeconds));
      await pumpEventQueue();
      await session(x, at(2026, 10, 12, 7), 900);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, isNull);
      expect(seen.last, 900);
    });
  });

  test('names are unique across exercises and cardio (CARDIO-13)', () async {
    await r.exercises.create(name: 'Rower');
    expect(() => activity('rower'), throwsA(isA<DuplicateNameException>()));
    final bike = await activity('Bike');
    await r.exercises.setHidden(bike.id, hidden: true);
    expect(
      () => r.exercises.create(name: 'BIKE'),
      throwsA(
        isA<DuplicateNameException>().having(
          (e) => e.clashesWithHidden,
          'hidden',
          true,
        ),
      ),
    );
  });

  test('an expired cardio draft is purged with its values (DRAFT-4)', () async {
    final x = await activity('Stairmaster', [
      const CardioFieldSpec.preset(CardioPreset.level),
    ]);
    final level = (await r.cardioFields.fields(x.id)).single;
    await r.entries.saveCardioDraft(
      exerciseId: x.id,
      data: CardioData(durationSeconds: 60, values: {level.id: 5}),
      performedAt: at(2026, 10, 12, 15),
    );
    r.clock.advance(const Duration(days: 4));
    expect(await r.entries.purgeExpiredDrafts(retentionDays: 3), 1);
    expect(await r.entries.draftFor(x.id), isNull);
    expect(await r.db.select(r.db.cardioValues).get(), isEmpty);
  });

  group('cardio in a routine run (CARDIO-12, ROUT-17)', () {
    late Exercise bench;
    late Exercise stairs;
    late Routine routine;
    final start = at(2026, 10, 12, 15);

    setUp(() async {
      bench = await r.exercises.create(name: 'Bench Press');
      stairs = await activity('Stairmaster');
      routine = await r.routines.create(
        name: 'Mixed',
        exerciseIds: [bench.id, stairs.id],
      );
      await r.runs.start(routine.id, at: start);
    });

    test('a cardio draft is in progress: no Discard', () async {
      await session(stairs, start, 300, finish: false);
      final a = (await r.runs.active())!;
      expect(a.draftDurations, {stairs.id: 300});
      expect(a.draftSets, isEmpty);
      expect(await r.runs.discard(), isFalse);
      expect(await r.runs.active(), isNotNull);
    });

    test('a finished cardio session is done with its duration', () async {
      r.clock.advance(const Duration(minutes: 30));
      await session(stairs, start, 1500);
      final a = (await r.runs.active())!;
      expect(a.done, {stairs.id});
      expect(a.doneDurations, {stairs.id: 1500});
      expect(a.doneSets, isEmpty);
      // Finishing records a completion like any done exercise (ROUT-16).
      final c = await r.runs.finish(at: at(2026, 10, 12, 16));
      expect(c?.routineName, 'Mixed');
    });
  });
}
