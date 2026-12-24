import 'models/models.dart';
import 'routine_run.dart';
import 'supersets.dart';

/// The order of a run on the routine page (ROUT-19 to ROUT-22): done, to
/// do, skipped. **Display only**, for today: the stored positions, the
/// saved routine and "Finish and update routine" keep the routine's own
/// order (ROUT-21), and which exercise comes next is [RunRules.nextUp].
abstract final class RunOrder {
  /// The page's blocks: a superset as one (ROUT-22), any other item alone.
  ///
  /// 1. Done, first finished on top. A superset is done once every member
  ///    is done or skipped and at least one is done; its time is its last
  ///    finish (A173).
  /// 2. To do, in the routine's order; the first item to do is NEXT UP.
  /// 3. Skipped, in the routine's order.
  ///
  /// [cardio] are the ids of the cardio activities, which never join a
  /// superset (SSET-1).
  static List<List<RunItem>> blocks(
    ActiveRun active, {
    required Set<String> cardio,
  }) {
    final done = <({int at, List<RunItem> block})>[];
    final toDo = <List<RunItem>>[];
    final skipped = <List<RunItem>>[];
    for (final block in SupersetLinks.runBlocks(active.run, cardio: cardio)) {
      final states = {for (final i in block) RunRules.state(i, active.done)};
      if (states.contains(RunItemState.toDo)) {
        toDo.add(block);
      } else if (states.contains(RunItemState.done)) {
        done.add((at: _finishedAt(active, block), block: block));
      } else {
        skipped.add(block);
      }
    }
    // List.sort is not stable: equal times keep the routine's order.
    final order = [for (var k = 0; k < done.length; k++) k]
      ..sort((a, b) {
        final c = done[a].at.compareTo(done[b].at);
        return c != 0 ? c : a.compareTo(b);
      });
    return [for (final k in order) done[k].block, ...toDo, ...skipped];
  }

  static int _finishedAt(ActiveRun active, List<RunItem> block) {
    var last = 0;
    for (final i in block) {
      final at = active.doneAtMillis[i.exerciseId] ?? 0;
      if (at > last) last = at;
    }
    return last;
  }

  /// The items as the page lists them, for the progress bar.
  static List<RunItem> items(ActiveRun active, {required Set<String> cardio}) =>
      [for (final block in blocks(active, cardio: cardio)) ...block];

  /// Where [exerciseId] stands on the page (1-based), for the header of a
  /// Log opened from the run ("Push day · 2 of 5"); `null` when it is not
  /// in the run. A swapped item counts as its substitute.
  static ({int index, int total})? positionOf(
    ActiveRun active,
    String exerciseId, {
    required Set<String> cardio,
  }) {
    final all = items(active, cardio: cardio);
    final at = all.indexWhere((i) => i.exerciseId == exerciseId);
    return at < 0 ? null : (index: at + 1, total: all.length);
  }
}
