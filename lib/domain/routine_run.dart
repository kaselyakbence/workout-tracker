import '../core/time.dart';
import 'models/models.dart';

/// The state of a run item (ROUT-5).
enum RunItemState { done, toDo, skipped }

/// Where an exercise sits in its run, for the previous/next strip
/// (ROUT-15). [index] is 1-based.
typedef RunNeighbours = ({
  int index,
  int total,
  RunItem? previous,
  RunItem? next,
});

/// How a run differs from its routine, for the Finish workout dialog
/// (ROUT-9). Items still To do count as [notDone] (A30).
typedef RunDifferences = ({int skipped, int notDone, int swapped, int added});

extension RunDifferencesAny on RunDifferences {
  bool get any => skipped + notDone + swapped + added > 0;
}

/// The pure rules of a routine run (PRODUCT_SPEC ROUT-4 to ROUT-15).
///
/// [done] is always the set of exercise ids with a finished entry since the
/// run started (`finishedAt >= startedAt`, DATA_MODEL): the data layer
/// derives it, these rules only read it.
abstract final class RunRules {
  /// Run without activity for this long is discarded on launch (ROUT-10).
  static const expiry = Duration(hours: 12);

  /// Done wins over skipped: an exercise logged after a skip is done.
  static RunItemState state(RunItem item, Set<String> done) {
    if (done.contains(item.exerciseId)) return RunItemState.done;
    return item.skipped ? RunItemState.skipped : RunItemState.toDo;
  }

  static ({int done, int skipped, int total}) progress(
    RoutineRun run,
    Set<String> done,
  ) {
    var d = 0;
    var s = 0;
    for (final i in run.items) {
      switch (state(i, done)) {
        case RunItemState.done:
          d++;
        case RunItemState.skipped:
          s++;
        case RunItemState.toDo:
          break;
      }
    }
    return (done: d, skipped: s, total: run.items.length);
  }

  /// Finish workout records a routine completion only when at least one
  /// exercise of the run is done (ROUT-16).
  static bool completes(RoutineRun run, Set<String> done) =>
      progress(run, done).done > 0;

  /// The run screen offers Discard workout instead of Finish workout while
  /// nothing is done and no run exercise has a draft in progress
  /// (ROUT-17). [draftSets] maps exercise ids to their draft's set count.
  /// Sprint 3 (T8): a cardio draft has no sets; [draftDurations] (exercise
  /// id to the draft's duration) counts it as in progress too.
  static bool canDiscard(
    RoutineRun run,
    Set<String> done,
    Map<String, int> draftSets, {
    Map<String, int> draftDurations = const {},
  }) => !run.items.any(
    (i) =>
        done.contains(i.exerciseId) ||
        (draftSets[i.exerciseId] ?? 0) > 0 ||
        draftDurations.containsKey(i.exerciseId),
  );

  /// The first item to do: the run screen's NEXT UP card.
  static RunItem? nextUp(RoutineRun run, Set<String> done) =>
      run.items.where((i) => state(i, done) == RunItemState.toDo).firstOrNull;

  /// Where Finish exercise goes inside a run (D44): the next item to do
  /// after [exerciseId] in run order, else the first earlier one; `null`
  /// when nothing is left to do (back to the run screen).
  static RunItem? nextToDoAfter(
    RoutineRun run,
    String exerciseId,
    Set<String> done,
  ) {
    final at = run.items.indexWhere((i) => i.exerciseId == exerciseId);
    final toDo = [
      for (final i in run.items)
        if (state(i, done) == RunItemState.toDo && i.exerciseId != exerciseId)
          i,
    ];
    if (toDo.isEmpty) return null;
    if (at < 0) return toDo.first;
    final position = run.items[at].position;
    return toDo.where((i) => i.position > position).firstOrNull ?? toDo.first;
  }

  /// Finishing [exerciseId] finished the routine (ANIM-2): it is in the
  /// run, done, and nothing is left to do. [done] includes it.
  static bool finishesRun(
    RoutineRun run,
    String exerciseId,
    Set<String> done,
  ) =>
      done.contains(exerciseId) &&
      run.items.any((i) => i.exerciseId == exerciseId) &&
      nextUp(run, done) == null;

