import '../../core/time.dart';
import '../../core/units.dart';

/// Exercise type (EX-1). Stored by [name]; never rename the values.
///
/// Since sprint 8 (TIME-1 (sprint 8)) the type is the exercise's **Count**,
/// fixed at creation (the v1 trigger keeps it): [repsWeight] and
/// [repsOnly] both count reps, [timed] counts time. Whether the exercise
/// logs a weight is [Exercise.useWeight], free to change; the two reps
/// values only say what the exercise started as (TIME-2).
enum ExerciseType {
  repsWeight,
  repsOnly,

  /// A cardio activity (CARDIO-1, sprint 3): a duration plus one value per
  /// field, in the separate Cardio area.
  cardio,

  /// Count = Time (TIME-1 (sprint 8), schema v5): its sets are holds, a
  /// duration and no reps.
  timed;

  /// Logged as sets (reps or a time, maybe weight); cardio logs one set of
  /// values.
  bool get isStrength => this != cardio;

  /// Count = Time (TIME-1 (sprint 8)).
  bool get isTimed => this == timed;
}

/// The preset cardio fields in catalog order (CARDIO-3). Stored and
/// exported by [name] (`presetKey`); never rename the values. Duration is
/// always logged and is not a field.
enum CardioPreset {
  /// Stored in metres; shown in km or mi.
  distance(0.1),

  /// Stored in km/h; shown in km/h or mph.
  speed(0.5),

  /// Percent.
  incline(0.5),
  level(1),

  /// Beats per minute, a whole number.
  heart(1),

  /// kcal.
  calories(10);

  const CardioPreset(this.step);

  /// The stepper step, in the display unit.
  final double step;

  bool get isWholeNumber => this == heart;

  /// How the preset counts (INT-6): Distance, Calories and Heart rate once
  /// per session, the others per interval.
  CardioScope get scope => switch (this) {
    distance || calories || heart => CardioScope.session,
    speed || incline || level => CardioScope.interval,
  };
}

/// How a cardio field counts (INT-6, schema v6): entered for every
/// interval, or once for the whole session. Stored by [name].
enum CardioScope { interval, session }

/// Whether a cardio field is a preset or a custom field (CARDIO-3). Stored
/// by [name].
enum CardioFieldKind { preset, custom }

/// One value a cardio activity logs besides its duration (CARDIO-3,
/// CARDIO-4). A preset has [preset] and no name, unit or step; a custom
/// field the opposite.
final class CardioField {
  const CardioField({
    required this.id,
    required this.exerciseId,
    required this.position,
    required this.hidden,
    this.preset,
    this.name,
    this.unit,
    this.step,
    this.customScope,
  });

  final String id;
  final String exerciseId;
  final CardioPreset? preset;

  /// Custom only: the stored choice (INT-6); `null` reads as per interval.
  final CardioScope? customScope;

  /// How the field counts (INT-6): a preset's catalog scope, else the
  /// custom field's choice (default per interval).
  CardioScope get scope => preset?.scope ?? customScope ?? CardioScope.interval;

  /// Custom only: 1 to 30 characters, unique within the activity.
  final String? name;

  /// Custom only: up to 12 characters, or `null`.
  final String? unit;

  /// Custom only: 0.1, 1, 5 or 10.
  final double? step;

  /// Display order among custom fields (presets follow the catalog,
  /// `CardioFieldOrder`).
  final int position;

  /// Hidden fields keep their values (CARDIO-4).
  final bool hidden;

  CardioFieldKind get kind =>
      preset == null ? CardioFieldKind.custom : CardioFieldKind.preset;
  bool get isCustom => preset == null;
}

/// What a caller asks for when adding a field (New cardio activity, the
/// Custom field sheet): a preset, or a custom name, unit and step.
final class CardioFieldSpec {
  const CardioFieldSpec.preset(CardioPreset this.preset)
    : name = null,
      unit = null,
      step = null,
      scope = null;

