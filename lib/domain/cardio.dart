import '../core/time.dart';
import '../core/units.dart';
import 'cardio_intervals.dart';
import 'graph_series.dart';
import 'models/models.dart';
import 'validation/cardio_rules.dart';
import 'validation/number_input.dart';

/// A cardio session's duration as shown and typed (CARDIO-5): `MM:SS`, or
/// `H:MM:SS` from one hour; minus and plus change it by one minute.
abstract final class CardioDuration {
  static const _maxSeconds = CardioRules.maxDurationSeconds;

  static String format(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    final h = s ~/ 3600;
    final mm = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$mm:$ss';
    return '$mm:$ss';
  }

  /// The characters a typed duration may contain (`mm:ss`, `h:mm:ss`, or
  /// plain minutes).
  static const allowedChars = '[0-9:]';

  static final _minutes = RegExp(r'^\d+$');
  static final _parts = RegExp(r'^(\d+):(\d{1,2})(?::(\d{1,2}))?$');

  /// Accepts `mm:ss`, `h:mm:ss` or plain minutes (CARDIO-5). Seconds and
  /// (with hours) minutes must be under 60; the total at most 24 hours.
  static ParsedNumber<int> parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return (value: null, error: NumberInputError.empty);
    if (text.startsWith('-')) {
      return (value: null, error: NumberInputError.negative);
    }
    int? seconds;
    if (_minutes.hasMatch(text)) {
      seconds = int.parse(text) * 60;
    } else if (_parts.firstMatch(text) case final m?) {
      final a = int.parse(m.group(1)!);
      final b = int.parse(m.group(2)!);
      final c = m.group(3) == null ? null : int.parse(m.group(3)!);
      if (c == null) {
        if (b < 60) seconds = a * 60 + b;
      } else if (b < 60 && c < 60) {
        seconds = a * 3600 + b * 60 + c;
      }
    }
    if (seconds == null) {
      return (value: null, error: NumberInputError.invalid);
    }
    if (seconds > _maxSeconds) {
      return (value: null, error: NumberInputError.tooLarge);
    }
    return (value: seconds, error: null);
  }

  /// [seconds] ± [minutes] minutes, kept within 0..24 h.
  static int step(int seconds, int minutes) =>
      (seconds + minutes * 60).clamp(0, _maxSeconds);
}

/// The unit a preset field is shown in (CARDIO-3, CARDIO-14). Level has
/// none; custom fields show their own text.
enum CardioUnit { km, mi, kmh, mph, percent, bpm, kcal }

/// Conversions between a field's stored value (metres, km/h, as typed)
/// and the value shown (CARDIO-3, CARDIO-14). Shown values are rounded to
/// 2 decimals (UNIT-4), so a distance typed in mi reads back the same.
abstract final class CardioUnits {
  static CardioUnit? of(CardioPreset preset, DistanceUnit distance) =>
      switch (preset) {
        CardioPreset.distance =>
          distance == DistanceUnit.km ? CardioUnit.km : CardioUnit.mi,
        CardioPreset.speed =>
          distance == DistanceUnit.km ? CardioUnit.kmh : CardioUnit.mph,
        CardioPreset.incline => CardioUnit.percent,
        CardioPreset.level => null,
        CardioPreset.heart => CardioUnit.bpm,
        CardioPreset.calories => CardioUnit.kcal,
      };

  static double _factor(CardioField field, DistanceUnit distance) =>
      switch ((field.preset, distance)) {
        (CardioPreset.distance, DistanceUnit.km) => 1000,
        (CardioPreset.distance, DistanceUnit.mi) => UnitConverter.metresPerMile,
        (CardioPreset.speed, DistanceUnit.mi) => UnitConverter.kmPerMile,
        _ => 1,
      };

  static double toDisplay(
    CardioField field,
    double stored,
    DistanceUnit distance,
  ) => roundHalfUp(stored / _factor(field, distance));

  /// An interval average as shown (INT-7, "9.4 avg"): one decimal.
  static double toDisplayAverage(
    CardioField field,
    double stored,
    DistanceUnit distance,
  ) => roundHalfUp(stored / _factor(field, distance), 1);

  static double toStored(
    CardioField field,
    double shown,
    DistanceUnit distance,
  ) => shown * _factor(field, distance);
}

/// A typed field value: the shown number, or [cleared] for an empty
/// input (the field then has no value, CARDIO-6), or an error.
typedef CardioValueInput = ({
  double? value,
  NumberInputError? error,
  bool cleared,
});

