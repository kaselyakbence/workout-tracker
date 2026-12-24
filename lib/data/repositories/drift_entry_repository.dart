import 'dart:math';

import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/draft_policy.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../domain/repositories.dart';
import '../../domain/run_sessions.dart';
import '../../domain/validation/cardio_rules.dart';
import '../../domain/validation/set_rules.dart';
import '../../domain/workout_grouper.dart';
import '../database/app_database.dart';
import '../mappers.dart';
import 'query_helpers.dart';

final class DriftEntryRepository implements EntryRepository {
  DriftEntryRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  $EntriesTable get _e => _db.entries;
  $WorkoutSetsTable get _s => _db.workoutSets;

  List<ResultSetImplementation<dynamic, dynamic>> get _entryTables => [
    _e,
    _s,
    _db.cardioValues,
    _db.cardioSessionIntervals,
    _db.cardioIntervalValues,
    _db.cardioFields,
    _db.exercises,
  ];

  int get _nowMillis => _clock.now().millisecondsSinceEpoch;

  static String? _normalizeNotes(String? notes) {
    final trimmed = notes?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Assembles details for [rows], keeping their order.
  Future<List<EntryDetail>> _details(List<EntryRow> rows) async {
    if (rows.isEmpty) return const [];
    final ids = [for (final r in rows) r.id];
    final exerciseIds = {for (final r in rows) r.exerciseId}.toList();
    final exercises = {
      for (final x in await selectInChunks(
        exerciseIds,
        (chunk) =>
            (_db.select(_db.exercises)..where((x) => x.id.isIn(chunk))).get(),
      ))
        x.id: x.toModel(),
    };
    final sets = await loadSetsByEntry(_db, ids);
    final cardioIds = [
      for (final r in rows)
        if (r.durationSeconds != null) r.id,
    ];
    final values = await loadCardioValuesByEntry(_db, cardioIds);
    final intervals = await loadCardioIntervalsByEntry(_db, cardioIds);
    final fields = await loadCardioFieldsByExercise(_db, [
      for (final x in exercises.values)
        if (x.type == ExerciseType.cardio) x.id,
    ]);
    return [
      for (final r in rows)
        EntryDetail(
          entry: r.toModel(),
          exercise: exercises[r.exerciseId]!,
          sets: sets[r.id] ?? const [],
          cardioValues: values[r.id] ?? const {},
          cardioFields: fields[r.exerciseId] ?? const [],
          cardioIntervals: intervals[r.id] ?? const [],
        ),
    ];
  }

  Future<EntryDetail?> _detailById(String entryId) async {
    final row = await (_db.select(
      _e,
    )..where((e) => e.id.equals(entryId))).getSingleOrNull();
    if (row == null) return null;
    return (await _details([row])).single;
  }

  Future<EntryRow> _requireEntry(String entryId, EntryStatus status) async {
    final row = await (_db.select(
      _e,
    )..where((e) => e.id.equals(entryId))).getSingleOrNull();
    if (row == null) throw NotFoundException('entry', entryId);
    if (row.status != status) throw WrongEntryStatusException(entryId);
    return row;
  }

  Future<ExerciseRow> _requireExercise(String exerciseId) async {
    final row = await (_db.select(
      _db.exercises,
    )..where((x) => x.id.equals(exerciseId))).getSingleOrNull();
    if (row == null) throw NotFoundException('exercise', exerciseId);
    return row;
  }

  Future<EntryRow?> _draftRow(String exerciseId) =>
      (_db.select(_e)..where(
            (e) =>
                e.exerciseId.equals(exerciseId) &
                e.status.equalsValue(EntryStatus.draft),
          ))
          .getSingleOrNull();

  // ---------------------------------------------------------------- drafts

  @override
  Future<EntryDetail?> draftFor(String exerciseId) async {
    final row = await _draftRow(exerciseId);
    return row == null ? null : (await _details([row])).single;
  }

  @override
  Stream<EntryDetail?> watchDraftFor(String exerciseId) =>
      _db.watchTables(_entryTables, () => draftFor(exerciseId));

  @override
  Stream<List<EntryDetail>> watchDrafts() =>
      _db.watchTables(_entryTables, () async {
        final rows =
            await (_db.select(_e)
                  ..where((e) => e.status.equalsValue(EntryStatus.draft))
                  ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
                .get();
        return _details(rows);
      });

  @override
  Future<EntryDetail> addDraftSet({
    required String exerciseId,
    required SetData set,
    required ZonedInstant performedAt,
    String? notes,
  }) async {
    final entryId = await _db.transaction(() async {
      final exercise = await _requireExercise(exerciseId);
      SetRules.check(set, exercise.type);
      var draft = await _draftRow(exerciseId);
      draft ??= await _db
          .into(_e)
          .insertReturning(
            EntriesCompanion.insert(
              id: newId(),
              exerciseId: exerciseId,
              status: EntryStatus.draft,
              performedAt: performedAt.utcMillis,
              utcOffsetMinutes: performedAt.offsetMinutes,
              notes: Value(_normalizeNotes(notes)),
              createdAt: _nowMillis,
              runId: Value(await _activeRunWith(exerciseId)),
            ),
          );
      final maxPosition = _s.position.max();
      final last =
          await (_db.selectOnly(_s)
                ..addColumns([maxPosition])
                ..where(_s.entryId.equals(draft.id)))
              .map((r) => r.read(maxPosition))
              .getSingle();
      await _db
          .into(_s)
          .insert(
            WorkoutSetsCompanion.insert(
              id: newId(),
              entryId: draft.id,
              position: (last ?? 0) + 1,
              reps: Value(setColumns(set).reps),
              weightKg: Value(set.weightKg),
              durationSeconds: Value(set.durationSeconds),
            ),
          );
      await _unskip(exerciseId);
      return draft.id;
    });
    return (await _detailById(entryId))!;
  }

  @override
  Future<void> removeDraftSet(String setId) => _db.transaction(() async {
    final set = await (_db.select(
      _s,
    )..where((s) => s.id.equals(setId))).getSingleOrNull();
    if (set == null) throw NotFoundException('set', setId);
    await _requireEntry(set.entryId, EntryStatus.draft);
    await (_db.delete(_s)..where((s) => s.id.equals(setId))).go();
    final remaining =
        await (_db.select(_s)
              ..where((s) => s.entryId.equals(set.entryId))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    if (remaining.isEmpty) {
      // LOG-10: an entry with zero sets does not exist.
      await (_db.delete(_e)..where((e) => e.id.equals(set.entryId))).go();
      return;
    }
    // Renumber in ascending order; each target position is already free.
    for (var i = 0; i < remaining.length; i++) {
      if (remaining[i].position != i + 1) {
        await (_db.update(_s)..where((s) => s.id.equals(remaining[i].id)))
            .write(WorkoutSetsCompanion(position: Value(i + 1)));
      }
    }
  });

  @override
  Future<void> updateDraftSet(String setId, SetData set) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _s,
        )..where((s) => s.id.equals(setId))).getSingleOrNull();
        if (row == null) throw NotFoundException('set', setId);
        final entry = await _requireEntry(row.entryId, EntryStatus.draft);
        final exercise = await _requireExercise(entry.exerciseId);
        SetRules.check(set, exercise.type);
        await (_db.update(_s)..where((s) => s.id.equals(setId))).write(
          WorkoutSetsCompanion(
            reps: Value(setColumns(set).reps),
            weightKg: Value(set.weightKg),
            durationSeconds: Value(set.durationSeconds),
          ),
        );
      });

  @override
  Future<void> setDraftPerformedAt(String entryId, ZonedInstant performedAt) =>
      _db.transaction(() async {
        await _requireEntry(entryId, EntryStatus.draft);
        await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
          EntriesCompanion(
            performedAt: Value(performedAt.utcMillis),
            utcOffsetMinutes: Value(performedAt.offsetMinutes),
          ),
        );
      });

  @override
  Future<void> setDraftNotes(String entryId, String? notes) =>
      _db.transaction(() async {
        await _requireEntry(entryId, EntryStatus.draft);
        await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
          EntriesCompanion(notes: Value(_normalizeNotes(notes))),
        );
      });

  @override
  Future<void> finishDraft(String entryId) =>
      _db.transaction(() => _finish(entryId));

  Future<void> _finish(String entryId, {String? supersetKey}) async {
    final row = await _requireEntry(entryId, EntryStatus.draft);
    await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(
        status: const Value(EntryStatus.finished),
        finishedAt: Value(_nowMillis),
        // A draft keeps the run it was started in, however late it is
        // saved (HOME-1 (sprint 8)); one started outside a run, or in a run
        // that ended without a record (A191), joins the active run that
        // counts it as done.
        runId: await _hasNoRecord(row.runId)
            ? Value(await _activeRunWith(row.exerciseId) ?? row.runId)
            : const Value.absent(),
        supersetKey: supersetKey == null
            ? const Value.absent()
            : Value(supersetKey),
      ),
    );
  }

  @override
  Future<void> finishSupersetDrafts(List<String> entryIds) =>
      _db.transaction(() async {
        final key = entryIds.length >= 2 ? newId() : null;
        for (final id in entryIds) {
          await _finish(id, supersetKey: key);
        }
      });

  @override
  Stream<Map<String, List<String>>> watchSupersetPartners(
    String exerciseId,
  ) => _db.watchTables([_e, _db.exercises], () async {
    final rows = await _db
        .customSelect(
          'SELECT a.id AS entry, x.name AS name FROM entries a '
          'JOIN entries b ON b.superset_key = a.superset_key AND b.id <> a.id '
          'JOIN exercises x ON x.id = b.exercise_id '
          'WHERE a.exercise_id = ? AND a.superset_key IS NOT NULL '
          "AND b.status = 'finished' "
          'ORDER BY b.performed_at, b.created_at',
          variables: [Variable.withString(exerciseId)],
          readsFrom: {_e, _db.exercises},
        )
        .get();
    final out = <String, List<String>>{};
    for (final r in rows) {
      (out[r.read<String>('entry')] ??= []).add(r.read<String>('name'));
    }
    return out;
  });

  /// Whether no finished run is recorded for [runId]: `null`, the active
  /// run, or one that ended with nothing done.
  Future<bool> _hasNoRecord(String? runId) async {
    if (runId == null) return true;
    final completions = _db.routineCompletions;
    final row =
        await (_db.selectOnly(completions)
              ..addColumns([completions.id])
              ..where(completions.runId.equals(runId))
              ..limit(1))
            .getSingleOrNull();
    return row == null;
  }

  /// The active routine run's id when [exerciseId] is one of its items
  /// (the run counts a finished session of it as done), else `null`
  /// (HOME-1 (sprint 8), FIX-58).
  Future<String?> _activeRunWith(String exerciseId) async {
    final items = _db.routineRunItems;
    final row =
        await (_db.selectOnly(items)
              ..addColumns([items.runId])
              ..where(items.exerciseId.equals(exerciseId))
              ..limit(1))
            .getSingleOrNull();
    return row?.read(items.runId);
  }

  /// Logging a skipped exercise takes the skip back (A190): in the active
  /// run it is to do again, at its place, and its pencil finds it there.
  Future<void> _unskip(String exerciseId) =>
      (_db.update(_db.routineRunItems)..where(
            (i) => i.exerciseId.equals(exerciseId) & i.skipped.equals(true),
          ))
          .write(const RoutineRunItemsCompanion(skipped: Value(false)));

  @override
  Future<bool> reopen(String entryId) => _db.transaction(() async {
    final row = await _requireEntry(entryId, EntryStatus.finished);
    final draft =
        await (_db.select(_e)
              ..where(
                (e) =>
                    e.exerciseId.equals(row.exerciseId) &
                    e.status.equalsValue(EntryStatus.draft),
              )
              ..limit(1))
            .getSingleOrNull();
    if (draft != null) return false;
    await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(
        status: const Value(EntryStatus.draft),
        finishedAt: const Value(null),
        createdAt: Value(_nowMillis),
      ),
    );
    await _unskip(row.exerciseId);
    return true;
  });

  @override
  Future<void> discardDraft(String entryId) => _db.transaction(() async {
    await _requireEntry(entryId, EntryStatus.draft);
    await (_db.delete(_e)..where((e) => e.id.equals(entryId))).go();
  });

  @override
  Future<int> purgeExpiredDrafts({required int retentionDays}) {
    final cutoff = DraftPolicy.expiryCutoffMillis(
      nowMillis: _nowMillis,
      retentionDays: DraftPolicy.clampRetentionDays(retentionDays),
    );
    return (_db.delete(_e)..where(
          (e) =>
              e.status.equalsValue(EntryStatus.draft) &
              e.createdAt.isSmallerOrEqualValue(cutoff),
        ))
        .go();
  }

  @override
  Future<List<SetData>> lastFinishedSets(String exerciseId) async {
    final entry =
        await (_db.select(_e)
              ..where(
                (e) =>
                    e.exerciseId.equals(exerciseId) &
                    e.status.equalsValue(EntryStatus.finished),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.performedAt),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (entry == null) return const [];
    final sets =
        await (_db.select(_s)
              ..where((s) => s.entryId.equals(entry.id))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    return [for (final s in sets) s.toModel().data];
  }

  // -------------------------------------------------------------- finished

  @override
  Future<EntryDetail?> byId(String entryId) => _detailById(entryId);

  @override
  Stream<bool> watchHasFinishedEntries() => _db.watchTables([_e], () async {
    final row =
        await (_db.select(_e)
              ..where((e) => e.status.equalsValue(EntryStatus.finished))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  });

  @override
  Stream<SessionsByRun> watchLatestWorkout() => _db.watchTables([
    ..._entryTables,
    _db.routineCompletions,
  ], () async => _byRun(await _loadLatestWorkout()));

  @override
  Stream<SessionsByRun> watchDay(LocalDate day) => _db.watchTables([
    ..._entryTables,
    _db.routineCompletions,
  ], () async => _byRun(await _finishedInRange(day, day)));

  /// [entries] split among the finished runs that could own them.
  Future<SessionsByRun> _byRun(List<EntryDetail> entries) async {
    final runIds = {for (final e in entries) ?e.entry.runId};
    final unlinked = [
      for (final e in entries)
        if (e.entry.runId == null) ?e.entry.finishedAtMillis,
    ];
    if (runIds.isEmpty && unlinked.isEmpty) return SessionsByRun.of(entries);
    final rows =
        await (_db.select(_db.routineCompletions)..where(
              (c) =>
                  c.runId.isIn(runIds) |
                  (unlinked.isEmpty
                      ? const Constant(false)
                      : _unlinkedWithin(
                          c,
                          unlinked.reduce(min),
                          unlinked.reduce(max),
                        )),
            ))
            .get();
    return SessionsByRun.of(entries, [for (final r in rows) r.toModel()]);
  }

  /// Runs without a link whose window touches `[from, to]`: the candidates
  /// for sessions without one (RATE-12, Q100). `RunSessions` decides.
  static Expression<bool> _unlinkedWithin(
    $RoutineCompletionsTable c,
    int from,
    int to,
  ) =>
      c.runId.isNull() &
      c.startedAt.isSmallerOrEqualValue(to) &
      c.finishedAt.isBiggerOrEqualValue(from);

  /// HOME-1 without scanning the whole table: load a window before the most
  /// recent entry and widen it while the latest workout might extend past
  /// the window's start. Since sprint 8 the workout also takes every entry
  /// of its routine runs, however long before (HOME-1 (sprint 8)), and the
  /// window widens to them and their time neighbours.
  Future<List<EntryDetail>> _loadLatestWorkout() async {
    final finished = _e.status.equalsValue(EntryStatus.finished);
    final newest =
        await (_db.select(_e)
              ..where((_) => finished)
              ..orderBy([(e) => OrderingTerm.desc(e.performedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (newest == null) return const [];

    final gapMs = WorkoutGrouper.gap.inMilliseconds;
    var window = const Duration(hours: 48).inMilliseconds;
    var start = newest.performedAt - window;
    while (true) {
      final rows =
          await (_db.select(_e)
                ..where(
                  (e) => finished & e.performedAt.isBiggerOrEqualValue(start),
                )
                ..orderBy([(e) => OrderingTerm.asc(e.performedAt)]))
              .get();
      final workout = WorkoutGrouper.latest(
        rows,
        (r) => r.performedAt,
        runOf: (r) => r.runId,
      )!;
      // Linked entries before the window: widen to just before them, so
      // their time neighbours are read too.
      final runs = {for (final r in workout) ?r.runId};
      final linkedBefore = runs.isEmpty
          ? null
          : await (_db.select(_e)
                  ..where(
                    (e) =>
                        finished &
                        e.runId.isIn(runs) &
                        e.performedAt.isSmallerThanValue(start),
                  )
                  ..orderBy([(e) => OrderingTerm.asc(e.performedAt)])
                  ..limit(1))
                .getSingleOrNull();
      if (linkedBefore != null) {
        start = linkedBefore.performedAt - gapMs;
        continue;
      }
      if (identical(workout.first, rows.first)) {
        final before =
            await (_db.select(_e)
                  ..where(
                    (e) => finished & e.performedAt.isSmallerThanValue(start),
                  )
                  ..orderBy([(e) => OrderingTerm.desc(e.performedAt)])
                  ..limit(1))
                .getSingleOrNull();
        if (before != null &&
            rows.first.performedAt - before.performedAt <= gapMs) {
          window *= 2;
          start = newest.performedAt - window < before.performedAt - gapMs
              ? newest.performedAt - window
              : before.performedAt - gapMs;
          continue;
        }
      }
      return _details(workout.reversed.toList()); // newest first (HOME-4)
    }
  }

  @override
  Stream<List<EntryDetail>> watchFinishedOfCompletion(String completionId) =>
      _db.watchTables([..._entryTables, _db.routineCompletions], () async {
        final runs = _db.routineCompletions;
        final row = await (_db.select(
          runs,
        )..where((c) => c.id.equals(completionId))).getSingleOrNull();
        if (row == null) return const [];
        final completion = row.toModel();
        final start = completion.startedAtMillis;
        final end = completion.finishedAt.utcMillis;
        final runId = completion.runId;
        // The other runs that could claim the same sessions (Q100).
        final rivals = runId != null
            ? [completion]
            : [
                for (final c in await (_db.select(
                  runs,
                )..where((c) => _unlinkedWithin(c, start, end))).get())
                  c.toModel(),
              ];
        final q = _db.select(_e)
          ..where(
            (e) =>
                e.status.equalsValue(EntryStatus.finished) &
                (runId != null
                    ? e.runId.equals(runId)
                    : e.runId.isNull() &
                          e.finishedAt.isBetweenValues(start, end)),
          )
          ..orderBy([
            (e) => OrderingTerm.desc(e.performedAt),
            (e) => OrderingTerm.desc(e.id),
          ]);
        final details = await _details(await q.get());
        return [
          for (final d in details)
            if (RunSessions.ownerOf(d.entry, rivals)?.id == completionId) d,
        ];
      });

  @override
  Stream<List<EntryDetail>> watchFinishedForExercise(
    String exerciseId, {
    LocalDate? from,
    LocalDate? to,
  }) => _db.watchTables(
    _entryTables,
    () => _finishedForExercise(exerciseId, from: from, to: to),
  );

  @override
  Future<List<EntryDetail>> finishedForExercise(String exerciseId) =>
      _finishedForExercise(exerciseId);

  @override
  Stream<List<ExerciseRecordSet>> watchFinishedStrengthSets() =>
      _db.watchTables(_entryTables, _finishedStrengthSets);

  Future<List<ExerciseRecordSet>> _finishedStrengthSets() async {
    final x = _db.exercises;
    final q =
        _db.selectOnly(_s).join([
            innerJoin(_e, _e.id.equalsExp(_s.entryId), useColumns: false),
            innerJoin(x, x.id.equalsExp(_e.exerciseId), useColumns: false),
          ])
          ..addColumns([
            _e.exerciseId,
            _s.entryId,
            _s.id,
            _s.position,
            _s.reps,
            _s.weightKg,
            _s.durationSeconds,
            _e.performedAt,
            _e.utcOffsetMinutes,
          ])
          ..where(
            _e.status.equalsValue(EntryStatus.finished) &
                x.type.equalsValue(ExerciseType.cardio).not(),
          );
    return [
      for (final r in await q.get())
        (
          exerciseId: r.read(_e.exerciseId)!,
          set: RecordSet(
            entryId: r.read(_s.entryId)!,
            setId: r.read(_s.id)!,
            position: r.read(_s.position)!,
            performedAt: ZonedInstant(
              r.read(_e.performedAt)!,
              r.read(_e.utcOffsetMinutes)!,
            ),
            reps: r.read(_s.reps) ?? 0,
            weightKg: r.read(_s.weightKg),
            durationSeconds: r.read(_s.durationSeconds),
          ),
        ),
    ];
  }

  Future<List<EntryDetail>> _finishedForExercise(
    String exerciseId, {
    LocalDate? from,
    LocalDate? to,
  }) async {
    final q = _db.select(_e)
      ..where((e) {
        Expression<bool> where =
            e.exerciseId.equals(exerciseId) &
            e.status.equalsValue(EntryStatus.finished);
        if (from != null || to != null) {
          where =
              where &
              finishedInLocalRange(
                e,
                from ?? LocalDate(1970, 1, 1),
                to ?? LocalDate(9999, 12, 31),
              );
        }
        return where;
      })
      ..orderBy([
        (e) => OrderingTerm.desc(e.performedAt),
        (e) => OrderingTerm.desc(e.id),
      ]);
    return _details(await q.get());
  }

  @override
  Stream<List<EntryDetail>> watchFinishedInRange(
    LocalDate from,
    LocalDate to,
  ) => _db.watchTables(_entryTables, () => _finishedInRange(from, to));

  Future<List<EntryDetail>> _finishedInRange(
    LocalDate from,
    LocalDate to,
  ) async {
    final q = _db.select(_e)
      ..where((e) => finishedInLocalRange(e, from, to))
      ..orderBy([
        (e) => OrderingTerm.desc(e.performedAt),
        (e) => OrderingTerm.desc(e.id),
      ]);
    return _details(await q.get());
  }

  @override
  Stream<Set<LocalDate>> watchWorkoutDays(LocalDate from, LocalDate to) =>
      _db.watchTables([_e], () async {
        final q = _db.selectOnly(_e)
          ..addColumns([_e.performedAt, _e.utcOffsetMinutes])
          ..where(finishedInLocalRange(_e, from, to));
        final rows = await q.get();
        return {
          for (final r in rows)
            ZonedInstant(
              r.read(_e.performedAt)!,
              r.read(_e.utcOffsetMinutes)!,
            ).localDate,
        };
      });

  @override
  Future<LocalDate?> firstFinishedDate() async {
    final wall = entryWallMillis(_e);
    final q = _db.selectOnly(_e)
      ..addColumns([_e.performedAt, _e.utcOffsetMinutes])
      ..where(_e.status.equalsValue(EntryStatus.finished))
      ..orderBy([OrderingTerm.asc(wall)])
      ..limit(1);
    final row = await q.getSingleOrNull();
    if (row == null) return null;
    return ZonedInstant(
      row.read(_e.performedAt)!,
      row.read(_e.utcOffsetMinutes)!,
    ).localDate;
  }

  @override
  Future<void> updateFinished(
    String entryId, {
    required ZonedInstant performedAt,
    required String? notes,
    required List<SetData> sets,
  }) => _db.transaction(() async {
    final entry = await _requireEntry(entryId, EntryStatus.finished);
    if (sets.isEmpty) throw const EmptyEntryException();
    final exercise = await _requireExercise(entry.exerciseId);
    for (final s in sets) {
      SetRules.check(s, exercise.type);
    }
    await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(
        performedAt: Value(performedAt.utcMillis),
        utcOffsetMinutes: Value(performedAt.offsetMinutes),
        notes: Value(_normalizeNotes(notes)),
      ),
    );
    await (_db.delete(_s)..where((s) => s.entryId.equals(entryId))).go();
    await _db.batch((b) {
      b.insertAll(_s, [
        for (var i = 0; i < sets.length; i++)
          WorkoutSetsCompanion.insert(
            id: newId(),
            entryId: entryId,
            position: i + 1,
            reps: Value(setColumns(sets[i]).reps),
            weightKg: Value(sets[i].weightKg),
            durationSeconds: Value(sets[i].durationSeconds),
          ),
      ]);
    });
  });

  @override
  Future<void> deleteEntry(String entryId) async {
    final deleted = await (_db.delete(
      _e,
    )..where((e) => e.id.equals(entryId))).go();
    if (deleted == 0) throw NotFoundException('entry', entryId);
  }

  // ---------------------------------------------------------------- cardio

  /// The cardio activity [exerciseId] and its fields; throws
  /// [InvalidCardioValueException] (`type`) for a strength exercise.
  Future<List<CardioField>> _requireCardioFields(String exerciseId) async {
    final exercise = await _requireExercise(exerciseId);
    if (exercise.type != ExerciseType.cardio) {
      throw const InvalidCardioValueException('type');
    }
    final fields = await loadCardioFieldsByExercise(_db, [exerciseId]);
    return fields[exerciseId] ?? const [];
  }

  /// Writes [data] onto [entryId]: the duration and exactly its values and
  /// intervals (INT-1).
  Future<void> _writeCardio(String entryId, CardioData data) async {
    await writeCardioIntervals(_db, entryId, data.intervals, newId);
    await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(durationSeconds: Value(data.durationSeconds)),
    );
    await (_db.delete(
      _db.cardioValues,
    )..where((v) => v.entryId.equals(entryId))).go();
    await _db.batch((b) {
      b.insertAll(_db.cardioValues, [
        for (final v in data.values.entries)
          CardioValuesCompanion.insert(
            entryId: entryId,
            fieldId: v.key,
            value: v.value,
          ),
      ]);
    });
  }

  @override
  Future<EntryDetail> saveCardioDraft({
    required String exerciseId,
    required CardioData data,
    required ZonedInstant performedAt,
    String? notes,
  }) async {
    final entryId = await _db.transaction(() async {
      CardioRules.checkSession(data, await _requireCardioFields(exerciseId));
      final draft =
          await _draftRow(exerciseId) ??
          await _db
              .into(_e)
              .insertReturning(
                EntriesCompanion.insert(
                  id: newId(),
                  exerciseId: exerciseId,
                  status: EntryStatus.draft,
                  performedAt: performedAt.utcMillis,
                  utcOffsetMinutes: performedAt.offsetMinutes,
                  notes: Value(_normalizeNotes(notes)),
                  createdAt: _nowMillis,
                  durationSeconds: Value(data.durationSeconds),
                  runId: Value(await _activeRunWith(exerciseId)),
                ),
              );
      await _writeCardio(draft.id, data);
      await _unskip(exerciseId);
      return draft.id;
    });
    return (await _detailById(entryId))!;
  }

  @override
  Future<CardioData?> lastFinishedCardio(String exerciseId) async {
    final entry =
        await (_db.select(_e)
              ..where(
                (e) =>
                    e.exerciseId.equals(exerciseId) &
                    e.status.equalsValue(EntryStatus.finished) &
                    e.durationSeconds.isNotNull(),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.performedAt),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (entry == null) return null;
    final values = await loadCardioValuesByEntry(_db, [entry.id]);
    final intervals = await loadCardioIntervalsByEntry(_db, [entry.id]);
    return CardioData(
      durationSeconds: entry.durationSeconds!,
      values: values[entry.id] ?? const {},
      intervals: intervals[entry.id] ?? const [],
    );
  }

  @override
  Future<void> updateFinishedCardio(
    String entryId, {
    required ZonedInstant performedAt,
    required String? notes,
    required CardioData data,
  }) => _db.transaction(() async {
    final entry = await _requireEntry(entryId, EntryStatus.finished);
    CardioRules.checkSession(
      data,
      await _requireCardioFields(entry.exerciseId),
    );
    await (_db.update(_e)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(
        performedAt: Value(performedAt.utcMillis),
        utcOffsetMinutes: Value(performedAt.offsetMinutes),
        notes: Value(_normalizeNotes(notes)),
      ),
    );
    await _writeCardio(entryId, data);
  });
}
