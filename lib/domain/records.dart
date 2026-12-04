import '../core/time.dart';
import 'models/models.dart';
import 'run_announcements.dart';

/// The record types (PR-1). Cardio has none.
enum RecordKind {
  /// The heaviest weight, with its reps (Reps and weight).
  heaviest,

  /// The best set volume, reps × weight (Reps and weight).
  volume,

  /// The estimated one-rep max (Epley, sets of 12 reps or fewer). Shown in
  /// the details sheet only: never announced, never a mark (PR-4).
  oneRepMax,

  /// The most reps in one set (Reps only).
  mostReps,

  /// The longest hold, in seconds (Time only; Time and weight, PR-15).
  longestHold;

  /// Whether a new value is announced at finish and marks its set (PR-5,
  /// PR-6): every type but the one-rep max.
  bool get announced => this != oneRepMax;
}

/// One finished set as the records see it, with its session's time.
final class RecordSet {
  const RecordSet({
    required this.entryId,
    required this.setId,
    required this.position,
    required this.performedAt,
    required this.reps,
    required this.weightKg,
    this.durationSeconds,
  });

  final String entryId;
  final String setId;
  final int position;

  /// The session's time: its date is the record's date, and it orders
  /// sessions for ties.
  final ZonedInstant performedAt;

  /// The reps; 0 for a time set.
  final int reps;
  final double? weightKg;

  /// A time set's hold; `null` for a reps set.
  final int? durationSeconds;
}

/// A finished set with its exercise (the Records screen, PR-8).
typedef ExerciseRecordSet = ({String exerciseId, RecordSet set});

/// A record value (kg, reps for [RecordKind.mostReps], seconds for
/// [RecordKind.longestHold]) and the set that reached it.
typedef RecordValue = ({double value, RecordSet set});

/// A personal record: the best value, and [was], the best of every other
/// session below it (the "was ..." line, A93).
final class PersonalRecord {
  const PersonalRecord({
    required this.kind,
    required this.best,
    required this.was,
  });

  final RecordKind kind;
  final RecordValue best;
  final RecordValue was;

  /// The key RUN-15's memory uses for this record.
  AnnouncedRecord get announced =>
      (entryId: best.set.entryId, kind: kind.name, value: best.value);
}

/// An exercise's records (PR-2). A type without a record is absent.
final class ExerciseRecords {
  const ExerciseRecords(this._byKind);

  static const empty = ExerciseRecords({});

  final Map<RecordKind, PersonalRecord> _byKind;

  PersonalRecord? operator [](RecordKind kind) => _byKind[kind];

  /// The types that have a record, in [RecordKind] order.
  List<RecordKind> get kinds => [
    for (final k in RecordKind.values)
      if (_byKind.containsKey(k)) k,
  ];

  bool get isEmpty => _byKind.isEmpty;

  /// The sets that currently hold an announced type: they get the RECORD
  /// mark (PR-6, PR-7). The one-rep max marks nothing.
  Set<String> get holderSetIds => {
    for (final r in _byKind.values)
      if (r.kind.announced) r.best.set.setId,
  };
}

/// Personal records, derived from finished sets and never stored (PR-1 to
/// PR-4). Everything compares in kg, the stored unit (PR-3).
abstract final class RecordRules {
  /// The one-rep max counts sets of this many reps or fewer (PR-4).
  static const oneRepMaxMaxReps = 12;

  /// Below this, two values are equal (kg products of the same inputs are
  /// identical; this only absorbs float noise).
  static const _epsilon = 1e-9;

  /// The record types of [exercise] (PR-1, PR-15): by Count and Use
  /// weight. Reps and weight: heaviest, volume, one-rep max; Reps only:
  /// most reps; Time only: longest hold; Time and weight: longest hold and
  /// heaviest. Cardio has none.
  static List<RecordKind> kindsFor(Exercise exercise) {
    if (!exercise.type.isStrength) return const [];
    if (exercise.isTimed) {
      return exercise.useWeight
          ? const [RecordKind.heaviest, RecordKind.longestHold]
          : const [RecordKind.longestHold];
    }
    return exercise.useWeight
        ? const [RecordKind.heaviest, RecordKind.volume, RecordKind.oneRepMax]
        : const [RecordKind.mostReps];
  }

  /// The Epley estimate; a single is its own weight.
  static double epley(double weightKg, int reps) =>
      reps <= 1 ? weightKg : weightKg * (1 + reps / 30);

  /// The set's value for [kind], or null when the set does not count (no
  /// weight or a weight of 0, PR-16; a zero value; more than 12 reps for
  /// the one-rep max; a time set for the reps types and a reps set for the
  /// longest hold).
  static double? valueOf(RecordKind kind, RecordSet s) {
    final w = s.weightKg;
    final d = s.durationSeconds;
    final timed = d != null;
    final v = switch (kind) {
      RecordKind.heaviest => w,
      RecordKind.volume => w == null || timed ? null : w * s.reps,
      RecordKind.oneRepMax =>
        w == null || timed || s.reps > oneRepMaxMaxReps
            ? null
            : epley(w, s.reps),
      RecordKind.mostReps => timed ? null : s.reps.toDouble(),
      RecordKind.longestHold => d?.toDouble(),
    };
    return v != null && v > 0 ? v : null;
  }