/// Rules of the cardio Log screen (CARDIO-5 to CARDIO-7). Values are kept
/// stored (canonical units) and stepped in the shown unit.
abstract final class CardioLog {
  static const _max = NumberInput.maxValue;

  /// What the Log screen opens with (CARDIO-6): the draft as it is; else
  /// the most recent finished session's duration and its values for the
  /// visible fields; else `00:00` and empty fields.
  static CardioData prefill({
    required List<CardioField> fields,
    CardioData? draft,
    CardioData? last,
  }) {
    if (draft != null) return draft;
    if (last == null) return const CardioData(durationSeconds: 0);
    final visible = {
      for (final f in fields)
        if (!f.hidden) f.id,
    };
    return CardioData(
      durationSeconds: last.durationSeconds,
      values: {
        for (final e in last.values.entries)
          if (visible.contains(e.key)) e.key: e.value,
      },
    );
  }

  /// Whether [field] takes whole numbers only (level, heart rate).
  static bool isWholeNumber(CardioField field) =>
      field.preset?.isWholeNumber ?? false;

  /// The characters a typed value of [field] may contain (UNIT-5: either
  /// decimal separator).
  static String allowedChars(CardioField field) =>
      isWholeNumber(field) ? '[0-9]' : '[0-9.,]';

  /// The plus/minus step of [field], in its shown unit.
  static double stepOf(CardioField field) =>
      field.preset?.step ?? field.step ?? 1;

  /// [stored] ± one step in the shown unit, kept within 0..9999 of it. An
  /// empty field starts at one step with plus and stays empty with minus.
  static double? stepValue(
    CardioField field,
    double? stored,
    int delta,
    DistanceUnit distance,
  ) {
    final step = stepOf(field);
    final double next;
    if (stored == null) {
      if (delta < 0) return null;
      next = step;
    } else {
      final shown = CardioUnits.toDisplay(field, stored, distance);
      next = roundHalfUp(shown + delta * step).clamp(0, _max).toDouble();
    }
    return CardioUnits.toStored(field, next, distance);
  }

  /// A typed value in the shown unit (UNIT-5): whole numbers for heart
  /// rate, else up to 2 decimals. Empty input clears the field.
  static CardioValueInput parseValue(CardioField field, String raw) {
    if (raw.trim().isEmpty) return (value: null, error: null, cleared: true);
    if (field.preset?.isWholeNumber ?? false) {
      final r = NumberInput.parseInt(raw);
      return (value: r.value?.toDouble(), error: r.error, cleared: false);
    }
    final r = NumberInput.parseDecimal(raw);
    return (value: r.value, error: r.error, cleared: false);
  }

  /// Finish exercise needs a duration of at least 1 second (CARDIO-7).
  static bool canFinish(int seconds) => seconds >= 1;

  /// What a draft save writes (CARDIO-6, CARDIO-7): `null` under one
  /// second (no draft), else the duration and the visible fields' values.
  static CardioData? toSave(CardioData current, List<CardioField> fields) {
    if (!canFinish(current.durationSeconds)) return null;
    final visible = {
      for (final f in fields)
        if (!f.hidden) f.id,
    };
    return CardioData(
      durationSeconds: current.durationSeconds,
      values: {
        for (final e in current.values.entries)
          if (visible.contains(e.key)) e.key: e.value,
      },
    );
  }
}

/// One label/value row of a cardio session: the duration ([field] `null`,
/// [seconds] set) or a field and its stored [value] (`null` = none).
final class CardioRow {
  const CardioRow.duration(int this.seconds)
    : field = null,
      value = null,
      average = false;
  const CardioRow.field(
    CardioField this.field,
    this.value, {
    this.average = false,
  }) : seconds = null;

  final CardioField? field;
  final int? seconds;
  final double? value;

  /// The value is the duration-weighted average of several intervals
  /// (INT-7): shown with one decimal and "avg".
  final bool average;
}

/// The stacked rows of a session (CARDIO-7, CARDIO-8).
abstract final class CardioRows {
  /// Duration (the total) first, then the fields in display order with
  /// their totals and averages (INT-7). Hidden fields appear only with a
  /// value; visible ones always, unless [withEmpty] is off (Home, the
  /// draft banner and sheet show values only).
  static List<CardioRow> of(
    CardioData data,
    List<CardioField> fields, {
    bool withEmpty = true,
  }) {
    final values = CardioSummary.values(data, fields);
    return [
      CardioRow.duration(data.durationSeconds),
      for (final f in CardioFieldOrder.sorted(fields))
        if (values[f.id] != null || (withEmpty && !f.hidden))
          CardioRow.field(
            f,
            values[f.id],
            average: CardioSummary.isAverage(data, f),
          ),
    ];
  }
}

