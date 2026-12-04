import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/unusual_values.dart';

/// Which reference: an exercise's (strength or cardio), with the session
/// being edited left out (WARN-4, WARN-8).
typedef UnusualReferenceKey = ({String exerciseId, String? excludeEntryId});

/// The references of WARN-4 for one exercise, live, by what it checks
/// (`UnusualValues.kindsFor`): from its finished sessions (the heaviest
/// set, the most reps, the longest hold, or a cardio session's total
/// duration). A kind with fewer than 3 sessions is absent.
final unusualReferenceProvider = StreamProvider.autoDispose
    .family<Map<UnusualKind, UnusualReference>, UnusualReferenceKey>(
      (ref, key) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(key.exerciseId)
          .map((sessions) {
            if (sessions.isEmpty) return const {};
            final exercise = sessions.first.exercise;
            final out = <UnusualKind, UnusualReference>{};
            for (final kind in UnusualValues.kindsFor(exercise)) {
              final r = exercise.type.isStrength
                  ? UnusualValues.strengthReference(
                      sessions,
                      kind,
                      excludeEntryId: key.excludeEntryId,
                    )
                  : UnusualValues.cardioReference(
                      sessions,
                      excludeEntryId: key.excludeEntryId,
                    );
              if (r != null) out[kind] = r;
            }
            return out;
          }),
    );

/// The body weight reference (WARN-6), the entry being edited left out.
final bodyWeightReferenceProvider = StreamProvider.autoDispose
    .family<UnusualReference?, String?>(
      (ref, excludeId) => ref
          .watch(bodyMeasurementRepositoryProvider)
          .watchAll()
          .map(
            (all) =>
                UnusualValues.bodyWeightReference(all, excludeId: excludeId),
          ),
    );

/// The warning sentence of WARN-2: "That’s far above your usual 60 kg.
/// Check the weight.", or with [setNumber] "Set 3 is far above ..."
/// (WARN-8). Weights read in [unit], the unit the user sees (WARN-10).
/// A cardio duration reads in whole minutes (A110); a [timeSet]'s hold
/// in m:ss, as the Time card shows it ("your usual 0:45").
String unusualMessage(
  UnusualWarning warning,
  UnusualKind kind, {
  required NumberFormatter numbers,
  required WeightUnit unit,
  int? setNumber,
  bool timeSet = false,
  bool cardioTotal = false,
}) {
  final usual = switch (kind) {
    UnusualKind.weight ||
    UnusualKind.bodyWeight => numbers.usualWeight(warning.usual, unit),
    UnusualKind.reps => Strings.usualReps(warning.usual.round()),
    UnusualKind.duration when timeSet => formatHold(warning.usual.round()),
    UnusualKind.duration => Strings.usualMinutes(
      (warning.usual / 60).round().clamp(1, 1 << 30),
    ),
  };
  final check = switch (kind) {
    UnusualKind.weight || UnusualKind.bodyWeight => Strings.warnCheckWeight,
    UnusualKind.reps => Strings.warnCheckReps,
    UnusualKind.duration => Strings.warnCheckDuration,
  };
  final high = warning.direction == UnusualDirection.high;
  // WARN-7 in the Whole session sheet (board 159).
  if (cardioTotal) return Strings.warnTotalLine(high: high, usual: usual);
  return setNumber == null
      ? Strings.warnLine(high: high, usual: usual, check: check)
      : Strings.warnSetLine(setNumber, high: high, usual: usual, check: check);
}
