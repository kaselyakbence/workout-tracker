import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/debug/perf_seed.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/graph_series.dart';
import 'package:workoutlog/domain/metrics.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/statistics.dart';
import 'package:workoutlog/domain/streaks.dart';

import '../helpers/test_db.dart';

/// Seeds ~3,000 entries / ~12,000 sets (plus 300 cardio sessions since T9)
/// and times the main read paths.
///
/// Host timings are only a smoke check (generous limit); real device
/// numbers are measured in Phase 9.
void main() {
  late TestRepos r;

  setUp(() async {
    r = TestRepos(now: DateTime.utc(2026, 10, 12, 17));
    final result = await seedDemoData(r.db, now: r.clock.now());
    expect(result.entries, 3000);
    expect(result.sets, inInclusiveRange(11000, 13000));
    expect(result.routines, 10);
    expect(result.cardioEntries, 300);
  });

  Future<T> timed<T>(String label, Future<T> Function() body) async {
    final sw = Stopwatch()..start();
    final value = await body();
    sw.stop();
    // ignore: avoid_print
    print('$label: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(2000), reason: label);
    return value;
  }

  test('a routine run over 3,000 entries stays fast (S9)', () async {
    final routines = await timed('routines', () => r.routines.watchAll().first);
    expect(routines, hasLength(10));
    await r.runs.start(
      routines.first.id,
      at: ZonedInstant.fromDateTime(
        r.clock.now().subtract(const Duration(days: 400)),
      ),
    );
    final active = await timed('active run (done derived)', r.runs.active);
    expect(active!.run.items, hasLength(10));
    expect(active.done, isNotEmpty);
  });

  test('streaks and statistics stay fast at target size (T7)', () async {
    final today = LocalDate(2026, 10, 12);
    final instants = await timed(
      'finished instants',
      r.statistics.finishedInstants,
    );
    expect(instants, hasLength(3300));
    final sw = Stopwatch()..start();
    final spans = Workouts.spans(instants);
    final streak = StreakRules.streak(
      spans,
      today: today,
      weekStart: WeekStart.mon,
    );
    sw.stop();
    // ignore: avoid_print
    print('workouts and streak: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(500));
    expect(streak.best, greaterThan(0));
    for (final range in StatsRange.values) {
      final w = StatisticsRules.window(
        range,
        today: today,
        weekStart: WeekStart.mon,
        firstEntry: instants.first.at.localDate,
      );
      final stats = await timed(
        'window ${range.name}',
        () => r.statistics.watchWindow(w.from, w.to).first,
      );
      if (range == StatsRange.allTime) {
        // Cardio sessions count per activity (T8), sets only for strength.
        expect(stats.exercises.fold(0, (n, e) => n + e.count), 3300);
        expect(stats.sets, inInclusiveRange(11000, 13000));
      }
    }
  });

  test('main queries stay fast at target size', () async {
    final counts = await r.db
        .customSelect(
          "SELECT (SELECT COUNT(*) FROM entries WHERE status = 'finished') AS e,"
          ' (SELECT COUNT(*) FROM sets) AS s',
        )
        .getSingle();
    expect(counts.read<int>('e'), 3300);

    final summaries = await timed(
      'exercise summaries',
      () => r.exercises.watchSummaries().first,
    );
    expect(summaries, hasLength(100));
    final cardio = await timed(
      'cardio summaries',
      () => r.exercises.watchCardioSummaries(hidden: false).first,
    );
    expect(cardio, hasLength(3));
    final cardioHistory = await timed(
      'one cardio activity, full history',
      () => r.entries.watchFinishedForExercise(cardio.first.exercise.id).first,
    );
    expect(cardioHistory, isNotEmpty);
    expect(cardioHistory.first.cardio, isNotNull);
    await timed(
      'cardio prefill',
      () => r.entries.lastFinishedCardio(cardio.first.exercise.id),
    );

    final latest = await timed(
      'latest workout',
      () => r.entries.watchLatestWorkout().first,
    );
    // The latest workout: 5 strength entries and a cardio session.
    expect(latest.sessions, hasLength(6));

    final today = LocalDate(2026, 10, 12);
    await timed(
      'history (all), 7 days',
      () => r.entries.watchFinishedInRange(today.addDays(-7), today).first,
    );
    await timed(
      'calendar days, 6 weeks',
      () => r.entries.watchWorkoutDays(today.addDays(-42), today).first,
    );
    await timed(
      'calendar, one day by routine',
      () => r.entries
          .watchDay(latest.sessions.first.entry.performedAt.localDate)
          .first,
    );
    final x = summaries.first.exercise.id;
    await timed(
      'one exercise, full history',
      () => r.entries.watchFinishedForExercise(x).first,
    );
    await timed('drafts', () => r.entries.watchDrafts().first);
    await timed('first finished date', r.entries.firstFinishedDate);
  });

  test('History and Graph for the busiest exercise (Phase 4)', () async {
    final busiest = await r.db
        .customSelect(
          'SELECT exercise_id AS x, COUNT(*) AS n FROM entries '
          'GROUP BY exercise_id ORDER BY n DESC LIMIT 1',
        )
        .getSingle();
    final entries = await timed(
      'busiest exercise history (${busiest.read<int>('n')} entries)',
      () => r.entries.watchFinishedForExercise(busiest.read<String>('x')).first,
    );
    final sw = Stopwatch()..start();
    for (final m in GraphMetric.values) {
      final g = GraphBuilder.build(
        entries,
        m,
        unit: WeightUnit.lb,
        from: LocalDate(2000, 1, 1),
        to: LocalDate(2026, 10, 12),
      );
      expect(g.sessions, lessThanOrEqualTo(entries.length));
    }
    sw.stop();
    // ignore: avoid_print
    print('graph series, 4 metrics: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(200));
  });

  test('a full-size backup round-trips quickly (Phase 8)', () async {
    final sw = Stopwatch()..start();
    final data = await r.backup.exportData(
      settings: const AppSettings(),
      exportedAt: const ZonedInstant(0, 0),
    );
    final text = BackupCodec.encode(
      data,
      createdAtOffsetMinutes: 0,
      appName: 'Workout Tracker',
      appVersion: '0.1.0',
    );
    final exportMs = sw.elapsedMilliseconds;
    final target = TestRepos();
    sw.reset();
    final plan = ImportPlanner.plan(
      BackupCodec.decode(text),
      await target.backup.existing(),
    );
    final planMs = sw.elapsedMilliseconds;
    sw.reset();
    await target.backup.apply(plan);
    final applyMs = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print(
      'backup ${(text.length / 1024 / 1024).toStringAsFixed(1)} MB: '
      'export $exportMs ms, decode+plan $planMs ms, import $applyMs ms',
    );
    expect(plan.entryCount.fresh, 3000);
    expect(plan.cardioCount.fresh, 300);
    expect(exportMs + planMs + applyMs, lessThan(10000));
  });

  test('queries use the indexes', () async {
    Future<String> plan(String sql) async {
      final rows = await r.db.customSelect('EXPLAIN QUERY PLAN $sql').get();
      return rows.map((row) => row.read<String>('detail')).join(' | ');
    }

    expect(
      await plan(
        "SELECT * FROM entries WHERE status = 'finished' "
        'AND performed_at >= 0 ORDER BY performed_at',
      ),
      contains('entries_status_performed'),
    );
    expect(
      await plan(
        "SELECT id FROM entries WHERE exercise_id = 'x' "
        "AND status = 'finished' ORDER BY performed_at DESC LIMIT 1",
      ),
      contains('entries_exercise_performed'),
    );
    expect(
      await plan("SELECT * FROM sets WHERE entry_id IN ('a', 'b')"),
      contains('sets_entry'),
    );
  });
}