/// A cardio graph metric (CARDIO-9): the duration or one field.
final class CardioMetric {
  const CardioMetric.duration() : field = null;
  const CardioMetric.field(CardioField this.field);

  final CardioField? field;

  bool get isDuration => field == null;

  @override
  bool operator ==(Object other) =>
      other is CardioMetric && other.field?.id == field?.id;

  @override
  int get hashCode => field?.id.hashCode ?? 0;

  @override
  String toString() => 'CardioMetric(${field?.id ?? 'duration'})';
}

/// Cardio graph data (CARDIO-9): one point per session, GRAPH-2 to
/// GRAPH-7 otherwise.
abstract final class CardioGraph {
  /// Duration, then one chip per visible field.
  static List<CardioMetric> metrics(List<CardioField> fields) => [
    const CardioMetric.duration(),
    for (final f in CardioFieldOrder.sorted(fields))
      if (!f.hidden) CardioMetric.field(f),
  ];

  /// Points for [metric] from finished sessions (any order) with local
  /// dates in `[from, to]`: minutes for the duration, else the field's
  /// shown value; sessions without a value are skipped.
  static GraphSeries build(
    Iterable<EntryDetail> entries,
    CardioMetric metric, {
    required LocalDate from,
    required LocalDate to,
    required DistanceUnit distanceUnit,
  }) {
    final inRange = [
      for (final e in entries)
        if (e.entry.durationSeconds != null &&
            e.entry.performedAt.localDate.compareTo(from) >= 0 &&
            e.entry.performedAt.localDate.compareTo(to) <= 0)
          e,
    ]..sort(_chronological);
    final points = <GraphPoint>[];
    for (final e in inRange) {
      final field = metric.field;
      final double? value;
      if (field == null) {
        value = roundHalfUp(e.entry.durationSeconds! / 60);
      } else {
        // INT-8: the History card's numbers (totals and averages).
        final data = e.cardio!;
        final stored = CardioSummary.values(data, e.cardioFields)[field.id];
        value = stored == null
            ? null
            : CardioSummary.isAverage(data, field)
            ? CardioUnits.toDisplayAverage(field, stored, distanceUnit)
            : CardioUnits.toDisplay(field, stored, distanceUnit);
      }
      if (value != null) {
        points.add((date: e.entry.performedAt.localDate, value: value));
      }
    }
    if (points.isEmpty) return const GraphSeries(points: [], scale: null);
    final values = [for (final p in points) p.value];
    return GraphSeries(
      points: points,
      scale: GraphBuilder.niceScale(
        values.reduce((a, b) => a < b ? a : b),
        values.reduce((a, b) => a > b ? a : b),
      ),
    );
  }

  static int _chronological(EntryDetail a, EntryDetail b) {
    final t = a.entry.performedAt.utcMillis.compareTo(
      b.entry.performedAt.utcMillis,
    );
    return t != 0 ? t : a.entry.id.compareTo(b.entry.id);
  }
}

/// A custom field as edited in New or Edit cardio activity (CARDIO-10):
/// [id] is the stored field's, `null` for one added in this edit; [on] is
/// its chip (off = hidden, or not created when new).
final class CustomFieldEdit {
  const CustomFieldEdit({
    this.id,
    required this.name,
    this.unit,
    required this.step,
    this.on = true,
    this.scope = CardioScope.interval,
  });

  final String? id;
  final String name;
  final String? unit;
  final double step;
  final bool on;

  /// How it counts (INT-6, board 163).
  final CardioScope scope;

  CustomFieldEdit copyWith({
    String? name,
    String? unit,
    bool clearUnit = false,
    double? step,
    bool? on,
    CardioScope? scope,
  }) => CustomFieldEdit(
    id: id,
    name: name ?? this.name,
    unit: clearUnit ? null : unit ?? this.unit,
    step: step ?? this.step,
    on: on ?? this.on,
    scope: scope ?? this.scope,
  );
}

/// One write Save changes makes to an activity's fields (CARDIO-10).
sealed class CardioFieldOp {
  const CardioFieldOp();
}

final class SetPresetEnabled extends CardioFieldOp {
  const SetPresetEnabled(this.preset, {required this.enabled});
  final CardioPreset preset;
  final bool enabled;

  @override
  bool operator ==(Object other) =>
      other is SetPresetEnabled &&
      other.preset == preset &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(preset, enabled);

