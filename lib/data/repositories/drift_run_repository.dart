import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/routine_run.dart';
import '../../domain/supersets.dart';
import '../database/app_database.dart';
import '../mappers.dart';
import 'drift_routine_completion_repository.dart';

/// Drift implementation of [RunRepository] (schema v2). The run is a
/// checklist on top of normal logging (ROUT-12): Done and "in progress"
/// are read from the entries, never stored.
class DriftRunRepository implements RunRepository {
  DriftRunRepository(this._db);

  final AppDatabase _db;

  $RoutineRunsTable get _runs => _db.routineRuns;
  $RoutineRunItemsTable get _items => _db.routineRunItems;

  @override
  Stream<ActiveRun?> watchActive() => _db.watchTables([
    _runs,
    _items,
    _db.routines,
    _db.entries,
    _db.workoutSets,
  ], active);

  @override
  Future<ActiveRun?> active() async {
    final row = await (_db.select(_runs)..limit(1)).getSingleOrNull();
    if (row == null) return null;
    final items =
        await (_db.select(_items)
              ..where((i) => i.runId.equals(row.id))
              ..orderBy([(i) => OrderingTerm.asc(i.position)]))
            .get();
    final run = RoutineRun(
      id: row.id,
      routineId: row.routineId,
      startedAt: ZonedInstant(row.startedAt, row.utcOffsetMinutes),
      items: [
        for (final i in items)
          RunItem(
            id: i.id,
            position: i.position,
            exerciseId: i.exerciseId,
            originalExerciseId: i.originalExerciseId,
            source: i.source,
            skipped: i.skipped,
            linkedNext: i.linkedNext,
          ),
      ],
    );
    final ids = [for (final i in items) i.exerciseId];
    final routineName = row.routineId == null
        ? null
        : (await (_db.select(
                _db.routines,
              )..where((r) => r.id.equals(row.routineId!))).getSingleOrNull())
              ?.name;

    final e = _db.entries;
    final finished =
        await (_db.select(e)..where(
              (x) =>
                  x.exerciseId.isIn(ids) &
                  x.status.equalsValue(EntryStatus.finished) &
                  x.finishedAt.isBiggerOrEqualValue(row.startedAt),
            ))
            .get();
    int? last;
    for (final f in finished) {
      if (last == null || f.finishedAt! > last) last = f.finishedAt;
    }
    // The latest finished entry per exercise, for the done card's sets.
    final latest = <String, EntryRow>{};
    for (final f in finished) {
      final seen = latest[f.exerciseId];
      if (seen == null || f.finishedAt! > seen.finishedAt!) {
        latest[f.exerciseId] = f;
      }
    }
    final setRows = latest.isEmpty
        ? const <WorkoutSetRow>[]
        : await (_db.select(_db.workoutSets)
                ..where(
                  (x) => x.entryId.isIn([for (final l in latest.values) l.id]),
                )
                ..orderBy([(x) => OrderingTerm.asc(x.position)]))
              .get();
    final exerciseOf = {for (final l in latest.values) l.id: l.exerciseId};
    // A done cardio activity shows its latest session's duration (T8).
    final doneDurations = {
      for (final l in latest.values)
        if (l.durationSeconds != null) l.exerciseId: l.durationSeconds!,
    };
    final doneSets = <String, List<SetData>>{};
    for (final r in setRows) {
      (doneSets[exerciseOf[r.entryId]!] ??= []).add(r.toModel().data);
    }

    final s = _db.workoutSets;
    final count = s.id.count();
    final drafts =
        await (_db.selectOnly(e).join([innerJoin(s, s.entryId.equalsExp(e.id))])
              ..addColumns([e.exerciseId, count])
              ..where(
                e.exerciseId.isIn(ids) &
                    e.status.equalsValue(EntryStatus.draft),
              )
              ..groupBy([e.exerciseId]))
            .get();
    // Cardio drafts have no sets (CARDIO-7): read their duration instead.
    final cardioDrafts =
        await (_db.select(e)..where(
              (x) =>
                  x.exerciseId.isIn(ids) &
                  x.status.equalsValue(EntryStatus.draft) &
                  x.durationSeconds.isNotNull(),
            ))
            .get();
    return ActiveRun(
      run: run,
      routineName: routineName,
      done: {for (final f in finished) f.exerciseId},
      draftSets: {
        for (final d in drafts) d.read(e.exerciseId)!: d.read(count)!,
      },
      lastFinishedAtMillis: last,
      doneSets: doneSets,
      draftDurations: {
        for (final d in cardioDrafts) d.exerciseId: d.durationSeconds!,
      },
      doneDurations: doneDurations,
      doneEntryIds: {for (final l in latest.values) l.exerciseId: l.id},
      doneAtMillis: {
        for (final l in latest.values) l.exerciseId: l.finishedAt!,
      },
    );
  }

