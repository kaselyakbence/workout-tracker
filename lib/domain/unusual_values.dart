import 'models/models.dart';

/// What a value is checked as (WARN-1, WARN-5). Weights are kg, durations
/// seconds, reps a count.
enum UnusualKind {
  /// The weight of a set (Reps and weight; Time and weight, Y4).
  weight,

  /// The reps of a set (Reps only exercises only).
  reps,

  /// A time set's hold or a cardio session's total duration.
  duration,

  /// A body weight entry (WARN-6).
  bodyWeight,
}

enum UnusualDirection { high, low }

/// Every "about" value of WARN-4 to WARN-6, in one place.
abstract final class UnusualLimits {
  /// The reference looks at this many of the newest finished sessions.
  static const window = 5;

  /// With fewer finished sessions (or body weight entries) nothing is
  /// checked.
  static const minSessions = 3;

  /// Too high: above this times the highest of the window (weight, reps).
  static const highTimesHighest = 2.0;

  /// Too high for durations: above this times the longest of the window.
  static const durationHighTimesLongest = 2.5;

  /// Too low: below this times the median (every kind but body weight).
  static const lowTimesMedian = 0.2;

  /// Body weight: further than this share above or below the median
  /// (PROPOSED in WARN-6, A94).
  static const bodyWeightBand = 0.30;
}

/// The reference of WARN-4: the median and the highest of one value per
/// finished session (the heaviest set, the most reps, the longest hold, the
/// total duration, or a body weight entry), newest first.
final class UnusualReference {
  const UnusualReference({required this.median, required this.highest});

  final double median;
  final double highest;

  /// The reference of the newest [UnusualLimits.window] values of
  /// [newestFirst], or `null` with fewer than [UnusualLimits.minSessions]
  /// or a median of 0 (sessions logged at 0 kg give nothing to compare
  /// against, so nothing is warned).
  static UnusualReference? of(Iterable<double> newestFirst) {
    final window = newestFirst.take(UnusualLimits.window).toList();
    if (window.length < UnusualLimits.minSessions) return null;
    final sorted = [...window]..sort();
    final mid = sorted.length ~/ 2;
    final median = sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
    if (median <= 0) return null;
    return UnusualReference(median: median, highest: sorted.last);
  }

  @override
  bool operator ==(Object other) =>
      other is UnusualReference &&
      other.median == median &&
      other.highest == highest;

  @override
  int get hashCode => Object.hash(median, highest);
}

/// A warning: which way the value is off, and the usual value (the
/// reference median, in the kind's base unit) the sentence names (WARN-2).
final class UnusualWarning {
  const UnusualWarning({required this.direction, required this.usual});

  final UnusualDirection direction;
  final double usual;

  @override
  bool operator ==(Object other) =>
      other is UnusualWarning &&
      other.direction == direction &&
      other.usual == usual;

  @override
  int get hashCode => Object.hash(direction, usual);
}

/// The unusual-value check (WARN-1 to WARN-10). Never blocks anything: the
/// screens only show a line and relabel their button.
abstract final class UnusualValues {
  /// What [exercise] checks (WARN-5), in the order its lines show: a
  /// weighted reps exercise its weight, a Reps only one its reps, a timed
  /// one its time and then (with Use weight) its weight; a cardio activity
  /// its total duration (WARN-7).
  static List<UnusualKind> kindsFor(Exercise exercise) {
    if (!exercise.type.isStrength) return const [UnusualKind.duration];
    if (exercise.isTimed) {
      return exercise.useWeight
          ? const [UnusualKind.duration, UnusualKind.weight]
          : const [UnusualKind.duration];
    }
    return exercise.useWeight
        ? const [UnusualKind.weight]
        : const [UnusualKind.reps];
  }

  /// The warning for [value] (kg, reps or seconds, by [kind]) against
  /// [reference], or `null` when it is usual or there is no reference.
  static UnusualWarning? check(
    double value,
    UnusualReference? reference,
    UnusualKind kind,
  ) {
    if (reference == null) return null;
    final median = reference.median;
    final (double high, double low) = switch (kind) {
      UnusualKind.weight || UnusualKind.reps => (
        reference.highest * UnusualLimits.highTimesHighest,
        median * UnusualLimits.lowTimesMedian,
      ),
      UnusualKind.duration => (
        reference.highest * UnusualLimits.durationHighTimesLongest,
        median * UnusualLimits.lowTimesMedian,
      ),
      UnusualKind.bodyWeight => (
        median * (1 + UnusualLimits.bodyWeightBand),
        median * (1 - UnusualLimits.bodyWeightBand),
      ),
    };
    // A hair of tolerance, so a typed 93.6 against 72 x 1.3 isn't "above"
    // through floating-point noise.
    const eps = 1e-9;
    if (value > high + eps) {
      return UnusualWarning(direction: UnusualDirection.high, usual: median);
    }
    if (value < low - eps) {
      return UnusualWarning(direction: UnusualDirection.low, usual: median);
    }
    return null;
  }

  /// The first of [values] (in order) that is unusual, with its index
  /// (WARN-8: Edit session names one set). A `null` (a field not yet a
  /// number) is skipped.
  static ({int index, UnusualWarning warning})? firstUnusual(
    List<double?> values,
    UnusualReference? reference,
    UnusualKind kind,
  ) {
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value == null) continue;
      final warning = check(value, reference, kind);
      if (warning != null) return (index: i, warning: warning);
    }
    return null;
  }

  /// One session's value for [kind]: its heaviest set (a set without a
  /// weight is 0 kg), its most reps or its longest hold; `null` for a
  /// session with no sets.
  static double? sessionValue(List<SetData> sets, UnusualKind kind) {
    if (sets.isEmpty) return null;
    double of(SetData s) => switch (kind) {
      UnusualKind.reps => s.reps.toDouble(),
      UnusualKind.duration => (s.durationSeconds ?? 0).toDouble(),
      _ => s.weightKg ?? 0,
    };
    return sets.map(of).reduce((a, b) => a > b ? a : b);
  }

  /// The reference of a strength exercise from its sessions, newest first
  /// (WARN-4): finished ones only, [excludeEntryId] (the session being
  /// edited) left out.
  static UnusualReference? strengthReference(
    List<EntryDetail> newestFirst,
    UnusualKind kind, {
    String? excludeEntryId,
  }) => UnusualReference.of(
    _finished(
      newestFirst,
      excludeEntryId,
    ).map((e) => sessionValue(e.setData, kind)).whereType<double>(),
  );

  /// The reference of a cardio activity: the total duration of its
  /// finished sessions, newest first (WARN-4, WARN-7).
  static UnusualReference? cardioReference(
    List<EntryDetail> newestFirst, {
    String? excludeEntryId,
  }) => UnusualReference.of(
    _finished(
      newestFirst,
      excludeEntryId,
    ).map((e) => e.entry.durationSeconds?.toDouble()).whereType<double>(),
  );

  /// The body weight reference: the newest entries first, [excludeId] (the
  /// entry being edited) left out (WARN-6).
  static UnusualReference? bodyWeightReference(
    List<BodyMeasurement> newestFirst, {
    String? excludeId,
  }) => UnusualReference.of(
    newestFirst.where((m) => m.id != excludeId).map((m) => m.weightKg),
  );

  static Iterable<EntryDetail> _finished(
    List<EntryDetail> sessions,
    String? excludeEntryId,
  ) => sessions.where((e) => !e.entry.isDraft && e.entry.id != excludeEntryId);
}
