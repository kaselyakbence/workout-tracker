/// One announced record: the session it belongs to, its kind and its value
/// (kg or reps). The kind is the record type's name (X4 defines the types).
typedef AnnouncedRecord = ({String entryId, String kind, double value});

/// The records already announced in the routine run in progress (sprint 7,
/// RUN-15). Kept in memory only, never stored: a reopened exercise that is
/// finished again does not announce the same record twice. Outside a run
/// nothing is remembered (each finish shows at most one sheet, PR-5).
final class RunAnnouncements {
  const RunAnnouncements._(this.runId, this._seen);

  static const empty = RunAnnouncements._(null, {});

  /// The run the memory belongs to; `null` outside a run.
  final String? runId;
  final Set<AnnouncedRecord> _seen;

  /// The memory for [id]: kept for the same run, empty for another one.
  RunAnnouncements forRun(String? id) =>
      id == runId ? this : RunAnnouncements._(id, const {});

  /// The records of [found] not announced yet in this run, in order.
  List<AnnouncedRecord> fresh(List<AnnouncedRecord> found) => [
    for (final r in found)
      if (!_seen.contains(r)) r,
  ];

  /// This memory with [announced] added (unchanged outside a run).
  RunAnnouncements remember(List<AnnouncedRecord> announced) => runId == null
      ? this
      : RunAnnouncements._(runId, {..._seen, ...announced});
}
