import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../domain/run_announcements.dart';
import '../routines/routine_providers.dart';

/// An exercise's records, derived from its finished sessions (PR-2) and
/// cached until they change (PR-13): the stream re-runs only after a write
/// to the entry tables.
final exerciseRecordsProvider = StreamProvider.autoDispose
    .family<ExerciseRecords, String>(
      (ref, exerciseId) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(exerciseId)
          .map(
            (sessions) => sessions.isEmpty
                ? ExerciseRecords.empty
                : RecordRules.of(sessions.first.exercise, sessions),
          ),
    );

final _strengthSetsProvider =
    StreamProvider.autoDispose<List<ExerciseRecordSet>>(
      (ref) => ref.watch(entryRepositoryProvider).watchFinishedStrengthSets(),
    );

/// Every visible strength exercise with its records, for the Records
/// screen (PR-8); null while loading. One query for all the sets, then the
/// records per exercise (PR-13), again only after a write to the entries.
final allExerciseRecordsProvider =
    Provider.autoDispose<List<(Exercise, ExerciseRecords)>?>((ref) {
      final summaries = ref.watch(visibleSummariesProvider);
      final sets = ref.watch(_strengthSetsProvider).value;
      if (summaries == null || sets == null) return null;
      final byExercise = <String, List<RecordSet>>{};
      for (final row in sets) {
        (byExercise[row.exerciseId] ??= []).add(row.set);
      }
      return [
        for (final s in summaries)
          if (byExercise[s.exercise.id] case final rows?)
            (s.exercise, RecordRules.ofSets(s.exercise, rows)),
      ];
    });

/// One exercise's new records in a finish.
typedef NewRecordsPart = ({Exercise exercise, List<PersonalRecord> records});

/// The new records of one finish, waiting for the celebration to end
/// (PR-5). [seq] tells two equal finishes apart. Finish superset (SSET-7)
/// offers one sheet for the whole group: the first exercise with new
/// records is [exercise], the others are in [more].
typedef NewRecords = ({
  int seq,
  Exercise exercise,
  ZonedInstant performedAt,
  List<PersonalRecord> records,
  List<NewRecordsPart> more,
});

/// The finish whose new-record sheet is still to show; the celebration
/// layer takes it (and clears it) once the finish animation is over, so
/// each finish shows at most one sheet (PR-5).
final newRecordsProvider = NotifierProvider<NewRecordsController, NewRecords?>(
  NewRecordsController.new,
);

class NewRecordsController extends Notifier<NewRecords?> {
  RunAnnouncements _memory = RunAnnouncements.empty;

  @override
  NewRecords? build() => null;

  /// Queues the sheet for [found] (finishing [detail]), leaving out what
  /// the run [runId] already announced (RUN-15).
  void offer(EntryDetail detail, List<PersonalRecord> found, String? runId) =>
      offerAll([(detail, found)], runId);

  /// One sheet for several exercises finished together (SSET-7), in the
  /// order given.
  void offerAll(
    List<(EntryDetail, List<PersonalRecord>)> found,
    String? runId,
  ) {
    _memory = _memory.forRun(runId);
    final parts = <(EntryDetail, List<PersonalRecord>)>[];
    for (final (detail, records) in found) {
      final fresh = _memory.fresh([
        for (final r in records) r.announced,
      ]).toSet();
      final kept = [
        for (final r in records)
          if (fresh.contains(r.announced)) r,
      ];
      if (kept.isEmpty) continue;
      _memory = _memory.remember([for (final r in kept) r.announced]);
      parts.add((detail, kept));
    }
    if (parts.isEmpty) return;
    final (first, records) = parts.first;
    state = (
      seq: (state?.seq ?? 0) + 1,
      exercise: first.exercise,
      performedAt: first.entry.performedAt,
      records: records,
      more: [
        for (final (d, r) in parts.skip(1)) (exercise: d.exercise, records: r),
      ],
    );
  }

  /// Hands the waiting sheet over once, then forgets it.
  NewRecords? take() {
    final pending = state;
    state = null;
    return pending;
  }
}
