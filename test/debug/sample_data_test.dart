import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/relative_time.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/records.dart';

import '../helpers/fake_clock.dart';
import '../helpers/test_db.dart';

/// The seeder must reproduce docs/WIREFRAME_SAMPLE_DATA.md, or screenshots
/// compare against the wrong data.
void main() {
  late TestRepos r;

  Future<void> seed(SampleProfile p) async {
    r = TestRepos.over(openTestDb(), FakeClock(sampleNow));
    await seedSampleProfile(r.db, p);
  }

  test('base: today is 3 exercises, 15 sets, 140 reps, 9,304 lb', () async {
    await seed(SampleProfile.base);
    final workout = await r.entries.watchLatestWorkout().first;
    final totals = workoutTotals(workout);
    expect(totals.exercises, 3);
    expect(totals.sets, 15);
    expect(totals.reps, 140);
    expect(
      NumberFormatter('en').total(totals.volumeKg, WeightUnit.lb),
      '9,304',
    );
    expect(
      [for (final e in workout) e.exercise.name],
      ['Landmine 180', 'Kettlebell Halo', 'Ab Machine'],
    );
  });

  test('base: Exercises list order, meta and top sets (wireframe 3)', () async {
    await seed(SampleProfile.base);
    final list = await r.exercises.watchSummaries().first;
    final today = LocalDate(2026, 10, 12);
    final f = NumberFormatter('en');
    final rows = [
      for (final s in list.take(6))
        (
          s.exercise.name,
          '${s.category!.name} · '
              '${formatRelativeAge(relativeAge(s.lastCompleted!.localDate, today))}',
          f.topSet(s.topSet!, WeightUnit.lb, useWeight: s.exercise.useWeight),
        ),
    ];
    expect(rows, [
      ('Landmine 180', 'Abs · today', '8 × 11 lb'),
      ('Kettlebell Halo', 'Shoulders · today', '8 × 18 lb'),
      ('Ab Machine', 'Abs · today', '12 × 125 lb'),
      ('Biceps Cable Curl', 'Biceps · 1 month ago', '10 × 40 lb'),
      ('Bench Press', 'Chest · 10 months ago', '8 × 88 lb'),
      ('Batwing Row', 'Back · 3 years ago', '10 × 60 lb'),
    ]);
  });

  test('base: category counts, hidden exercises and the draft', () async {
    await seed(SampleProfile.base);
    final counts = {
      for (final c in await r.categories.watchVisibleWithCounts().first)
        c.category.name: c.exerciseCount,
    };
    expect(counts, {
      'Abs': 4,
      'Back': 6,
      'Biceps': 3,
      'Chest': 5,
      'Forearm': 2,
      'Legs': 4,
      'Shoulders': 3,
      'Triceps': 2,
    });
    // Sprint 3: no hidden category in `base` (Forearm is shown).
    final all = await r.categories.watchAllWithCounts().first;
    expect(all.where((c) => c.category.hidden), isEmpty);
    final hiddenEx = await r.exercises.watchHiddenSummaries().first;
    expect(
      [for (final s in hiddenEx) s.exercise.name],
      ['Decline Pushup', 'Triceps Arm Extension'],
    );
    expect(hiddenEx.first.lastCompleted!.localDate, LocalDate(2023, 3, 14));

    final draft = (await r.entries.watchDrafts().first).single;
    expect(draft.exercise.name, 'Bench Press');
    expect(draft.sets, hasLength(3));
    expect(draft.entry.performedAt.localDate, LocalDate(2026, 10, 11));
  });

  test('logChanged: the draft was created now but done on 10 Oct 09:00 '
      '(screens 41, 42)', () async {
    await seed(SampleProfile.logChanged);
    final draft = (await r.entries.watchDrafts().first).single;
    expect(draft.exercise.name, 'Bench Press');
    final w = draft.entry.performedAt.wallClock;
    expect((w.day, w.month, w.hour, w.minute), (10, 10, 9, 0));
    expect(
      draft.entry.createdAtMillis,
      const BerlinZone().fromWallClock(DateTime(2026, 10, 12, 17)).utcMillis,
    );
  });

  test('base: today belongs to the Core day completion; plainHome has '
      'none (screens 1, 10, 53)', () async {
    Future<String?> todays() async {
      final workout = await r.entries.watchLatestWorkout().first;
      final last = workout
          .map((e) => e.entry.finishedAtMillis!)
          .reduce((a, b) => a > b ? a : b);
      return (await r.completions.latestContaining(last))?.routineName;
    }

    await seed(SampleProfile.base);
    expect(await todays(), 'Core day');
    final onDay = await r.completions
        .watchForLocalDates(LocalDate(2026, 10, 12), LocalDate(2026, 10, 12))
        .first;
    expect(
      [for (final c in onDay) (c.routineName, c.routineId)],
      [('Core day', null)],
    );
    await seed(SampleProfile.plainHome);
    expect(await todays(), isNull);
  });

  test('routineFresh: Push day running, nothing done or in progress '
      '(screen 43)', () async {
    await seed(SampleProfile.routineFresh);
    final run = (await r.runs.active())!;
    expect(run.routineName, 'Push day');
    expect(run.done, isEmpty);
    expect(run.draftSets, isEmpty);
    expect(await r.entries.watchDrafts().first, isEmpty);
  });

  test('the rated routine (sprint 9 appendix 1): 3 exercises, 15 sets, 181 '
      'reps, 4,370 kg in 42 minutes; only the last set is a record', () async {
    final today = LocalDate(2026, 10, 12);
    for (final (profile, rating, note) in [
      (SampleProfile.coreRated, 4, coreDayNote),
      (SampleProfile.coreNoteOnly, null, coreDayNote),
      (SampleProfile.coreUnrated, null, null),
    ]) {
      await seed(profile);
      final run =
          (await r.completions.watchForLocalDates(today, today).first).single;
      expect(
        (run.routineName, run.rating, run.note),
        ('Core day', rating, note),
      );
      expect((run.finishedAt.utcMillis - run.startedAtMillis) ~/ 60000, 42);
      final sessions = await r.entries.watchFinishedOfCompletion(run.id).first;
      expect(
        [for (final e in sessions) e.exercise.name],
        ['Landmine 180', 'Kettlebell Halo', 'Ab Machine'],
      );
      final totals = workoutTotals(sessions);
      expect((totals.exercises, totals.sets, totals.reps), (3, 15, 181));
      expect(
        NumberFormatter('en').total(totals.volumeKg, WeightUnit.kg),
        '4,370',
      );
      final records = {
        for (final e in sessions)
          ...RecordRules.of(
            e.exercise,
            await r.entries.finishedForExercise(e.exercise.id),
          ).holderSetIds,
      };
      expect(
        [
          for (final e in sessions)
            for (final s in e.sets)
              if (records.contains(s.id)) (e.exercise.name, s.position),
        ],
        [('Landmine 180', 5)],
      );
      // The older run has no link (RATE-12).
      final old = await r.completions
          .watchForLocalDates(LocalDate(2026, 10, 5), LocalDate(2026, 10, 5))
          .first;
      expect((old.single.runId, old.single.rating), (null, null));
    }
  });

  test('graph profile adds five Bench Press entries in range', () async {
    await seed(SampleProfile.graph);
    final bench = (await r.exercises.watchSummaries().first).firstWhere(
      (s) => s.exercise.name == 'Bench Press',
    );
    final entries = await r.entries
        .watchFinishedForExercise(
          bench.exercise.id,
          from: LocalDate(2026, 7, 14),
          to: LocalDate(2026, 10, 12),
        )
        .first;
    expect(entries, hasLength(5));
  });

  test('empty profile has settings only', () async {
    await seed(SampleProfile.empty);
    expect(await r.exercises.watchSummaries().first, isEmpty);
    expect((await r.settings.load()).weightUnit, WeightUnit.lb);
  });

  test('Berlin zone uses CET in winter and CEST in summer', () {
    const zone = BerlinZone();
    expect(zone.fromWallClock(DateTime(2026, 2, 24, 19, 6)).offsetMinutes, 60);
    expect(
      zone.fromWallClock(DateTime(2026, 10, 12, 9, 56)).offsetMinutes,
      120,
    );
    expect(zone.fromWallClock(DateTime(2026, 10, 26, 9)).offsetMinutes, 60);
  });
}
