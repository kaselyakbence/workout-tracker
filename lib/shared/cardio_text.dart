import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../core/formatters.dart';
import '../core/strings.dart';
import '../core/units.dart';
import '../data/providers.dart';
import '../domain/cardio.dart';
import '../domain/models/models.dart';
import '../domain/validation/cardio_rules.dart';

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
    if (v != null && r.average) {
      return (label: name(f), value: average(f, v));
    }
    return (label: name(f), value: v == null ? Strings.noValue : value(f, v));
  }

  /// An interval average (INT-7): one decimal, its unit, "avg":
  /// `9.4 avg`, `8.3 km/h avg`.
  String average(CardioField f, double stored) {
    final n = numbers.decimal(
      CardioUnits.toDisplayAverage(f, stored, distance),
    );
    final u = unit(f);
    return Strings.averageValue(u == null ? n : '$n $u');
  }

  /// One interval's values for its row (INT-3): `Level 6`, `Speed 8.5
  /// km/h`, in display order.
  List<String> intervalValues(
    CardioInterval interval,
    List<CardioField> fields,
  ) => [
    for (final f in CardioFieldOrder.sorted(fields))
      if (interval.values[f.id] case final v?) '${name(f)} ${value(f, v)}',
  ];

  /// One interval row: `01:00 · Level 6` (INT-3).
  String intervalRow(CardioInterval interval, List<CardioField> fields) =>
      Strings.intervalRow(
        CardioDuration.format(interval.durationSeconds),
        intervalValues(interval, fields),
      );
}

/// [CardioText] in the current locale and distance unit.
final cardioTextProvider = Provider<CardioText>(
  (ref) => CardioText(
    ref.watch(numberFormatterProvider),
    ref.watch(currentSettingsProvider).distanceUnit,
  ),
);