  const CardioFieldSpec.custom({
    required String this.name,
    this.unit,
    required double this.step,
    CardioScope this.scope = CardioScope.interval,
  }) : preset = null;

  final CardioPreset? preset;
  final String? name;
  final String? unit;
  final double? step;

  /// Custom only (INT-6).
  final CardioScope? scope;
}

/// One interval of a cardio session (INT-1, schema v6): a duration of at
/// least 1 second and a value per per-interval field id (absent = none).
final class CardioInterval {
  const CardioInterval({required this.durationSeconds, this.values = const {}});

  final int durationSeconds;
  final Map<String, double> values;

  @override
  bool operator ==(Object other) =>
      other is CardioInterval &&
      other.durationSeconds == durationSeconds &&
      _sameValues(other.values, values);

  @override
  int get hashCode => Object.hash(durationSeconds, _valuesHash(values));

  @override
  String toString() => 'CardioInterval(${durationSeconds}s, $values)';
}

bool _sameValues(Map<String, double> a, Map<String, double> b) =>
    a.length == b.length && b.entries.every((e) => a[e.key] == e.value);

int _valuesHash(Map<String, double> values) => Object.hashAllUnordered([
  for (final e in values.entries) Object.hash(e.key, e.value),
]);

/// One cardio session's values, without identity (CARDIO-6, INT-1): the
/// total duration (at least 1 second), the session's own values per field
/// id (absent = no value) and its [intervals]. Preset values are in
/// canonical units (metres, km/h, %, number, bpm, kcal).
///
/// A session saved before schema v6 (or a draft not yet split) has no
/// intervals: it reads as one interval with every value in [values]
/// (INT-12, nothing rewritten). With intervals, [durationSeconds] is their
/// sum and [values] holds the whole-session values (INT-5).
final class CardioData {
  const CardioData({
    required this.durationSeconds,
    this.values = const {},
    this.intervals = const [],
  });

  /// A session of [intervals] (at least one) and its whole-session
  /// [values]; the duration is their total.
  CardioData.ofIntervals(this.intervals, {this.values = const {}})
    : durationSeconds = intervals.fold(0, (t, i) => t + i.durationSeconds);

  final int durationSeconds;
  final Map<String, double> values;
  final List<CardioInterval> intervals;

  @override
  bool operator ==(Object other) =>
      other is CardioData &&
      other.durationSeconds == durationSeconds &&
      _sameValues(other.values, values) &&
      other.intervals.length == intervals.length &&
      [
        for (var i = 0; i < intervals.length; i++)
          other.intervals[i] == intervals[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(
    durationSeconds,
    _valuesHash(values),
    Object.hashAll(intervals),
  );

  @override
  String toString() => 'CardioData(${durationSeconds}s, $values, $intervals)';
}

/// Entry lifecycle (glossary). Stored by [name]; never rename the values.
enum EntryStatus { draft, finished }

final class Category {
  const Category({
    required this.id,
    required this.name,
    required this.hidden,
    required this.createdAtMillis,
  });

  final String id;
  final String name;
  final bool hidden;
  final int createdAtMillis;
}

/// A visible category with its number of visible exercises (EX-13).
typedef CategoryWithCount = ({Category category, int exerciseCount});

final class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.type,
    required this.categoryId,
    required this.hidden,
    required this.createdAtMillis,
    this.restSeconds,
    this.weightUnit,
    bool? useWeight,
    this.timeGoalSeconds,
  }) : useWeight = useWeight ?? type == ExerciseType.repsWeight;

  final String id;
  final String name;
  final ExerciseType type;
  final String? categoryId;
  final bool hidden;
  final int createdAtMillis;

  /// Own rest time in seconds (15..600), or `null` for the Settings default
  /// (EX-14). Always `null` for cardio.
  final int? restSeconds;

  /// Own weight unit, or `null` to follow Settings (UNIT-10). Always `null`
  /// for cardio.
  final WeightUnit? weightUnit;

  /// Use weight (TIME-1 (sprint 8), schema v5): whether the Log has a
  /// Weight card and the lists show weights. Free to change; turning it
  /// off only hides saved weights (TIME-3). Defaults to the type's sprint 7
  /// meaning (TIME-2). Always `false` for cardio.
  final bool useWeight;

  /// A timed exercise's goal in seconds, 0 = no target (TIME-4 (sprint 8));
  /// `null` = never set (the Time card starts at
  /// [ExerciseDefaults.timeGoalSeconds]). Always `null` for other types.
  final int? timeGoalSeconds;

  /// Count = Time (TIME-1 (sprint 8)).
  bool get isTimed => type == ExerciseType.timed;
}

