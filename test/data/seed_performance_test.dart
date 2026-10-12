import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/debug/perf_seed.dart';

import '../helpers/test_db.dart';

/// Seeds ~3,000 entries / ~12,000 sets and times the main read paths.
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

  test('main queries stay fast at target size', () async {
    final counts = await r.db
        .customSelect(
          "SELECT (SELECT COUNT(*) FROM entries WHERE status = 'finished') AS e,"
          ' (SELECT COUNT(*) FROM sets) AS s',
        )
        .getSingle();
    expect(counts.read<int>('e'), 3000);

    final summaries = await timed(
      'exercise summaries',
      () => r.exercises.watchSummaries().first,
    );
    expect(summaries, hasLength(100));

    final latest = await timed(
      'latest workout',
      () => r.entries.watchLatestWorkout().first,
    );
    expect(latest, hasLength(5));

    final today = LocalDate(2026, 10, 12);
    await timed(
      'history (all), 7 days',
      () => r.entries.watchFinishedInRange(today.addDays(-7), today).first,
    );
    await timed(
      'calendar days, 6 weeks',
      () => r.entries.watchWorkoutDays(today.addDays(-42), today).first,
    );
    final x = summaries.first.exercise.id;
    await timed(
      'one exercise, full history',
      () => r.entries.watchFinishedForExercise(x).first,
    );
    await timed('drafts', () => r.entries.watchDrafts().first);
    await timed('first finished date', r.entries.firstFinishedDate);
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