  /// What the pencil on a done item does (sprint 7, RUN-13, RUN-14): the
  /// id of the item's latest entry finished in the run, to reopen as a
  /// draft. `null` when there is nothing to reopen and the Log just opens:
  /// the item is not done, or its exercise already has a draft (one draft
  /// per exercise, Q78a). [doneEntryIds] is `ActiveRun.doneEntryIds`.
  static String? reopenEntryId(
    RunItem item,
    Set<String> done, {
    required Map<String, String> doneEntryIds,
    required bool hasDraft,
  }) => state(item, done) == RunItemState.done && !hasDraft
      ? doneEntryIds[item.exerciseId]
      : null;

  /// The ‹ / › strip for [exerciseId] (ROUT-15), or `null` when the
  /// exercise is not in the run. A swapped item counts as its substitute.
  static RunNeighbours? neighbours(RoutineRun run, String exerciseId) {
    final at = run.items.indexWhere((i) => i.exerciseId == exerciseId);
    if (at < 0) return null;
    return (
      index: at + 1,
      total: run.items.length,
      previous: at > 0 ? run.items[at - 1] : null,
      next: at + 1 < run.items.length ? run.items[at + 1] : null,
    );
  }

  static RunDifferences differences(RoutineRun run, Set<String> done) {
    var skipped = 0;
    var notDone = 0;
    var swapped = 0;
    var added = 0;
    for (final i in run.items) {
      switch (state(i, done)) {
        case RunItemState.skipped:
          skipped++;
        case RunItemState.toDo:
          notDone++;
        case RunItemState.done:
          break;
      }
      if (i.swapped) swapped++;
      if (i.source == RunItemSource.added) added++;
    }
    return (skipped: skipped, notDone: notDone, swapped: swapped, added: added);
  }

  /// "Finish and update routine" (ROUT-9): the done items in run order
  /// (substitutes in their original's place; added items are already
  /// last), without skipped or not-done ones. Exercises the run left out
  /// because they were hidden stay in the routine, at the end (ROUT-3).
  /// Empty when nothing was done: the routine would have no exercise, so
  /// the caller offers no update.
  static List<String> updatedExerciseIds(
    RoutineRun run,
    Set<String> done, {
    required List<String> routineExerciseIds,
  }) {
    final kept = [
      for (final i in run.items)
        if (state(i, done) == RunItemState.done) i.exerciseId,
    ];
    if (kept.isEmpty) return const [];
    final inRun = {
      for (final i in run.items) ...[i.exerciseId, ?i.originalExerciseId],
    };
    return [
      ...kept,
      for (final id in routineExerciseIds)
        if (!inRun.contains(id) && !kept.contains(id)) id,
    ];
  }

  /// The run's first items: the routine's exercises without hidden ones
  /// (ROUT-3).
  static List<String> startExerciseIds(
    List<String> routineExerciseIds, {
    required Set<String> hidden,
  }) => [
    for (final id in routineExerciseIds)
      if (!hidden.contains(id)) id,
  ];

  /// No activity for 12 hours since the start or the last finished entry
  /// of the run (ROUT-10).
  static bool isExpired(
    RoutineRun run, {
    required int? lastFinishedAtMillis,
    required int nowMillis,
  }) {
    final start = run.startedAt.utcMillis;
    final last = lastFinishedAtMillis != null && lastFinishedAtMillis > start
        ? lastFinishedAtMillis
        : start;
    return nowMillis - last >= expiry.inMilliseconds;
  }

  /// When an expired run (ROUT-10) records a completion: with at least one
  /// finished exercise it is completed at [lastFinished], the finish of the
  /// run's last finished exercise, so it lands on that exercise's day
  /// (RC-1, RC-2); with none, `null` (nothing is recorded).
  static ZonedInstant? expiredCompletionAt(
    RoutineRun run,
    Set<String> done, {
    required ZonedInstant? lastFinished,
  }) => completes(run, done) ? lastFinished : null;
}