/// Starting values of a new exercise (A95, PROPOSED).
abstract final class ExerciseDefaults {
  /// A new timed exercise's goal: 1:00 (TIME-4 (sprint 8)).
  static const timeGoalSeconds = 60;
}

/// Reps (or a time) and weight of one set, without identity. `weightKg`
/// is null for a set saved without a weight; 0 is a valid bodyweight set.
///
/// A **time set** (TIME-4 (sprint 8)) has [durationSeconds] and no reps:
/// its [reps] reads 0, so it adds nothing to reps totals or volume
/// (PR-17), and it is stored with `reps` NULL (schema v5).
final class SetData {
  const SetData({required this.reps, this.weightKg}) : durationSeconds = null;

  /// A time set of [durationSeconds] (at least 1).
  const SetData.timed({required int this.durationSeconds, this.weightKg})
    : reps = 0;

  /// The reps; 0 for a time set.
  final int reps;
  final double? weightKg;

  /// A time set's hold in seconds; `null` for a reps set.
  final int? durationSeconds;

  bool get isTimed => durationSeconds != null;

  @override
  bool operator ==(Object other) =>
      other is SetData &&
      other.reps == reps &&
      other.weightKg == weightKg &&
      other.durationSeconds == durationSeconds;

  @override
  int get hashCode => Object.hash(reps, weightKg, durationSeconds);

  @override
  String toString() => durationSeconds == null
      ? 'SetData($reps x $weightKg)'
      : 'SetData(${durationSeconds}s x $weightKg)';
}

/// A stored set.
final class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.entryId,
    required this.position,
    required this.data,
  });

  final String id;
  final String entryId;

  /// 1-based, contiguous within the entry.
  final int position;
  final SetData data;

  int get reps => data.reps;
  double? get weightKg => data.weightKg;
  int? get durationSeconds => data.durationSeconds;
}

/// One exercise performed once (a "session" in the UI).
final class Entry {
  const Entry({
    required this.id,
    required this.exerciseId,
    required this.status,
    required this.performedAt,
    required this.notes,
    required this.createdAtMillis,
    required this.finishedAtMillis,
    this.durationSeconds,
    this.runId,
    this.supersetKey,
  });

  final String id;
  final String exerciseId;
  final EntryStatus status;
  final ZonedInstant performedAt;
  final String? notes;

  /// When the draft was created; drives expiry (DRAFT-4).
  final int createdAtMillis;
  final int? finishedAtMillis;

  /// A cardio session's duration (at least 1 s); `null` for strength
  /// entries (schema v3).
  final int? durationSeconds;

  /// The routine run this session belongs to (HOME-1 (sprint 8), schema
  /// v4); `null` = none. Workouts group by it (`WorkoutGrouper`).
  final String? runId;

  /// Shared by the sessions finished together as one superset (SSET-8,
  /// schema v7); `null` = none.
  final String? supersetKey;

  bool get isDraft => status == EntryStatus.draft;
}

/// An entry with its exercise and sets (ordered by position). A cardio
/// entry has no sets; its duration is on [entry] and its values are in
/// [cardioValues] (CARDIO-6).
final class EntryDetail {
  const EntryDetail({
    required this.entry,
    required this.exercise,
    required this.sets,
    this.cardioValues = const {},
    this.cardioFields = const [],
    this.cardioIntervals = const [],
  });

  final Entry entry;
  final Exercise exercise;
  final List<WorkoutSet> sets;