  @override
  Future<RoutineRun> start(String routineId, {required ZonedInstant at}) =>
      _db.transaction(() async {
        if (await (_db.select(_runs)..limit(1)).getSingleOrNull() != null) {
          throw const RunActiveException();
        }
        final routine = await (_db.select(
          _db.routines,
        )..where((r) => r.id.equals(routineId))).getSingleOrNull();
        if (routine == null) throw NotFoundException('routine', routineId);
        final ri = _db.routineItems;
        final rows =
            await (_db.select(ri)
                  ..where((i) => i.routineId.equals(routineId))
                  ..orderBy([(i) => OrderingTerm.asc(i.position)]))
                .get();
        final all = [for (final r in rows) r.exerciseId];
        final hidden = await (_db.select(
          _db.exercises,
        )..where((x) => x.id.isIn(all) & x.hidden.equals(true))).get();
        final ids = RunRules.startExerciseIds(
          all,
          hidden: {for (final h in hidden) h.id},
        );
        // SSET-1: the routine's links, broken across a left-out exercise.
        final links = SupersetLinks.startFlags(all, {
          for (final r in rows)
            if (r.linkedNext) r.exerciseId,
        }, kept: ids.toSet());
        if (ids.isEmpty) {
          throw const InvalidRoutineException('every exercise is hidden');
        }
        final id = newId();
        await _db
            .into(_runs)
            .insert(
              RoutineRunsCompanion.insert(
                id: id,
                routineId: Value(routineId),
                startedAt: at.utcMillis,
                utcOffsetMinutes: at.offsetMinutes,
              ),
            );
        final items = [
          for (var k = 0; k < ids.length; k++)
            RunItem(
              id: newId(),
              position: k + 1,
              exerciseId: ids[k],
              originalExerciseId: null,
              source: RunItemSource.routine,
              skipped: false,
              linkedNext: links[k],
            ),
        ];
        await _db.batch(
          (b) => b.insertAll(_items, [
            for (final i in items)
              RoutineRunItemsCompanion.insert(
                id: i.id,
                runId: id,
                position: i.position,
                exerciseId: i.exerciseId,
                source: i.source,
                linkedNext: Value(i.linkedNext),
              ),
          ]),
        );
        return RoutineRun(
          id: id,
          routineId: routineId,
          startedAt: at,
          items: items,
        );
      });

