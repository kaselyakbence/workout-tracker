import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/calendar_rules.dart';
import 'package:workoutlog/domain/home_summary.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/streaks.dart';

import '../helpers/test_db.dart';

/// N58 (FIX-58, HOME-1 to HOME-5 (sprint 8)): Home's "last workout" with a
/// session saved late from a draft. The data is the sprint 8 sample,
/// section 1 (`WIREFRAME_SAMPLE_DATA.md`): the Pull routine on Mon 30 Nov
/// 2026, Budapest winter time (UTC+1).
ZonedInstant local(int h, int m, {int day = 30, int month = 11}) =>
    at(2026, month, day, h - 1, m, 60);

DateTime utcOf(ZonedInstant z) =>
    DateTime.fromMillisecondsSinceEpoch(z.utcMillis, isUtc: true);

void main() {
  late TestRepos r;
  late List<Exercise> strength;
  late Exercise walk;
  late Routine pull;
  const set = SetData(reps: 10, weightKg: 20);

  setUp(() async {
    r = TestRepos(now: utcOf(local(13, 55)));
    strength = [
      for (final n in [
        'Pectoral Fly Deltoid',
        'Kettlebell Halo',
        'Biceps Cable Curl',
        'Low Row',
        'Scott Curler',
        'Lat Pulldown',
      ])
        await r.exercises.create(name: n),
    ];
    walk = await r.exercises.create(
      name: 'Incline walking',
      type: ExerciseType.cardio,
    );
    pull = await r.routines.create(
      name: 'Pull',
      exerciseIds: [for (final e in strength) e.id, walk.id],
    );
  });
  tearDown(() => r.db.close());

  /// The run from 14:00: six strength sessions 14:08 to 14:58, 4 sets each
  /// (24 sets), each finished 9 minutes after its first set.
  Future<void> strengthPart() async {
    await r.runs.start(pull.id, at: local(14, 0));
    for (var k = 0; k < 6; k++) {
      final when = local(14, 8 + 10 * k);
      r.clock.set(utcOf(when));
      late EntryDetail d;
      for (var s = 0; s < 4; s++) {
        d = await r.entries.addDraftSet(
          exerciseId: strength[k].id,
          set: set,
          performedAt: when,
        );
      }
      r.clock.set(utcOf(when).add(const Duration(minutes: 9)));
      await r.entries.finishDraft(d.entry.id);
    }
  }

  /// The Incline walking draft first written at [draftAt] (the Log stamps
  /// a cardio draft with "now" on its first write), saved at [savedAt].
  Future<void> cardio(ZonedInstant draftAt, ZonedInstant savedAt) async {
    r.clock.set(utcOf(draftAt));
    final d = await r.entries.saveCardioDraft(
      exerciseId: walk.id,
      data: const CardioData(durationSeconds: 1200),
      performedAt: draftAt,
    );
    r.clock.set(utcOf(savedAt));
    await r.entries.finishDraft(d.entry.id);
  }

  Future<List<EntryDetail>> home() => r.entries.watchLatestWorkout().first;

  Future<String?> routineLine(List<EntryDetail> workout) async =>
      (await r.completions.forWorkout(
        runIds: HomeSummary.runIds(workout),
        millis: HomeSummary.latestFinishedAt(workout)!,
      ))?.routineName;

  Future<List<RoutineCompletion>> completions() => r.completions
      .watchForLocalDates(LocalDate(2026, 11, 1), LocalDate(2026, 12, 31))
      .first;

  /// History (all): every finished session, newest first.
  Future<List<String>> historyOrder() async {
    final all = await r.entries
        .watchFinishedInRange(LocalDate(2026, 11, 1), LocalDate(2026, 12, 31))
        .first;
    return [for (final e in all) e.entry.id];
  }

  Future<void> expectWholePullWorkout() async {
    final workout = await home();
    expect(workout.length, 7);
    final summary = HomeSummary.from(workout, LocalDate(2026, 12, 1))!;
    expect(summary.totals.exercises, 7);
    expect(summary.totals.sets, 24);
    expect(await routineLine(workout), 'Pull');
    // HOME-2: in the same order as History.
    expect([for (final e in workout) e.entry.id], await historyOrder());

    // HOME-3: the Calendar's day agrees.
    final day = CalendarRules.daySummary(
      LocalDate(2026, 11, 30),
      workout,
      completions: await completions(),
    );
    expect(day.exerciseCount, 7);
    expect(day.setCount, 24);
    expect(day.routines, ['Pull']);

    // HOME-4: one workout for the streak and Statistics, not two.
    final spans = Workouts.spans(await r.statistics.finishedInstants());
    expect(spans, [
      (first: LocalDate(2026, 11, 30), last: LocalDate(2026, 11, 30)),
    ]);
  }

  group(
    'a session of a routine run saved late (HOME-1, HOME-2 (sprint 8))',
    () {
      test('the owner\'s case: Incline walking first written and saved at '
          '19:28 while the run was still going: Home shows 7 exercises and '
          '24 sets', () async {
        await strengthPart();
        await cardio(local(19, 28), local(19, 28));
        await r.runs.finish(at: local(19, 30));
        await expectWholePullWorkout();
      });

      test('the same, with the run ended by expiry instead', () async {
        await strengthPart();
        await cardio(local(19, 28), local(19, 28));
        expect(
          await r.runs.discardIfExpired(
            nowMillis: at(2026, 12, 1, 8, 0, 60).utcMillis,
          ),
          isTrue,
        );
        await expectWholePullWorkout();
      });

      test('a draft started in the run, the run finished, the draft saved '
          'two days later: one workout, one completion, no run reopened '
          '(HOME-4)', () async {
        await strengthPart();
        r.clock.set(utcOf(local(15, 0)));
        final d = await r.entries.saveCardioDraft(
          exerciseId: walk.id,
          data: const CardioData(durationSeconds: 1200),
          performedAt: local(15, 0),
        );
        r.clock.set(utcOf(local(15, 5)));
        await r.runs.finish(at: local(15, 5));
        expect(await r.runs.active(), isNull);

        r.clock.set(utcOf(local(10, 0, day: 2, month: 12)));
        await r.entries.finishDraft(d.entry.id);

        expect(await r.runs.active(), isNull);
        final done = await completions();
        expect(done, hasLength(1));
        expect(done.single.finishedAt, local(15, 5));
        await expectWholePullWorkout();
      });

      test('a session first written 9 hours after the others, in the same '
          'run: Home joins it through the run, not by time', () async {
        await strengthPart();
        await cardio(local(23, 50), local(23, 55));
        await r.runs.finish(at: local(23, 58));
        final workout = await home();
        expect(workout.length, 7);
        expect(await routineLine(workout), 'Pull');
      });
    },
  );

  group('entries with no routine work as before (HOME-5 (sprint 8))', () {
    test('three standalone sessions within 4 hours are one workout', () async {
      for (final (k, h, m) in [(0, 9, 0), (1, 9, 50), (2, 10, 40)]) {
        final when = local(h, m);
        r.clock.set(utcOf(when));
        final d = await r.entries.addDraftSet(
          exerciseId: strength[k].id,
          set: set,
          performedAt: when,
        );
        await r.entries.finishDraft(d.entry.id);
        expect(d.entry.runId, isNull);
      }
      final workout = await home();
      expect(workout.length, 3);
      expect(await routineLine(workout), isNull);
    });

    test('a session written after the run was finished is not linked: it '
        'splits off by time as before', () async {
      await strengthPart();
      r.clock.set(utcOf(local(15, 5)));
      await r.runs.finish(at: local(15, 5));
      await cardio(local(19, 28), local(19, 28));
      final workout = await home();
      expect([for (final e in workout) e.exercise.name], ['Incline walking']);
      expect(workout.single.entry.runId, isNull);
      expect(await routineLine(workout), isNull);
    });

    test('a back-dated save without a draft (Y1 question 7): 19:28 splits '
        'off, moved back to 15:10 it joins', () async {
      await strengthPart();
      r.clock.set(utcOf(local(15, 5)));
      await r.runs.finish(at: local(15, 5));
      final extra = await r.exercises.create(name: 'Face Pull');
      r.clock.set(utcOf(local(19, 28)));
      final late = await r.entries.addDraftSet(
        exerciseId: extra.id,
        set: set,
        performedAt: local(19, 28),
      );
      await r.entries.finishDraft(late.entry.id);
      expect((await home()).length, 1);
      await r.entries.updateFinished(
        late.entry.id,
        performedAt: local(15, 10),
        notes: null,
        sets: const [set],
      );
      expect((await home()).length, 7);
    });
  });

  test('the link is stored: sessions of the run and its completion carry '
      'the run id', () async {
    await strengthPart();
    final runId = (await r.runs.active())!.run.id;
    await cardio(local(19, 28), local(19, 28));
    await r.runs.finish(at: local(19, 30));
    final workout = await home();
    expect({for (final e in workout) e.entry.runId}, {runId});
    expect((await completions()).single.runId, runId);
  });
}
