import '../core/units.dart';
import 'body_metrics.dart';
import 'models/models.dart';
import 'validation/number_input.dart';

/// One measurement of an entry, Weight not included: the metric and its
/// value as stored (cm for lengths, percents and custom values as typed).
typedef StoredMeasurement = ({BodyMetric metric, double value});

/// The cards of a weight entry (FIX-62, BODY-8 to BODY-14). Values are the
/// stored ones; `null` is a card at "–", which is never saved. Nothing here
/// estimates a value.
abstract final class BodyCards {
  /// A new entry opens with what was saved in any of the last 3 (BODY-11).
  static const openingEntries = 3;

  /// The built-in measurements beside Weight, in card order (BODY-11).
  static const builtIn = [
    BodyMetric.bodyFat,
    BodyMetric(BodyMetricKind.muscleMass),
    BodyMetric(BodyMetricKind.water),
    BodyMetric(BodyMetricKind.waist),
    BodyMetric(BodyMetricKind.chest),
  ];

  /// Card order (BODY-11): the built-in ones as listed, then the custom
  /// ones by name, then by unit.
  static int compare(BodyMetric a, BodyMetric b) {
    if (a.kind != b.kind) return a.kind.index.compareTo(b.kind.index);
    final name = (a.name ?? '').toLowerCase().compareTo(
      (b.name ?? '').toLowerCase(),
    );
    return name != 0 ? name : (a.unit ?? '').compareTo(b.unit ?? '');
  }

  /// What [entry] has beside Weight, in card order. An old entry that holds
  /// the same measurement twice keeps both (A158), in their stored order.
  static List<StoredMeasurement> stored(BodyMeasurement entry) {
    final all = <StoredMeasurement>[
      if (entry.bodyFatPercent case final fat?)
        (metric: BodyMetric.bodyFat, value: fat),
      for (final v in entry.values) (metric: BodyMetric.of(v), value: v.value),
    ];
    // List.sort is not stable: equal metrics keep their order by index.
    final order = [for (var i = 0; i < all.length; i++) i]
      ..sort((a, b) {
        final c = compare(all[a].metric, all[b].metric);
        return c != 0 ? c : a.compareTo(b);
      });
    return [for (final i in order) all[i]];
  }

  /// The cards beside Weight that a new entry opens with (BODY-11): every
  /// measurement saved in any of the last 3 of [entries], in card order. A
  /// custom one is written as in the newest of them.
  static List<BodyMetric> opening(Iterable<BodyMeasurement> entries) =>
      _metrics(_newestFirst(entries).take(openingEntries));

  /// The measurements offered as chips (BODY-11): the built-in ones and the
  /// custom ones of [entries] and [added] (typed into this form) that have
  /// no card in [shown].
  static List<BodyMetric> chips(
    Iterable<BodyMeasurement> entries,
    Iterable<BodyMetric> shown, {
    Iterable<BodyMetric> added = const [],
  }) {
    final cards = shown.toSet();
    final all = {...builtIn, ...added, ..._metrics(_newestFirst(entries))};
    return all.where((m) => !cards.contains(m)).toList()..sort(compare);
  }

  /// "Last" (BODY-12): the stored value of the most recent of [entries]
  /// that has [metric], or `null` when it was never saved. In Edit entry
  /// only entries [before] the edited one count (BODY-14).
  static double? last(
    BodyMetric metric,
    Iterable<BodyMeasurement> entries, {
    BodyMeasurement? before,
  }) {
    // One pass, without sorting: the form asks for every card on each build.
    BodyMeasurement? newest;
    double? value;
    for (final e in entries) {
      if (before != null && BodyMetrics.chronological(e, before) >= 0) continue;
      if (newest != null && BodyMetrics.chronological(e, newest) < 0) continue;
      final saved = _valueOf(e, metric);
      if (saved == null) continue;
      newest = e;
      value = saved;
    }
    return value;
  }

  static double? _valueOf(BodyMeasurement entry, BodyMetric metric) {
    if (metric.kind == BodyMetricKind.bodyFat) return entry.bodyFatPercent;
    for (final v in entry.values) {
      if (BodyMetric.of(v) == metric) return v.value;
    }
    return null;
  }

  /// The rows of [count] cards, Weight (index 0) included (BODY-10): two in
  /// a row; with an odd number Weight has the first row for itself.
  static List<List<int>> rows(int count) => [
    if (count.isOdd) [0],
    for (var i = count.isOdd ? 1 : 0; i < count; i += 2) [i, i + 1],
  ];