  @override
  String toString() => 'SetPresetEnabled($preset, $enabled)';
}

final class AddCustomField extends CardioFieldOp {
  const AddCustomField({
    required this.name,
    this.unit,
    required this.step,
    this.scope = CardioScope.interval,
  });
  final String name;
  final String? unit;
  final double step;
  final CardioScope scope;

  @override
  bool operator ==(Object other) =>
      other is AddCustomField &&
      other.name == name &&
      other.unit == unit &&
      other.step == step &&
      other.scope == scope;

  @override
  int get hashCode => Object.hash(name, unit, step, scope);

  @override
  String toString() => 'AddCustomField($name, $unit, $step, $scope)';
}

final class UpdateCustomField extends CardioFieldOp {
  const UpdateCustomField(
    this.fieldId, {
    required this.name,
    this.unit,
    required this.step,
    this.scope = CardioScope.interval,
  });
  final String fieldId;
  final String name;
  final String? unit;
  final double step;
  final CardioScope scope;

  @override
  bool operator ==(Object other) =>
      other is UpdateCustomField &&
      other.fieldId == fieldId &&
      other.name == name &&
      other.unit == unit &&
      other.step == step &&
      other.scope == scope;

  @override
  int get hashCode => Object.hash(fieldId, name, unit, step, scope);

  @override
  String toString() =>
      'UpdateCustomField($fieldId, $name, $unit, $step, $scope)';
}

final class SetFieldHidden extends CardioFieldOp {
  const SetFieldHidden(this.fieldId, {required this.hidden});
  final String fieldId;
  final bool hidden;

  @override
  bool operator ==(Object other) =>
      other is SetFieldHidden &&
      other.fieldId == fieldId &&
      other.hidden == hidden;

  @override
  int get hashCode => Object.hash(fieldId, hidden);

  @override
  String toString() => 'SetFieldHidden($fieldId, $hidden)';
}

/// What the Fields to log group saves (CARDIO-4, CARDIO-10). Fields are
/// never deleted: turning one off hides it.
abstract final class CardioFieldEdits {
  /// The writes that turn [before] into the edited state: presets in
  /// catalog order, then each custom field (update, then hide or show),
  /// then the new custom fields that are on.
  static List<CardioFieldOp> changes({
    required List<CardioField> before,
    required Set<CardioPreset> presetsOn,
    required List<CustomFieldEdit> customs,
  }) {
    final ops = <CardioFieldOp>[];
    final turnedOff = <CardioFieldOp>[];
    for (final p in CardioPreset.values) {
      final stored = before.where((f) => f.preset == p).firstOrNull;
      final wasOn = stored != null && !stored.hidden;
      final isOn = presetsOn.contains(p);
      if (isOn && !wasOn) ops.add(SetPresetEnabled(p, enabled: true));
      if (!isOn && wasOn) turnedOff.add(SetPresetEnabled(p, enabled: false));
    }
    ops.addAll(turnedOff);
    final byId = {for (final f in before) f.id: f};
    for (final c in customs) {
      final stored = c.id == null ? null : byId[c.id];
      if (stored == null) continue;
      if (stored.name != c.name ||
          stored.unit != c.unit ||
          stored.step != c.step ||
          stored.scope != c.scope) {
        ops.add(
          UpdateCustomField(
            stored.id,
            name: c.name,
            unit: c.unit,
            step: c.step,
            scope: c.scope,
          ),
        );
      }
      if (stored.hidden == c.on) {
        ops.add(SetFieldHidden(stored.id, hidden: !c.on));
      }
    }
    for (final c in customs) {
      if (c.id == null && c.on) {
        ops.add(
          AddCustomField(
            name: c.name,
            unit: c.unit,
            step: c.step,
            scope: c.scope,
          ),
        );
      }
    }
    return ops;
  }

  /// A new activity's fields (New cardio activity): the presets that are
  /// on in catalog order, then the custom fields that are on.
  static List<CardioFieldSpec> specs({
    required Set<CardioPreset> presetsOn,
    required List<CustomFieldEdit> customs,
  }) => [
    for (final p in CardioPreset.values)
      if (presetsOn.contains(p)) CardioFieldSpec.preset(p),
    for (final c in customs)
      if (c.on)
        CardioFieldSpec.custom(
          name: c.name,
          unit: c.unit,
          step: c.step,
          scope: c.scope,
        ),
  ];
}