  Future<RoutineRunItemRow> _item(String itemId) async {
    final row = await (_db.select(
      _items,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    if (row == null) throw NotFoundException('run item', itemId);
    return row;
  }

  @override
  Future<void> setSkipped(String itemId, {required bool skipped}) async {
    await _item(itemId);
    await (_db.update(_items)..where((i) => i.id.equals(itemId))).write(
      RoutineRunItemsCompanion(skipped: Value(skipped)),
    );
  }

  Future<void> _checkNotInRun(String runId, String exerciseId) async {
    final clash =
        await (_db.select(_items)..where(
              (i) => i.runId.equals(runId) & i.exerciseId.equals(exerciseId),
            ))
            .get();
    if (clash.isNotEmpty) {
      throw const InvalidRunException('the exercise is already in the run');
    }
  }

  @override
  Future<void> swap(String itemId, String exerciseId) =>
      _db.transaction(() async {
        final item = await _item(itemId);
        if (item.exerciseId == exerciseId) return;
        final current = await active();
        if (current != null && current.done.contains(item.exerciseId)) {
          throw const InvalidRunException('a done item cannot be swapped');
        }
        await _checkNotInRun(item.runId, exerciseId);
        final original = item.originalExerciseId ?? item.exerciseId;
        await (_db.update(_items)..where((i) => i.id.equals(itemId))).write(
          RoutineRunItemsCompanion(
            exerciseId: Value(exerciseId),
            // Swapping back to the routine's exercise clears the swap.
            originalExerciseId: Value(exerciseId == original ? null : original),
          ),
        );
      });

  @override
  Future<void> add(String exerciseId) => _db.transaction(() async {
    final run = await (_db.select(_runs)..limit(1)).getSingleOrNull();
    if (run == null) throw const NotFoundException('run', 'active');
    await _checkNotInRun(run.id, exerciseId);
    final maxPos = _items.position.max();
    final last =
        await (_db.selectOnly(_items)
              ..addColumns([maxPos])
              ..where(_items.runId.equals(run.id)))
            .getSingle();
    await _db
        .into(_items)
        .insert(
          RoutineRunItemsCompanion.insert(
            id: newId(),
            runId: run.id,
            position: (last.read(maxPos) ?? 0) + 1,
            exerciseId: exerciseId,
            source: RunItemSource.added,
          ),
        );
  });

  @override
  Future<RoutineCompletion?> finish({
    required ZonedInstant at,
    List<String>? updateRoutineTo,
    Set<String> updateLinks = const {},
  }) => _db.transaction(() async {
    final current = await active();
    if (current == null) return null;
    final run = current.run;
    final routineId = run.routineId;
    // ROUT-16: the name as it is now. A routine deleted during the run
    // has no name left to record (DECISIONS, T6).
    final name = current.routineName;
    final completion = name != null && RunRules.completes(run, current.done)
        ? await DriftRoutineCompletionRepository(_db).add(
            routineId: routineId,
            routineName: name,
            startedAtMillis: run.startedAt.utcMillis,
            finishedAt: at,
            runId: run.id,
          )
        : null;
    await _linkDone(run);
    if (updateRoutineTo != null &&
        updateRoutineTo.isNotEmpty &&
        routineId != null) {
      final ri = _db.routineItems;
      await (_db.delete(ri)..where((i) => i.routineId.equals(routineId))).go();
      await _db.batch(
        (b) => b.insertAll(ri, [
          for (var k = 0; k < updateRoutineTo.length; k++)
            RoutineItemsCompanion.insert(
              id: newId(),
              routineId: routineId,
              position: k + 1,
              exerciseId: updateRoutineTo[k],
              linkedNext: Value(updateLinks.contains(updateRoutineTo[k])),
            ),
        ]),
      );
    }
    await (_db.delete(_runs)..where((r) => r.id.equals(run.id))).go();
    return completion;
  });

  @override
  Future<bool> discard() => _db.transaction(() async {
    final current = await active();
    if (current == null ||
        !RunRules.canDiscard(
          current.run,
          current.done,
          current.draftSets,
          draftDurations: current.draftDurations,
        )) {
      return false;
    }
    await (_db.delete(_runs)..where((r) => r.id.equals(current.run.id))).go();
    return true;
  });

  /// Links every entry the run counts as done (`active`'s rule: a
  /// finished entry of one of its exercises, finished since it started)
  /// that has no run yet, or one that ended without a record (HOME-1
  /// (sprint 8), A191). Sessions started from the run are linked when they
  /// are created; this catches the rest, such as a run that was already
  /// going when the app updated to schema v4. Call it after the run's own
  /// completion is added.
  Future<void> _linkDone(RoutineRun run) async {
    final e = _db.entries;
    final completions = _db.routineCompletions;
    final recorded = _db.selectOnly(completions)
      ..addColumns([completions.runId])
      ..where(completions.runId.isNotNull());
    await (_db.update(e)..where(
          (x) =>
              (x.runId.isNull() | x.runId.isNotInQuery(recorded)) &
              x.exerciseId.isIn([for (final i in run.items) i.exerciseId]) &
              x.status.equalsValue(EntryStatus.finished) &
              x.finishedAt.isBiggerOrEqualValue(run.startedAt.utcMillis),
        ))
        .write(EntriesCompanion(runId: Value(run.id)));
  }

  /// The finish time of the run's last finished entry, with that entry's
  /// offset (RC-2); `null` when none.
  Future<ZonedInstant?> _lastFinished(RoutineRun run) async {
    final e = _db.entries;
    final row =
        await (_db.select(e)
              ..where(
                (x) =>
                    x.exerciseId.isIn([
                      for (final i in run.items) i.exerciseId,
                    ]) &
                    x.status.equalsValue(EntryStatus.finished) &
                    x.finishedAt.isBiggerOrEqualValue(run.startedAt.utcMillis),
              )
              ..orderBy([(x) => OrderingTerm.desc(x.finishedAt)])
              ..limit(1))
            .getSingleOrNull();
    return row == null
        ? null
        : ZonedInstant(row.finishedAt!, row.utcOffsetMinutes);
  }

  @override
  Future<bool> discardIfExpired({required int nowMillis}) =>
      _db.transaction(() async {
        final current = await active();
        if (current == null) return false;
        final expired = RunRules.isExpired(
          current.run,
          lastFinishedAtMillis: current.lastFinishedAtMillis,
          nowMillis: nowMillis,
        );
        if (!expired) return false;
        final run = current.run;
        final name = current.routineName;
        final completedAt = name == null
            ? null
            : RunRules.expiredCompletionAt(
                run,
                current.done,
                lastFinished: await _lastFinished(run),
              );
        if (completedAt != null) {
          await DriftRoutineCompletionRepository(_db).add(
            routineId: run.routineId,
            routineName: name!,
            startedAtMillis: run.startedAt.utcMillis,
            finishedAt: completedAt,
            runId: run.id,
          );
        }
        await _linkDone(run);
        await (_db.delete(_runs)..where((r) => r.id.equals(run.id))).go();
        return true;
      });
}
