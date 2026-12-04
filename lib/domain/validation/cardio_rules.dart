import '../../core/units.dart';
import '../errors.dart';
import '../models/models.dart';
import 'names.dart';
import 'number_input.dart';

/// Rules for cardio fields and session values (CARDIO-3, CARDIO-6). Pure
/// Dart; repositories and the backup importer run them on stored values.
abstract final class CardioRules {
  static const customNameMaxLength = 30;
  static const unitMaxLength = 12;
  static const steps = [0.1, 1.0, 5.0, 10.0];

  /// Sanity ceiling for a session (D-T5): 24 hours.
  static const maxDurationSeconds = 24 * 60 * 60;

  /// The stored ceiling of [preset]: UNIT-5's 9999 in the larger display
  /// unit, so a value typed in km or mi (km/h or mph) always fits.
  static double maxStored(CardioPreset? preset) => switch (preset) {
    CardioPreset.distance => NumberInput.maxValue * UnitConverter.metresPerMile,
    CardioPreset.speed => NumberInput.maxValue * UnitConverter.kmPerMile,
    _ => NumberInput.maxValue + 0.0,
  };

  /// A valid custom field spec, normalised (name and unit trimmed, an empty
  /// unit is none). [takenNameKeys] are the activity's other custom name
  /// keys (`NameRules.key`). Throws [InvalidCardioFieldException].
  static CardioFieldSpec custom({
    required String name,
    String? unit,
    required double step,
    required Set<String> takenNameKeys,
    CardioScope scope = CardioScope.interval,
  }) {
    if (NameRules.validate(name, maxLength: customNameMaxLength) != null) {
      throw const InvalidCardioFieldException('name');
    }
    if (takenNameKeys.contains(NameRules.key(name))) {
      throw const InvalidCardioFieldException('duplicate');
    }
    final u = unit?.trim();
    if (u != null && u.runes.length > unitMaxLength) {
      throw const InvalidCardioFieldException('unit');
    }
    if (!steps.contains(step)) {
      throw const InvalidCardioFieldException('step');
    }
    return CardioFieldSpec.custom(
      name: NameRules.normalize(name),
      unit: u == null || u.isEmpty ? null : u,
      step: step,
      scope: scope,
    );
  }

  static void checkDuration(int seconds) {
    if (seconds < 1 || seconds > maxDurationSeconds) {
      throw const InvalidCardioValueException('duration');
    }
  }

  /// One stored value of [field] (canonical units for presets).
  static void checkValue(CardioField field, double value) {
    if (!value.isFinite || value < 0 || value > maxStored(field.preset)) {
      throw const InvalidCardioValueException('range');
    }
    if ((field.preset?.isWholeNumber ?? false) &&
        value != value.roundToDouble()) {
      throw const InvalidCardioValueException('whole');
    }
  }

  /// A whole session against its activity's [fields].
  /// With intervals (INT-1), each one is at least 1 second, their total is
  /// the session's duration and their values are checked like the
  /// session's.
  static void checkSession(CardioData data, List<CardioField> fields) {
    checkDuration(data.durationSeconds);
    final byId = {for (final f in fields) f.id: f};
    void checkValues(Map<String, double> values) {
      for (final e in values.entries) {
        final field = byId[e.key];
        if (field == null) throw const InvalidCardioValueException('field');
        checkValue(field, e.value);
      }
    }

    checkValues(data.values);
    if (data.intervals.isEmpty) return;
    var total = 0;
    for (final i in data.intervals) {
      checkDuration(i.durationSeconds);
      checkValues(i.values);
      total += i.durationSeconds;
    }
    if (total != data.durationSeconds) {
      throw const InvalidCardioValueException('total');
    }
  }
}

/// Display order of an activity's fields (CARDIO-4): presets in catalog
/// order, then custom fields in creation order (their `position`). The
/// order is derived, so a preset added later (or imported as hidden) still
/// sits in its catalog place.
abstract final class CardioFieldOrder {
  static List<CardioField> sorted(Iterable<CardioField> fields) {
    int rank(CardioField f) => f.preset?.index ?? CardioPreset.values.length;
    return fields.toList()..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.position.compareTo(b.position);
    });
  }
}