  /// The records of an exercise of [type] from its sessions (finished only;
  /// drafts are skipped). A record exists only when its value beats another
  /// session's best: the first session and a value every session ties hold
  /// none (PR-3). Ties go to the earlier session, then the earlier set; for
  /// the heaviest weight, the most reps at that weight within the session.
  static ExerciseRecords of(Exercise exercise, List<EntryDetail> sessions) =>
      _records(exercise, _groups(_finished(sessions)));

  /// [of] from flat set rows (finished sets only, any order; grouped into
  /// sessions by entry id): the Records screen loads every exercise's sets
  /// at once this way (PR-8).
  static ExerciseRecords ofSets(Exercise exercise, List<RecordSet> sets) {
    final byEntry = <String, List<RecordSet>>{};
    for (final s in sets) {
      (byEntry[s.entryId] ??= []).add(s);
    }
    return _records(exercise, byEntry.values.toList());
  }

  static ExerciseRecords _records(
    Exercise exercise,
    List<List<RecordSet>> sessions,
  ) {
    final byKind = <RecordKind, PersonalRecord>{};
    for (final kind in kindsFor(exercise)) {
      final bests = _sessionBests(kind, sessions);
      if (bests.isEmpty) continue;
      final best = bests.reduce((a, b) => _beats(a, b) ? a : b);
      RecordValue? was;
      for (final b in bests) {
        if (b.value < best.value - _epsilon &&
            (was == null || _beats(b, was))) {
          was = b;
        }
      }
      if (was != null) {
        byKind[kind] = PersonalRecord(kind: kind, best: best, was: was);
      }
    }
    return ExerciseRecords(byKind);
  }

  /// The records that finishing session [entryId] set (PR-5): the announced
  /// types whose best is now in that session and strictly above every other
  /// session's best, with that previous best as [PersonalRecord.was]. Empty
  /// for the first session, a tie, a draft or an unknown id.
  static List<PersonalRecord> newAt(
    Exercise exercise,
    List<EntryDetail> sessions,
    String entryId,
  ) {
    final finished = _finished(sessions);
    if (!finished.any((s) => s.entry.id == entryId)) return const [];
    final groups = _groups(finished);
    final found = <PersonalRecord>[];
    for (final kind in kindsFor(exercise)) {
      if (!kind.announced) continue;
      final bests = _sessionBests(kind, groups);
      final mine = bests.where((b) => b.set.entryId == entryId).firstOrNull;
      final others = bests.where((b) => b.set.entryId != entryId).toList();
      if (mine == null || others.isEmpty) continue;
      final previous = others.reduce((a, b) => _beats(a, b) ? a : b);
      if (mine.value > previous.value + _epsilon) {
        found.add(PersonalRecord(kind: kind, best: mine, was: previous));
      }
    }
    return found;
  }

  static List<EntryDetail> _finished(List<EntryDetail> sessions) => [
    for (final s in sessions)
      if (s.entry.status == EntryStatus.finished) s,
  ];

  /// Each session's sets as record rows.
  static List<List<RecordSet>> _groups(List<EntryDetail> sessions) => [
    for (final s in sessions)
      [
        for (final w in s.sets)
          RecordSet(
            entryId: s.entry.id,
            setId: w.id,
            position: w.position,
            performedAt: s.entry.performedAt,
            reps: w.reps,
            weightKg: w.weightKg,
            durationSeconds: w.durationSeconds,
          ),
      ],
  ];

  /// Each session's best set for [kind] (sessions without one are left
  /// out).
  static List<RecordValue> _sessionBests(
    RecordKind kind,
    List<List<RecordSet>> sessions,
  ) {
    final bests = <RecordValue>[];
    for (final s in sessions) {
      RecordValue? best;
      for (final set in s) {
        final v = valueOf(kind, set);
        if (v == null) continue;
        final candidate = (value: v, set: set);
        if (best == null || _betterInSession(kind, candidate, best)) {
          best = candidate;
        }
      }
      if (best != null) bests.add(best);
    }
    return bests;
  }

  static bool _betterInSession(RecordKind kind, RecordValue a, RecordValue b) {
    if (a.value > b.value + _epsilon) return true;
    if (a.value < b.value - _epsilon) return false;
    if (kind == RecordKind.heaviest && a.set.reps != b.set.reps) {
      return a.set.reps > b.set.reps;
    }
    return a.set.position < b.set.position;
  }

  /// Across sessions: the higher value, a tie to the earlier session.
  static bool _beats(RecordValue a, RecordValue b) {
    if (a.value > b.value + _epsilon) return true;
    if (a.value < b.value - _epsilon) return false;
    final at = a.set.performedAt.utcMillis.compareTo(
      b.set.performedAt.utcMillis,
    );
    if (at != 0) return at < 0;
    return a.set.entryId.compareTo(b.set.entryId) < 0;
  }
}
