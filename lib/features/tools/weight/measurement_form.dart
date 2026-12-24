import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../core/units.dart';
import '../../../data/providers.dart';
import '../../../domain/body_cards.dart';
import '../../../domain/body_format.dart';
import '../../../domain/body_metrics.dart';
import '../../../domain/errors.dart';
import '../../../domain/models/models.dart';
import '../../../domain/unusual_values.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/date_time_chips.dart';
import '../../../shared/widgets/notes_field.dart';
import '../../../shared/widgets/number_entry_dialog.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/stepper_card.dart';
import '../../../shared/widgets/warning_line.dart';
import '../../warnings/unusual_warnings.dart';
import 'custom_measurement_dialog.dart';

/// One card beside Weight: its metric and stored value, `null` at "–"
/// (BODY-12: then it is not saved).
class _Card {
  _Card(this.metric, [this.value]);

  final BodyMetric metric;
  double? value;
}

/// The Weight Log form (boards 187, 188 and 192, BODY-8 to BODY-13; BODY-14
/// in edit mode): date and time, a card for Weight and for each measurement
/// of this entry, the rest as chips, and notes. The screen around it calls
/// [MeasurementFormState.save].
class MeasurementForm extends ConsumerStatefulWidget {
  const MeasurementForm({
    super.key,
    required this.entries,
    this.existing,
    this.warning,
  });

  /// All saved entries, live: a new entry starts from the latest weight,
  /// opens with the cards of the last 3 (BODY-11), and "Last" is read from
  /// them (BODY-12).
  final List<BodyMeasurement> entries;

  /// The entry being edited (BODY-14), or `null` for a new one.
  final BodyMeasurement? existing;

  /// Receives the body weight warning (WARN-6) after each frame, for the
  /// screen's Save button (Save anyway, WARN-2). The form draws the card
  /// and the line itself.
  final ValueNotifier<UnusualWarning?>? warning;

  @override
  ConsumerState<MeasurementForm> createState() => MeasurementFormState();
}

class MeasurementFormState extends ConsumerState<MeasurementForm> {
  late ZonedInstant _at;
  late double _weightKg;

  /// In card order (BODY-11).
  var _cards = <_Card>[];

  /// Custom measurements typed into this form: removed ones are chips.
  final _typed = <BodyMetric>[];
  final _notes = TextEditingController();

  /// Whether anything on the cards was changed. An untouched new entry
  /// follows the saved ones, when one of them is edited in the meantime.
  var _touched = false;