/// One field of the cardio Edit session form as typed: [initialText] and
/// [stored] are what it opened with, so an untouched value keeps its exact
/// stored number (a distance in mi never drifts, UNIT-7).
typedef CardioFieldInput = ({
  CardioField field,
  String text,
  String initialText,
  double? stored,
});

/// Rules of Edit session for a cardio entry (CARDIO-8, INT-9, board 162).
abstract final class CardioSessionEdit {
  /// Typed values of [fields] in stored units, and the errors by field id.
  /// An untouched value keeps its exact stored number (UNIT-7); an empty
  /// one has no value.
  static ({Map<String, double> values, Map<String, NumberInputError> errors})
  parseInputs(List<CardioFieldInput> fields, DistanceUnit distanceUnit) {
    final errors = <String, NumberInputError>{};
    final values = <String, double>{};
    for (final f in fields) {
      if (f.text.trim() == f.initialText.trim()) {
        if (f.stored != null) values[f.field.id] = f.stored!;
        continue;
      }
      final r = CardioLog.parseValue(f.field, f.text);
      if (r.error != null) {
        errors[f.field.id] = r.error!;
      } else if (r.value != null) {
        values[f.field.id] = CardioUnits.toStored(
          f.field,
          r.value!,
          distanceUnit,
        );
      }
    }
    return (values: values, errors: errors);
  }

  /// The interval columns (INT-9): the visible per-interval fields, and
  /// any other field one of the session's intervals has a value for (a
  /// hidden field, or one whose scope changed since, INT-6).
  static List<CardioField> intervalFields(
    List<CardioField> fields,
    CardioData data,
  ) {
    final used = {
      for (final i in CardioSummary.intervalsOf(data, fields)) ...i.values.keys,
    };
    return [
      for (final f in CardioFieldOrder.sorted(fields))
        if ((!f.hidden && f.scope == CardioScope.interval) ||
            used.contains(f.id))
          f,
    ];
  }

  /// The WHOLE SESSION group (INT-9): the visible whole-session fields,
  /// and any other field the session holds a whole-session value for.
  static List<CardioField> sessionFields(
    List<CardioField> fields,
    CardioData data,
  ) {
    final used = CardioSummary.sessionValuesOf(data, fields);
    return [
      for (final f in CardioFieldOrder.sorted(fields))
        if ((!f.hidden && f.scope == CardioScope.session) ||
            used.containsKey(f.id))
          f,
    ];
  }

  /// The edited session (INT-9): every interval at least 1 second, the
  /// total within 24 hours, at least one interval, and each value as on
  /// the Log. [data] is set when everything is valid.
  static CardioIntervalEditResult validate({
    required List<CardioIntervalInput> intervals,
    required List<CardioFieldInput> session,
    required DistanceUnit distanceUnit,
  }) {
    final durationErrors = <int, NumberInputError>{};
    final valueErrors = <int, Map<String, NumberInputError>>{};
    final out = <CardioInterval>[];
    var total = 0;
    for (var i = 0; i < intervals.length; i++) {
      final row = intervals[i];
      if (row.seconds < 1) durationErrors[i] = NumberInputError.tooSmall;
      final parsed = parseInputs(row.fields, distanceUnit);
      if (parsed.errors.isNotEmpty) valueErrors[i] = parsed.errors;
      total += row.seconds;
      out.add(
        CardioInterval(durationSeconds: row.seconds, values: parsed.values),
      );
    }
    final whole = parseInputs(session, distanceUnit);
    final tooLong = total > CardioRules.maxDurationSeconds;
    final ok =
        intervals.isNotEmpty &&
        !tooLong &&
        durationErrors.isEmpty &&
        valueErrors.isEmpty &&
        whole.errors.isEmpty;
    return (
      data: ok ? CardioData.ofIntervals(out, values: whole.values) : null,
      noIntervals: intervals.isEmpty,
      tooLong: tooLong,
      durationErrors: durationErrors,
      valueErrors: valueErrors,
      sessionErrors: whole.errors,
    );
  }
}

/// One interval row of Edit session as typed: its duration (set through
/// the typed-time pop-up) and its value inputs.
typedef CardioIntervalInput = ({int seconds, List<CardioFieldInput> fields});

/// Outcome of [CardioSessionEdit.validate]: [data] when everything is
/// valid; errors by row index and field id.
typedef CardioIntervalEditResult = ({
  CardioData? data,
  bool noIntervals,
  bool tooLong,
  Map<int, NumberInputError> durationErrors,
  Map<int, Map<String, NumberInputError>> valueErrors,
  Map<String, NumberInputError> sessionErrors,
});