  /// Field id to value; a field without a value is absent.
  final Map<String, double> cardioValues;

  /// A cardio entry's exercise fields, hidden included, in display order
  /// (`CardioFieldOrder`); empty for strength.
  final List<CardioField> cardioFields;

  /// A cardio entry's intervals in position order (INT-1, schema v6);
  /// empty for strength and for sessions saved before v6 (INT-12).
  final List<CardioInterval> cardioIntervals;

  List<SetData> get setData => [for (final s in sets) s.data];

  /// A cardio entry's duration and values; `null` for strength.
  CardioData? get cardio => entry.durationSeconds == null
      ? null
      : CardioData(
          durationSeconds: entry.durationSeconds!,
          values: cardioValues,
          intervals: cardioIntervals,
        );
}

/// One row of the Exercises list (EX-8).
final class ExerciseSummary {
  const ExerciseSummary({
    required this.exercise,
    required this.category,
    required this.lastCompleted,
    required this.topSet,
    this.lastDurationSeconds,
  });

  final Exercise exercise;

  /// `null` when the exercise has no category or its category is hidden
  /// (EX-11).
  final Category? category;

  /// `performedAt` of the most recent finished entry.
  final ZonedInstant? lastCompleted;

  /// Top set of the most recent finished entry.
  final SetData? topSet;

  /// A cardio activity's last finished session duration (CARDIO-2, the
  /// Cardio list's "last session"); `null` for strength or never logged.
  final int? lastDurationSeconds;
}

/// Extra body measurement kinds (BODY-3), with their stored names.
enum MeasurementKind {
  muscleMassPercent('muscle_mass_percent'),
  waterPercent('water_percent'),
  waistCm('waist_cm'),
  chestCm('chest_cm'),
  custom('custom');

  const MeasurementKind(this.wire);

  /// Stable stored/exported value.
  final String wire;

  bool get isLength => this == waistCm || this == chestCm;
  bool get isPercent => this == muscleMassPercent || this == waterPercent;

  static MeasurementKind fromWire(String wire) =>
      values.firstWhere((k) => k.wire == wire);
}

final class MeasurementValue {
  const MeasurementValue({
    required this.kind,
    required this.value,
    this.name,
    this.unit,
  });

  final MeasurementKind kind;

  /// Stored in cm for length kinds; as typed for custom.
  final double value;

  /// Custom kind only.
  final String? name;
  final String? unit;
}

final class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.measuredAt,
    required this.weightKg,
    required this.bodyFatPercent,
    required this.notes,
    required this.values,
  });

  final String id;
  final ZonedInstant measuredAt;
  final double weightKg;
  final double? bodyFatPercent;
  final String? notes;
  final List<MeasurementValue> values;
}

/// What a caller supplies to create or update a body measurement.
final class BodyMeasurementInput {
  const BodyMeasurementInput({
    required this.measuredAt,
    required this.weightKg,
    this.bodyFatPercent,
    this.notes,
    this.values = const [],
  });

  final ZonedInstant measuredAt;
  final double weightKg;
  final double? bodyFatPercent;
  final String? notes;
  final List<MeasurementValue> values;
}

/// A named, ordered list of exercises with no targets (ROUT-1, sprint 2).
final class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.createdAtMillis,
    required this.exerciseIds,
    this.linkedNext = const {},
  });

  final String id;
  final String name;
  final int createdAtMillis;

  /// In routine order; each exercise at most once; at least one.
  final List<String> exerciseIds;

  /// The exercises linked with the next one as a superset (SSET-1, schema
  /// v7); the groups are derived (`SupersetLinks`).
  final Set<String> linkedNext;
}

/// Where a run item came from (ROUT-8).
enum RunItemSource { routine, added }

/// One item of a routine run (ROUT-5). Done is derived from finished
/// entries, never stored (`RunRules.state`).
final class RunItem {
  const RunItem({
    required this.id,
    required this.position,
    required this.exerciseId,
    required this.originalExerciseId,
    required this.source,
    required this.skipped,
    this.linkedNext = false,
  });

