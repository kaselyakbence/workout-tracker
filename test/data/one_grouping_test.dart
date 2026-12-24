import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart' as d;
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/run_sessions.dart';

import '../helpers/test_db.dart';

/// HOME-18: Home, the Calendar and the Finished Routine page name the same
/// run for every session, whatever the data: linked and unlinked sessions
/// and runs, overlapping windows, runs without a completion, days crossed
/// at midnight, sessions in different time zones. Each loads its own candidates, so the shared rule alone
/// does not prove it.
void main() {
  const minute = 60000;
  final today = LocalDate(2026, 10, 12);

  /// The run id of each session, `null` for a loose one.
  Map<String, String?> owners(SessionsByRun by) => {
    for (final block in by.earliestFirst)
      for (final s in block.sessions) s.entry.id: block.run?.id,
  };

  Future<void> seed(TestRepos r, Random random) async {
    final exercises = [
      for (var i = 0; i < 3; i++) await r.exercises.create(name: 'Exercise $i'),
    ];
    final base = at(2026, 10, 12, 18).utcMillis;
    // The last 40 hours: about half of it is one workout for Home.
    int moment() => base - random.nextInt(40 * 60) * minute;
    // Each session and run in the zone the phone was in.
    int zone() => const [-300, 0, 120, 540][random.nextInt(4)];

    // Two runs with a link, two old ones without; their windows overlap at
    // random. A third link, run-2, was never completed (CAL-10).
    for (var i = 0; i < 4; i++) {
      final end = moment();
      await r.db
          .into(r.db.routineCompletions)
          .insert(
            d.RoutineCompletionsCompanion.insert(
              id: 'completion-$i',
              routineName: 'Routine $i',
              startedAt: end - (30 + random.nextInt(300)) * minute,
              finishedAt: end,
              utcOffsetMinutes: zone(),
              runId: Value(i < 2 ? 'run-$i' : null),
            ),
          );
    }
    // One draft per exercise at most, as the app allows.
    final drafts = <String>{};
    for (var i = 0; i < 14; i++) {
      final performed = moment();
      final exerciseId = exercises[random.nextInt(3)].id;
      final draft = random.nextInt(8) == 0 && drafts.add(exerciseId);
      final link = random.nextInt(6);
      await r.db
          .into(r.db.entries)
          .insert(
            d.EntriesCompanion.insert(
              id: 'entry-${i.toString().padLeft(2, '0')}',
              exerciseId: exerciseId,
              performedAt: performed,
              utcOffsetMinutes: zone(),
              status: draft ? EntryStatus.draft : EntryStatus.finished,
              createdAt: performed,
              // Late saves too: up to three hours after the session.
              finishedAt: Value(
                draft ? null : performed + random.nextInt(180) * minute,
              ),
              runId: Value(link < 3 ? 'run-$link' : null),
            ),
          );
    }
  }

  for (var seedNo = 0; seedNo < 25; seedNo++) {
    test('all three agree on every session, data set $seedNo', () async {
      final r = TestRepos(now: DateTime.utc(2026, 10, 12, 18));
      await seed(r, Random(seedNo));

      final calendar = <String, String?>{};
      // An offset can move a session to the day before or after.
      for (var back = -1; back <= 3; back++) {
        final day = await r.entries.watchDay(today.addDays(-back)).first;
        calendar.addAll(owners(day));
      }
      final finished = [
        for (final e in await r.db.select(r.db.entries).get())
          if (e.status == EntryStatus.finished) e.id,
      ];
      expect(calendar.keys, unorderedEquals(finished));

      final page = <String, String?>{for (final id in finished) id: null};
      for (var i = 0; i < 4; i++) {
        final sessions = await r.entries
            .watchFinishedOfCompletion('completion-$i')
            .first;
        for (final s in sessions) {
          expect(page[s.entry.id], isNull, reason: 'a session on two pages');
          page[s.entry.id] = 'completion-$i';
        }
      }
      expect(page, calendar);

      final home = owners(await r.entries.watchLatestWorkout().first);
      expect(home, isNotEmpty);
      for (final MapEntry(key: id, value: run) in home.entries) {
        expect(run, calendar[id], reason: 'Home and the Calendar on $id');
      }
    });
  }
}
