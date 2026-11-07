import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../domain/run_announcements.dart';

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
                : RecordRules.of(sessions.first.exercise.type, sessions),
          ),
    );

/// The new records of one finish, waiting for the celebration to end
/// (PR-5). [seq] tells two equal finishes apart.
typedef NewRecords = ({
  int seq,
  Exercise exercise,
  ZonedInstant performedAt,
  List<PersonalRecord> records,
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
  void offer(EntryDetail detail, List<PersonalRecord> found, String? runId) {
    _memory = _memory.forRun(runId);
    final fresh = _memory.fresh([for (final r in found) r.announced]).toSet();
    final records = [
      for (final r in found)
        if (fresh.contains(r.announced)) r,
    ];
    if (records.isEmpty) return;
    _memory = _memory.remember([for (final r in records) r.announced]);
    state = (
      seq: (state?.seq ?? 0) + 1,
      exercise: detail.exercise,
      performedAt: detail.entry.performedAt,
      records: records,
    );
  }

  /// Hands the waiting sheet over once, then forgets it.
  NewRecords? take() {
    final pending = state;
    state = null;
    return pending;
  }
}