  final String id;
  final int position;

  /// The exercise planned now: the substitute after a swap (ROUT-7).
  final String exerciseId;

  /// The routine's exercise this one replaces, when swapped.
  final String? originalExerciseId;
  final RunItemSource source;
  final bool skipped;

  /// Linked with the next item as a superset (SSET-1), copied from the
  /// routine when the run starts.
  final bool linkedNext;

  bool get swapped => originalExerciseId != null;
}

/// The active workout started from a routine (ROUT-4). At most one.
final class RoutineRun {
  const RoutineRun({
    required this.id,
    required this.routineId,
    required this.startedAt,
    required this.items,
  });

  final String id;

  /// `null` once the routine was deleted during the run.
  final String? routineId;
  final ZonedInstant startedAt;

  /// In run order.
  final List<RunItem> items;
}

/// The active run with what the run screen derives from the entries
/// (ROUT-5, ROUT-10).
final class ActiveRun {
  const ActiveRun({
    required this.run,
    required this.routineName,
    required this.done,
    required this.draftSets,
    required this.lastFinishedAtMillis,
    this.doneSets = const {},
    this.draftDurations = const {},
    this.doneDurations = const {},
    this.doneEntryIds = const {},
    this.doneAtMillis = const {},
  });

  final RoutineRun run;

  /// `null` once the routine was deleted during the run.
  final String? routineName;

  /// Exercise ids of the run with a finished entry since it started.
  final Set<String> done;

  /// Exercise id to set count, for the run's exercises with a draft
  /// ("In progress · {n} sets").
  final Map<String, int> draftSets;

  /// The latest `finishedAt` of those entries (ROUT-10 expiry).
  final int? lastFinishedAtMillis;

  /// For each done exercise, the sets of its latest entry finished since
  /// the start ("5 sets · top 8 × 88 lb").
  final Map<String, List<SetData>> doneSets;

  /// Exercise id to duration, for the run's cardio activities with a
  /// draft (sprint 3, T8: a cardio draft has no sets).
  final Map<String, int> draftDurations;

  /// For each done cardio activity, the duration of its latest session
  /// finished since the start.
  final Map<String, int> doneDurations;

  /// For each done exercise, the id of its latest entry finished since the
  /// start: the session the pencil reopens (sprint 7, RUN-14).
  final Map<String, String> doneEntryIds;

  /// For each done exercise, when that entry was finished: the order of
  /// the done items on the routine page (ROUT-19).
  final Map<String, int> doneAtMillis;

  /// The exercise has a draft (sets, or a cardio duration).
  bool hasDraft(String exerciseId) =>
      draftSets.containsKey(exerciseId) ||
      draftDurations.containsKey(exerciseId);
}

/// The stored record of a finished routine run with at least one exercise
/// done (ROUT-16, schema v3). Keeps the routine's name as it was.
final class RoutineCompletion {
  const RoutineCompletion({
    required this.id,
    required this.routineId,
    required this.routineName,
    required this.startedAtMillis,
    required this.finishedAt,
    this.runId,
    this.rating,
    this.note,
  });

  final String id;

  /// `null` once the routine was deleted.
  final String? routineId;
  final String routineName;

  /// The run's start (UTC ms). Only the finish time carries an offset.
  final int startedAtMillis;

  /// Finish workout, with the offset of that moment. It does not place the
  /// run on a day: its sessions do (CAL-7, Q99).
  final ZonedInstant finishedAt;

  /// The start on the finish's wall clock (the start has no offset of its
  /// own, RATE-8).
  ZonedInstant get startedAt =>
      ZonedInstant(startedAtMillis, finishedAt.offsetMinutes);

  /// The finished run's id, the one its entries carry (HOME-1 (sprint 8));
  /// `null` for completions saved before schema v4.
  final String? runId;

  /// How this run went, 1 to 5 stars (RATE-5); `null` is unrated, never 0.
  final int? rating;

  /// The rating's note (RATE-5), possible without a score; `null` for none.
  final String? note;
}
