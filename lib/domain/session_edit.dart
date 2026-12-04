import '../core/time.dart';
import '../core/units.dart';
import 'log_rules.dart';
import 'models/models.dart';
import 'unusual_values.dart';
import 'validation/number_input.dart';

/// One set row of the Edit session form (HIST-2) as the user typed it.
///
/// [original] is the stored set the row started from and [originalWeight]
/// the text it was first shown with. An untouched weight keeps its stored
/// kg value, so opening and saving a session never shifts weights entered
/// in the other unit (UNIT-6, UNIT-7).
final class SessionSetInput {
  const SessionSetInput({
    required this.reps,
    this.weight = '',
    this.original,
    this.originalWeight,
  });

  final String reps;
  final String weight;
  final SetData? original;
  final String? originalWeight;

  SessionSetInput copyWith({String? reps, String? weight}) => SessionSetInput(
    reps: reps ?? this.reps,
    weight: weight ?? this.weight,
    original: original,
    originalWeight: originalWeight,
  );
}

/// Per-row problems; both `null` when the row is valid.
typedef SetInputErrors = ({NumberInputError? reps, NumberInputError? weight});

/// Outcome of [SessionEdit.validate]: [sets] when everything is valid.
final class SessionEditResult {
  const SessionEditResult._({
    this.sets,
    this.rowErrors = const [],
    this.noSets = false,
  });

  /// The sets to save, in order; `null` when invalid.
  final List<SetData>? sets;

  /// One entry per row, in order (empty when [noSets]).
  final List<SetInputErrors> rowErrors;

  /// HIST-3: a session cannot be saved without sets.
  final bool noSets;

  bool get isValid => sets != null;
}

/// Rules of the Edit session form (HIST-2, HIST-3, HIST-5, UNIT-5).
abstract final class SessionEdit {
  static final _hold = RegExp(r'^(\d+):([0-5]\d)$');

  /// A time set's text (`0:45`, as `formatHold` writes it and the
  /// typed-time pop-up sets it) in seconds; `null` when it is not one.
  static int? holdSeconds(String text) {
    final m = _hold.firstMatch(text.trim());
    if (m == null) return null;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }

  /// Validates [rows] like the Log screen (LOG-2, LOG-4): reps are whole
  /// numbers ≥ 1 (a timed exercise's rows hold a time of at least 0:01 in
  /// the reps field, TIME-4 (sprint 8)), weights (with Use weight on)
  /// 0..9999 in the display [unit] with up to 2 decimals. With Use weight
  /// off a row keeps the weight it was saved with (TIME-3: hidden, kept).
  static SessionEditResult validate(
    List<SessionSetInput> rows,
    Exercise exercise,
    WeightUnit unit,
  ) {
    if (rows.isEmpty) return const SessionEditResult._(noSets: true);
    final sets = <SetData>[];
    final errors = <SetInputErrors>[];
    var valid = true;
    for (final row in rows) {
      final ParsedNumber<int> reps;
      if (exercise.isTimed) {
        final seconds = holdSeconds(row.reps);
        reps = seconds == null
            ? (value: null, error: NumberInputError.empty)
            : seconds < 1
            ? (value: null, error: NumberInputError.tooSmall)
            : (value: seconds, error: null);
      } else {
        reps = NumberInput.parseInt(row.reps, min: 1);
      }
      NumberInputError? weightError;
      double? weightKg;
      if (!exercise.useWeight) {
        weightKg = row.original?.weightKg;
      } else {
        final original = row.original?.weightKg;
        if (original != null && row.weight.trim() == row.originalWeight) {
          weightKg = original;
        } else {
          final typed = NumberInput.parseDecimal(row.weight);
          weightError = typed.error;
          if (typed.value != null) {
            weightKg = LogRules.typedWeightKg(typed.value!, unit);
          }
        }
      }
      errors.add((reps: reps.error, weight: weightError));
      if (reps.error != null || weightError != null) {
        valid = false;
      } else {
        sets.add(
          exercise.isTimed
              ? SetData.timed(durationSeconds: reps.value!, weightKg: weightKg)
              : SetData(reps: reps.value!, weightKg: weightKg),
        );
      }
    }
    return valid
        ? SessionEditResult._(sets: sets, rowErrors: errors)
        : SessionEditResult._(rowErrors: errors);
  }

  /// The value each row is checked on for an unusual value of [kind]
  /// (WARN-5, WARN-8): its weight in kg (an untouched row keeps its stored
  /// kg), its reps, or its time in seconds; `null` for a field that is not
  /// a valid number yet.
  static List<double?> warnValues(
    List<SessionSetInput> rows,
    UnusualKind kind,
    WeightUnit unit,
  ) => [
    for (final row in rows)
      if (kind == UnusualKind.duration)
        holdSeconds(row.reps)?.toDouble()
      else if (kind != UnusualKind.weight)
        NumberInput.parseInt(row.reps, min: 1).value?.toDouble()
      else if (row.original?.weightKg != null &&
          row.weight.trim() == row.originalWeight)
        row.original!.weightKg
      else
        switch (NumberInput.parseDecimal(row.weight).value) {
          final typed? => LogRules.typedWeightKg(typed, unit),
          null => null,
        },
  ];

  /// The first unusual set of the form (WARN-8), each of the exercise's
  /// kinds against its own reference (WARN-5: a timed exercise with a
  /// weight checks the time and the weight). The first unusual row wins;
  /// within a row the kinds go in [UnusualValues.kindsFor] order (the time
  /// first). `null` when nothing is unusual.
  static ({int index, UnusualWarning warning, UnusualKind kind})? firstWarning(
    List<SessionSetInput> rows,
    Exercise exercise,
    WeightUnit unit,
    Map<UnusualKind, UnusualReference> references,
  ) {
    ({int index, UnusualWarning warning, UnusualKind kind})? first;
    for (final kind in UnusualValues.kindsFor(exercise)) {
      final found = UnusualValues.firstUnusual(
        warnValues(rows, kind, unit),
        references[kind],
        kind,
      );
      if (found != null && (first == null || found.index < first.index)) {
        first = (index: found.index, warning: found.warning, kind: kind);
      }
    }
    return first;
  }

  /// A new row for "+ Add set": a copy of the last row's values, so a
  /// similar set is quick to add (as the Log steppers keep their values,
  /// LOG-3); empty when there are no rows.
  static SessionSetInput newRow(List<SessionSetInput> rows) => rows.isEmpty
      ? const SessionSetInput(reps: '')
      : SessionSetInput(reps: rows.last.reps, weight: rows.last.weight);

  /// Whether the form differs from what was loaded (HIST-5).
  static bool isDirty({
    required ZonedInstant initialAt,
    required ZonedInstant at,
    required List<SessionSetInput> initialRows,
    required List<SessionSetInput> rows,
  }) {
    if (initialAt.utcMillis != at.utcMillis ||
        initialAt.offsetMinutes != at.offsetMinutes) {
      return true;
    }
    if (initialRows.length != rows.length) return true;
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].reps.trim() != initialRows[i].reps.trim() ||
          rows[i].weight.trim() != initialRows[i].weight.trim()) {
        return true;
      }
    }
    return false;
  }
}