  // ---- values ----

  /// The number a card shows for a [stored] value: in the display unit,
  /// with 2 decimals (UNIT-7, UNIT-8).
  static double shown(BodyMetric metric, double stored, WeightUnit unit) =>
      roundHalfUp(
        metric.kind == BodyMetricKind.weight
            ? UnitConverter.kgToDisplay(stored, unit)
            : metric.kind.isLength
            ? UnitConverter.cmToDisplay(stored, unit)
            : stored,
      );

  /// The largest number a card takes (BODY-8): 100 for a percentage. A
  /// length is stored in cm, which has the same limit as any typed value.
  static double maxShown(BodyMetric metric, WeightUnit unit) =>
      metric.kind.isPercent
      ? BodyMetrics.maxPercent
      : metric.kind.isLength
      ? UnitConverter.cmToDisplay(
          NumberInput.maxValue + 0.0,
          unit,
        ).floorToDouble()
      : NumberInput.maxValue + 0.0;

  /// The value to store for the number [number] on the card. When one of
  /// [keep] shows as that number, it is that stored value: an untouched or
  /// confirmed value never changes by rounding (UNIT-6, BODY-14).
  static double toStored(
    BodyMetric metric,
    double number,
    WeightUnit unit, {
    Iterable<double?> keep = const [],
  }) {
    for (final k in keep) {
      if (k != null && shown(metric, k, unit) == number) return k;
    }
    return switch (metric.kind) {
      BodyMetricKind.weight => UnitConverter.displayToKg(number, unit),
      BodyMetricKind.waist ||
      BodyMetricKind.chest => UnitConverter.displayToCm(number, unit),
      _ => number,
    };
  }

  /// − and + (BODY-8, BODY-12): 1 in the display unit, within the limits.
  /// From "–" they start from [last]; without one + gives 1 and − stays at
  /// "–".
  static double? step(
    BodyMetric metric,
    double? value,
    int direction,
    WeightUnit unit, {
    double? last,
    Iterable<double?> keep = const [],
  }) {
    final from = value ?? last;
    if (from == null) return direction > 0 ? toStored(metric, 1, unit) : null;
    final number = roundHalfUp(shown(metric, from, unit) + direction.sign);
    return toStored(
      metric,
      number.clamp(0, maxShown(metric, unit)).toDouble(),
      unit,
      // The entry's own number before the older entry's: both can show as the
      // same one.
      keep: [value, ...keep, last],
    );
  }

  /// A typed value in the display unit (UNIT-5): above 0 for Weight, else
  /// from 0 up to [maxShown].
  static ParsedNumber<double> parse(
    BodyMetric metric,
    String raw,
    WeightUnit unit,
  ) => metric.kind == BodyMetricKind.weight
      ? BodyMetrics.parseWeight(raw)
      : NumberInput.parseDecimal(raw, max: maxShown(metric, unit));

  // ---- saving ----

  /// [cards] as the fields of an entry. The caller leaves out the cards at
  /// "–" (BODY-12).
  static ({double? bodyFatPercent, List<MeasurementValue> values}) toFields(
    Iterable<StoredMeasurement> cards,
  ) {
    double? fat;
    final values = <MeasurementValue>[];
    for (final (:metric, :value) in cards) {
      final kind = metric.measurementKind;
      if (kind == null) {
        fat = value;
      } else {
        values.add(
          MeasurementValue(
            kind: kind,
            value: value,
            name: metric.name,
            unit: metric.unit,
          ),
        );
      }
    }
    return (bodyFatPercent: fat, values: values);
  }

  /// Whether saving [cards] would change what [entry] has beside Weight
  /// (DISC-1).
  static bool differs(BodyMeasurement entry, List<StoredMeasurement> cards) {
    final before = stored(entry);
    if (before.length != cards.length) return true;
    for (var i = 0; i < cards.length; i++) {
      if (before[i] != cards[i]) return true;
    }
    return false;
  }

  static List<BodyMeasurement> _newestFirst(
    Iterable<BodyMeasurement> entries,
  ) => [...entries]..sort((a, b) => BodyMetrics.chronological(b, a));

  static List<BodyMetric> _metrics(Iterable<BodyMeasurement> entries) => {
    for (final e in entries)
      for (final m in stored(e)) m.metric,
  }.toList()..sort(compare);
}
