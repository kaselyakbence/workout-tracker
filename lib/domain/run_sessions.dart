import 'models/models.dart';

/// Which finished run a session belongs to (RATE-12, HOME-18): the one
/// rule Home, the Calendar and the Finished Routine page share.
abstract final class RunSessions {
  /// The completion among [completions] that [entry] belongs to, or `null`.
  ///
  /// The run link decides (HOME-1 (sprint 8)). Only a session without one
  /// can belong to a completion without one: by finishing between its start
  /// and finish, both included; of two such runs the newer (Q100). A draft
  /// belongs to none.
  static RoutineCompletion? ownerOf(
    Entry entry,
    Iterable<RoutineCompletion> completions,
  ) {
    if (entry.isDraft) return null;
    final runId = entry.runId;
    final finishedAt = entry.finishedAtMillis;
    RoutineCompletion? owner;
    for (final c in completions) {
      final matches = runId != null
          ? c.runId == runId
          : c.runId == null &&
                finishedAt != null &&
                c.startedAtMillis <= finishedAt &&
                finishedAt <= c.finishedAt.utcMillis;
      if (matches && (owner == null || _isNewer(c, owner))) owner = c;
    }
    return owner;
  }

  static bool _isNewer(RoutineCompletion a, RoutineCompletion b) {
    final t = a.finishedAt.utcMillis.compareTo(b.finishedAt.utcMillis);
    return t != 0 ? t > 0 : a.id.compareTo(b.id) > 0;
  }
}
