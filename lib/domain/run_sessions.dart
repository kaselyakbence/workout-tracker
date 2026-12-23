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

/// One block of a workout or a day: a finished run with its sessions
/// (CAL-7, HOME-15), or the loose exercises when [run] is `null` (CAL-8,
/// HOME-16).
final class SessionBlock {
  const SessionBlock({required this.run, required this.sessions});

  final RoutineCompletion? run;

  /// Newest first, never empty.
  final List<EntryDetail> sessions;

  /// The exercise names, each once, in the order of [sessions].
  List<String> get exerciseNames =>
      {for (final s in sessions) s.exercise.name}.toList();

  int get setCount => sessions.fold(0, (sum, s) => sum + s.sets.length);
}

/// Finished sessions split by the run they belong to ([RunSessions.ownerOf]):
/// Home's latest workout and a day of the Calendar.
final class SessionsByRun {
  const SessionsByRun._({
    required this.sessions,
    required this.runs,
    required this.loose,
  });

  /// Splits [entries] (any order; drafts are left out, DRAFT-3) among
  /// [completions]. A session whose run has no completion is loose (CAL-10),
  /// and a completion without a session here gives no block.
  factory SessionsByRun.of(
    Iterable<EntryDetail> entries, [
    Iterable<RoutineCompletion> completions = const [],
  ]) {
    final sessions = [
      for (final e in entries)
        if (!e.entry.isDraft) e,
    ]..sort(_newestFirst);
    final loose = <EntryDetail>[];
    final byRun = <String, SessionBlock>{};
    for (final e in sessions) {
      final run = RunSessions.ownerOf(e.entry, completions);
      if (run == null) {
        loose.add(e);
      } else {
        (byRun[run.id] ??= SessionBlock(
          run: run,
          sessions: [],
        )).sessions.add(e);
      }
    }
    return SessionsByRun._(
      sessions: sessions,
      runs: byRun.values.toList()
        ..sort((a, b) => _earliestStarted(a.run!, b.run!)),
      loose: loose,
    );
  }

  /// All the sessions, newest first.
  final List<EntryDetail> sessions;

  /// One block per run, the earliest started first.
  final List<SessionBlock> runs;

  /// The sessions of no finished run, newest first.
  final List<EntryDetail> loose;

  bool get isEmpty => sessions.isEmpty;

  /// The start time follows a routine's name only next to another routine
  /// (CAL-7, HOME-15).
  bool get showsStartTimes => runs.length > 1;

  /// The Calendar's order (CAL-7, CAL-8): runs as they were started, the
  /// loose exercises last.
  List<SessionBlock> get earliestFirst => [...runs, ..._looseBlock];

  /// Home's order (HOME-15, HOME-16): the newest run on top, the loose
  /// exercises last.
  List<SessionBlock> get newestFirst => [...runs.reversed, ..._looseBlock];

  List<SessionBlock> get _looseBlock => [
    if (loose.isNotEmpty) SessionBlock(run: null, sessions: loose),
  ];

  static int _newestFirst(EntryDetail a, EntryDetail b) {
    final t = b.entry.performedAt.utcMillis.compareTo(
      a.entry.performedAt.utcMillis,
    );
    return t != 0 ? t : b.entry.id.compareTo(a.entry.id);
  }

  static int _earliestStarted(RoutineCompletion a, RoutineCompletion b) {
    var c = a.startedAtMillis.compareTo(b.startedAtMillis);
    if (c == 0) c = a.finishedAt.utcMillis.compareTo(b.finishedAt.utcMillis);
    return c != 0 ? c : a.id.compareTo(b.id);
  }
}
