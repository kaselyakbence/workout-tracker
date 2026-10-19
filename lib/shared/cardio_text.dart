import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../core/formatters.dart';
import '../core/strings.dart';
import '../core/units.dart';
import '../data/providers.dart';
import '../domain/cardio.dart';
import '../domain/models/models.dart';

/// How cardio fields and values read (CARDIO-3, CARDIO-14): preset names
/// and units from [Strings], custom ones as typed, values in the shown
/// unit through [NumberFormatter].
final class CardioText {
  const CardioText(this.numbers, this.distance);

  final NumberFormatter numbers;
  final DistanceUnit distance;

  /// `Calories`, `Floors`.
  String name(CardioField f) =>
      f.preset == null ? f.name ?? '' : Strings.cardioPreset(f.preset!);

  /// `kcal`, `km/h`, a custom unit, or `null` (Level, a custom field
  /// without one).
  String? unit(CardioField f) {
    final preset = f.preset;
    if (preset == null) return f.unit;
    final u = CardioUnits.of(preset, distance);
    return u == null ? null : Strings.cardioUnit(u);
  }

  /// The Log card label (wireframe 29): `Calories (kcal)`, `Level`.
  String label(CardioField f) {
    final u = unit(f);
    return u == null ? name(f) : '${name(f)} ($u)';
  }

  /// A stored value as a shown number: `5.2`, `280`.
  String number(CardioField f, double stored) =>
      numbers.decimal(CardioUnits.toDisplay(f, stored, distance));

  /// A stored value with its unit (CARDIO-8): `280 kcal`, `52 floors`, `8`.
  String value(CardioField f, double stored) {
    final u = unit(f);
    final n = number(f, stored);
    return u == null ? n : '$n $u';
  }

  /// One row of a session: the label and its value (`–` when empty).
  ({String label, String value}) row(CardioRow r) {
    final f = r.field;
    if (f == null) {
      return (
        label: Strings.fieldDuration,
        value: CardioDuration.format(r.seconds ?? 0),
      );
    }
    final v = r.value;
    return (label: name(f), value: v == null ? Strings.noValue : value(f, v));
  }
}

/// [CardioText] in the current locale and distance unit.
final cardioTextProvider = Provider<CardioText>(
  (ref) => CardioText(
    ref.watch(numberFormatterProvider),
    ref.watch(currentSettingsProvider).distanceUnit,
  ),
);