  WeightUnit get _unit => ref.read(currentSettingsProvider).weightUnit;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _at = e.measuredAt;
      _weightKg = e.weightKg;
      _notes.text = e.notes ?? '';
      _cards = [for (final m in BodyCards.stored(e)) _Card(m.metric, m.value)];
    } else {
      _at = zonedNow(ref);
      _startNew();
    }
  }

  void _startNew() {
    _weightKg = widget.entries.firstOrNull?.weightKg ?? 0;
    _cards = [for (final m in BodyCards.opening(widget.entries)) _Card(m)];
  }

  @override
  void didUpdateWidget(MeasurementForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.existing == null &&
        !_touched &&
        !identical(oldWidget.entries, widget.entries)) {
      _startNew();
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  // ---- the cards ----

  void _change(VoidCallback change) => setState(() {
    _touched = true;
    change();
  });

  double? _last(BodyMetric metric) =>
      BodyCards.last(metric, widget.entries, before: widget.existing);

  /// The stored numbers a value of [metric] goes back to when its card
  /// shows them again (UNIT-6, BODY-14).
  Iterable<double?> _originals(BodyMetric metric) sync* {
    final e = widget.existing;
    if (e == null) return;
    if (metric == BodyMetric.weight) yield e.weightKg;
    for (final m in BodyCards.stored(e)) {
      if (m.metric == metric) yield m.value;
    }
  }

  void _stepWeight(int direction) => _change(
    () => _weightKg =
        BodyCards.step(
          BodyMetric.weight,
          _weightKg,
          direction,
          _unit,
          keep: _originals(BodyMetric.weight),
        ) ??
        0,
  );

  void _step(_Card card, int direction) => _change(
    () => card.value = BodyCards.step(
      card.metric,
      card.value,
      direction,
      _unit,
      last: _last(card.metric),
      keep: _originals(card.metric),
    ),
  );

  /// The typing dialog for [metric]; the value to store, or `null` when
  /// cancelled. Saving the number shown keeps [current] exactly.
  Future<double?> _type(BodyMetric metric, double? current) async {
    final unit = _unit;
    final numbers = ref.read(numberFormatterProvider);
    final typed = await showNumberEntryDialog(
      context: context,
      title: BodyFormat(numbers, unit).fieldLabel(metric),
      initialText: current == null
          ? ''
          : numbers.decimal(BodyCards.shown(metric, current, unit)),
      decimal: true,
      parse: (raw) => BodyCards.parse(metric, raw, unit),
    );
    if (typed == null) return null;
    return BodyCards.toStored(
      metric,
      typed.toDouble(),
      unit,
      keep: [current, ..._originals(metric)],
    );
  }

  Future<void> _typeWeight() async {
    final kg = await _type(BodyMetric.weight, _weightKg > 0 ? _weightKg : null);
    if (kg != null && mounted) _change(() => _weightKg = kg);
  }

  Future<void> _typeValue(_Card card) async {
    final value = await _type(card.metric, card.value);
    if (value != null && mounted) _change(() => card.value = value);
  }

  /// Adds a card at "–" in its place (BODY-11). A second fast tap on the
  /// same chip adds nothing.
  void _add(BodyMetric metric) => _change(() {
    if (_cards.any((c) => c.metric == metric)) return;
    final after = _cards.indexWhere(
      (c) => BodyCards.compare(c.metric, metric) > 0,
    );
    _cards.insert(after < 0 ? _cards.length : after, _Card(metric));
  });

  /// Removes the card from this entry only; the measurement is a chip again
  /// (BODY-9).
  void _remove(_Card card) => _change(() => _cards.remove(card));

  Future<void> _addCustom() async {
    final format = BodyFormat(ref.read(numberFormatterProvider), _unit);
    final metric = await showCustomMeasurementDialog(
      context: context,
      // Compared as they read on the cards, the built-in ones included.
      isAdded: (name, unit) =>
          [BodyMetric.weight, for (final c in _cards) c.metric].any(
            (m) =>
                format.label(m).toLowerCase() == name.toLowerCase() &&
                format.unitOf(m) == unit,
          ),
    );
    if (metric == null || !mounted) return;
    _typed.add(metric);
    _add(metric);
  }

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  // ---- save ----

  /// The cards that hold a value; one at "–" is not saved (BODY-12).
  List<StoredMeasurement> get _filled => [
    for (final c in _cards)
      if (c.value case final value?) (metric: c.metric, value: value),
  ];

  /// Whether an existing entry's form differs from what is stored
  /// (DISC-1). Always false for a new entry.
  bool get hasChanges {
    final e = widget.existing;
    return e != null &&
        (_at != e.measuredAt ||
            _weightKg != e.weightKg ||
            _notes.text.trim() != (e.notes ?? '').trim() ||
            BodyCards.differs(e, _filled));
  }

  /// Validates and saves (BODY-9, BODY-12, BODY-14). Returns whether it
  /// saved.
  Future<bool> save() async {
    if (_weightKg <= 0) {
      showAppSnack(context, Strings.weightRequired);
      return false;
    }
    final fields = BodyCards.toFields(_filled);
    final input = BodyMeasurementInput(
      measuredAt: _at,
      weightKg: _weightKg,
      bodyFatPercent: fields.bodyFatPercent,
      notes: _notes.text,
      values: fields.values,
    );
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    try {
      final e = widget.existing;
      if (e == null) {
        await repo.add(input);
      } else {
        await repo.update(e.id, input);
      }
      return true;
    } on InvalidMeasurementException {
      if (mounted) showAppSnack(context, Strings.fixSetErrors);
      return false;
    }
  }

  // ---- UI ----

  /// The name on a chip and in a button's label: "Waist", but "Arm (cm)" for
  /// a custom one, whose name can come with two units.
  String _named(BodyMetric metric, BodyFormat format) =>
      metric.kind == BodyMetricKind.custom
      ? format.fieldLabel(metric)
      : format.label(metric);

  Widget _weightCard(
    BodyFormat format, {
    required bool warned,
    required StepperLast? last,
  }) {
    final label = format.fieldLabel(BodyMetric.weight);
    final value = _weightKg > 0
        ? format.numbers.bodyWeight(_weightKg, format.unit)
        : '0';
    return StepperCard(
      label: label,
      value: value,
      valueSize: 40,
      valueColor: _weightKg > 0 ? null : context.tokens.muted,
      warned: warned,
      last: last,
      fadeOffStep: true,
      onDecrease: _weightKg > 0 ? () => _stepWeight(-1) : null,
      onIncrease: () => _stepWeight(1),
      onTapValue: _typeWeight,
      decreaseLabel: Strings.decreaseWeight,
      increaseLabel: Strings.increaseWeight,
      valueSemanticLabel: Strings.typeValue('$label $value'),
    );
  }

  Widget _measurementCard(
    _Card card,
    BodyFormat format, {
    required StepperLast? last,
  }) {
    final name = _named(card.metric, format);
    final label = format.fieldLabel(card.metric);
    final stored = card.value;
    final value = stored == null
        ? Strings.noValue
        : format.numbers.decimal(
            BodyCards.shown(card.metric, stored, format.unit),
          );
    // From "–" without a last value there is nothing to go down from.
    final canDecrease = stored != null || _last(card.metric) != null;
    return StepperCard(
      label: label,
      value: value,
      valueSize: 40,
      valueColor: stored == null ? context.tokens.muted : null,
      last: last,
      fadeOffStep: true,
      shortenLabel: card.metric.kind == BodyMetricKind.custom,
      onRemove: () => _remove(card),
      removeLabel: Strings.removeMeasurement(name),
      onDecrease: canDecrease ? () => _step(card, -1) : null,
      onIncrease: () => _step(card, 1),
      onTapValue: () => _typeValue(card),
      decreaseLabel: Strings.decreaseField(name),
      increaseLabel: Strings.increaseField(name),
      valueSemanticLabel: Strings.typeValue('$label $value'),
    );
  }

  /// The "Last" line of [card] (BODY-12): a button while the card is at
  /// "–", then muted text. `null` when the measurement was never saved.
  StepperLast? _lastLine(_Card card, BodyFormat format) {
    final last = _last(card.metric);
    if (last == null) return null;
    final number = format.numbers.decimal(
      BodyCards.shown(card.metric, last, format.unit),
    );
    return (
      text: Strings.lastMeasurement(number),
      semanticLabel: Strings.useLastMeasurement(
        _named(card.metric, format),
        number,
      ),
      onUse: card.value == null ? () => _change(() => card.value = last) : null,
    );
  }

  /// One row of one or two cards (BODY-10); index 0 is Weight. When one of
  /// them has a "Last" line, the other keeps its height (board 188).
  Widget _row(List<int> row, BodyFormat format, {required bool warned}) {
    const StepperLast blank = (text: '', semanticLabel: '', onUse: null);
    final lasts = [
      for (final i in row) i == 0 ? null : _lastLine(_cards[i - 1], format),
    ];
    final anyLast = lasts.any((l) => l != null);
    final cards = [
      for (final (at, i) in row.indexed)
        Expanded(
          child: i == 0
              ? _weightCard(
                  format,
                  warned: warned,
                  last: anyLast ? blank : null,
                )
              : _measurementCard(
                  _cards[i - 1],
                  format,
                  last: lasts[at] ?? (anyLast ? blank : null),
                ),
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (at, card) in cards.indexed) ...[
            if (at > 0) const SizedBox(width: AppSpace.md),
            card,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final format = BodyFormat(numbers, unit);
    final dateText = dates.shortDate(_at.localDate);
    final timeText = dates.time(
      _at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // WARN-6: against the last 5 entries, this one left out when editing.
    final warning = _weightKg <= 0
        ? null
        : UnusualValues.check(
            _weightKg,
            ref.watch(bodyWeightReferenceProvider(widget.existing?.id)).value,
            UnusualKind.bodyWeight,
          );
    final out = widget.warning;
    if (out != null && out.value != warning) {
      // After the frame: the button belongs to the screen around the form.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) out.value = warning;
      });
    }
    final chips = BodyCards.chips(widget.entries, [
      for (final c in _cards) c.metric,
    ], added: _typed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DateTimeChips(
          date: dateText,
          time: timeText,
          dateSemanticLabel: Strings.dateChip(dateText),
          timeSemanticLabel: Strings.timeChip(timeText),
          onPickDate: _pickDate,
          onPickTime: _pickTime,
        ),
        for (final row in BodyCards.rows(_cards.length + 1)) ...[
          const SizedBox(height: AppSpace.md),
          _row(row, format, warned: warning != null),
          // Board 118: the line stands under the row with the Weight card.
          if (warning != null && row.first == 0) ...[
            const SizedBox(height: AppSpace.md),
            WarningLine(
              unusualMessage(
                warning,
                UnusualKind.bodyWeight,
                numbers: numbers,
                unit: unit,
              ),
            ),
          ],
        ],
        const SizedBox(height: AppSpace.xl),
        Text(Strings.addMeasurement, style: context.text.sectionLabel),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final metric in chips)
              PillChip(
                label: Strings.addMeasurementChip(_named(metric, format)),
                variant: PillChipVariant.dashed,
                onPressed: () => _add(metric),
              ),
            PillChip(
              label: Strings.addMeasurementChip(Strings.customMeasurement),
              variant: PillChipVariant.dashed,
              onPressed: _addCustom,
            ),
          ],
        ),
        const SizedBox(height: 14),
        NotesField(controller: _notes),
      ],
    );
  }
}
