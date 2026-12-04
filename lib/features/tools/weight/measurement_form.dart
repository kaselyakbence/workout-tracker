import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../core/units.dart';
import '../../../data/providers.dart';
import '../../../domain/body_format.dart';
import '../../../domain/body_metrics.dart';
import '../../../domain/errors.dart';
import '../../../domain/log_rules.dart';
import '../../../domain/models/models.dart';
import '../../../domain/unusual_values.dart';
import '../../../domain/validation/number_input.dart';
import '../../../domain/validation/set_rules.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/date_time_chips.dart';
import '../../../shared/widgets/icon_square_button.dart';
import '../../../shared/widgets/notes_field.dart';
import '../../../shared/widgets/number_entry_dialog.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/stepper_card.dart';
import '../../../shared/widgets/warning_line.dart';
import '../../warnings/unusual_warnings.dart';

/// One extra measurement field (BODY-3). [original] and [originalText]
/// keep an untouched value exact when an entry is re-saved (UNIT-6).
class _Extra {
  _Extra(this.id, this.kind, {MeasurementValue? original, String text = ''})
    : value = TextEditingController(text: text),
      name = TextEditingController(text: original?.name ?? ''),
      unit = TextEditingController(text: original?.unit ?? ''),
      original = original,
      originalText = text;

  final int id;
  final MeasurementKind kind;
  final TextEditingController value;
  final TextEditingController name;
  final TextEditingController unit;
  final MeasurementValue? original;
  final String originalText;
  String? error;

  void dispose() {
    value.dispose();
    name.dispose();
    unit.dispose();
  }
}

/// The Weight Log form (wireframe 12, BODY-2/3; BODY-6 in edit mode):
/// date and time, Weight and Body fat steppers, extra measurements and
/// notes. The screen around it calls [MeasurementFormState.save].
class MeasurementForm extends ConsumerStatefulWidget {
  const MeasurementForm({super.key, this.existing, this.latest, this.warning});

  /// The entry being edited (BODY-6), or `null` for a new one.
  final BodyMeasurement? existing;

  /// The latest saved entry: a new entry starts from its weight and body
  /// fat (BODY-2).
  final BodyMeasurement? latest;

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
  double? _bodyFat;
  final _extras = <_Extra>[];
  final _notes = TextEditingController();
  var _nextId = 0;

  WeightUnit get _unit => ref.read(currentSettingsProvider).weightUnit;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final unit = _unit;
    final numbers = ref.read(numberFormatterProvider);
    if (e != null) {
      _at = e.measuredAt;
      _weightKg = e.weightKg;
      _bodyFat = e.bodyFatPercent;
      _notes.text = e.notes ?? '';
      for (final v in e.values) {
        final shown = v.kind.isLength
            ? UnitConverter.cmToDisplay(v.value, unit)
            : v.value;
        _extras.add(
          _Extra(_nextId++, v.kind, original: v, text: numbers.decimal(shown)),
        );
      }
    } else {
      _at = zonedNow(ref);
      _weightKg = widget.latest?.weightKg ?? 0;
      _bodyFat = widget.latest?.bodyFatPercent;
    }
  }

  @override
  void dispose() {
    for (final x in _extras) {
      x.dispose();
    }
    _notes.dispose();
    super.dispose();
  }

  // ---- steppers ----

  void _stepWeight(int direction) => setState(
    () => _weightKg = BodyMetrics.stepWeightKg(_weightKg, direction, _unit),
  );

  void _stepBodyFat(int direction) =>
      setState(() => _bodyFat = BodyMetrics.stepBodyFat(_bodyFat, direction));

  Future<void> _typeWeight() async {
    final numbers = ref.read(numberFormatterProvider);
    final typed = await showNumberEntryDialog(
      context: context,
      title: Strings.fieldWeight(_unit),
      initialText: _weightKg > 0 ? numbers.bodyWeight(_weightKg, _unit) : '',
      decimal: true,
      parse: BodyMetrics.parseWeight,
    );
    if (typed != null && mounted) {
      setState(
        () => _weightKg = LogRules.typedWeightKg(typed.toDouble(), _unit),
      );
    }
  }

  Future<void> _typeBodyFat() async {
    final numbers = ref.read(numberFormatterProvider);
    final typed = await showNumberEntryDialog(
      context: context,
      title: Strings.fieldBodyFat,
      initialText: _bodyFat == null ? '' : numbers.decimal(_bodyFat!),
      decimal: true,
      parse: BodyMetrics.parsePercent,
    );
    if (typed != null && mounted) {
      setState(() => _bodyFat = typed.toDouble());
    }
  }

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  void _addExtra(MeasurementKind kind) =>
      setState(() => _extras.add(_Extra(_nextId++, kind)));

  void _removeExtra(_Extra x) {
    setState(() => _extras.remove(x));
    WidgetsBinding.instance.addPostFrameCallback((_) => x.dispose());
  }

  /// Whether an existing entry's form differs from what is stored
  /// (DISC-1). Always false for a new entry.
  bool get hasChanges {
    final e = widget.existing;
    if (e == null) return false;
    if (_at != e.measuredAt ||
        _weightKg != e.weightKg ||
        _bodyFat != e.bodyFatPercent ||
        _notes.text.trim() != (e.notes ?? '').trim() ||
        _extras.length != e.values.length) {
      return true;
    }
    for (var i = 0; i < _extras.length; i++) {
      final x = _extras[i];
      final original = x.original;
      if (original == null ||
          !identical(original, e.values[i]) ||
          x.value.text.trim() != x.originalText) {
        return true;
      }
      if (x.kind == MeasurementKind.custom &&
          (x.name.text.trim() != (original.name ?? '') ||
              x.unit.text.trim() != (original.unit ?? ''))) {
        return true;
      }
    }
    return false;
  }

  // ---- save ----

  /// Validates and saves (BODY-2/3, BODY-6). Returns whether it saved.
  Future<bool> save() async {
    final unit = _unit;
    if (_weightKg <= 0) {
      showAppSnack(context, Strings.weightRequired);
      return false;
    }
    final values = <MeasurementValue>[];
    var valid = true;
    for (final x in _extras) {
      x.error = null;
      final text = x.value.text.trim();
      if (x.original != null && text == x.originalText) {
        // Untouched: keep the stored value exactly; refresh custom labels.
        values.add(
          x.kind == MeasurementKind.custom
              ? MeasurementValue(
                  kind: x.kind,
                  value: x.original!.value,
                  name: x.name.text.trim(),
                  unit: x.unit.text.trim(),
                )
              : x.original!,
        );
      } else {
        final parsed = x.kind.isPercent
            ? BodyMetrics.parsePercent(text)
            : NumberInput.parseDecimal(text);
        if (parsed.error case final error?) {
          x.error = Strings.numberError(error);
          valid = false;
          continue;
        }
        final v = parsed.value!;
        values.add(
          MeasurementValue(
            kind: x.kind,
            value: x.kind.isLength ? UnitConverter.displayToCm(v, unit) : v,
            name: x.kind == MeasurementKind.custom ? x.name.text.trim() : null,
            unit: x.kind == MeasurementKind.custom ? x.unit.text.trim() : null,
          ),
        );
      }
      if (x.kind == MeasurementKind.custom && x.name.text.trim().isEmpty) {
        x.error = Strings.customNameRequired;
        valid = false;
      }
    }
    if (!valid) {
      setState(() {});
      showAppSnack(context, Strings.fixSetErrors);
      return false;
    }
    final input = BodyMeasurementInput(
      measuredAt: _at,
      weightKg: _weightKg,
      bodyFatPercent: _bodyFat,
      notes: _notes.text,
      values: values,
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

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final format = BodyFormat(numbers, unit);
    final dateText = dates.shortDate(_at.localDate);
    final timeText = dates.time(
      _at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final weightText = _weightKg > 0
        ? numbers.bodyWeight(_weightKg, unit)
        : '0';
    final fatText = _bodyFat == null
        ? Strings.noValue
        : numbers.decimal(_bodyFat!);
    final added = {for (final x in _extras) x.kind};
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
        const SizedBox(height: AppSpace.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StepperCard(
                  label: Strings.fieldWeight(unit),
                  value: weightText,
                  valueSize: 40,
                  dimmed: _weightKg <= 0,
                  warned: warning != null,
                  onDecrease: _weightKg > 0 ? () => _stepWeight(-1) : null,
                  onIncrease: () => _stepWeight(1),
                  onTapValue: _typeWeight,
                  decreaseLabel: Strings.decreaseWeight,
                  increaseLabel: Strings.increaseWeight,
                  valueSemanticLabel: Strings.typeValue(
                    '${Strings.fieldWeight(unit)} $weightText',
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: StepperCard(
                  label: Strings.fieldBodyFat,
                  value: fatText,
                  valueSize: 40,
                  dimmed: _bodyFat == null,
                  onDecrease: _bodyFat != null ? () => _stepBodyFat(-1) : null,
                  onIncrease: () => _stepBodyFat(1),
                  onTapValue: _typeBodyFat,
                  decreaseLabel: Strings.decreaseBodyFat,
                  increaseLabel: Strings.increaseBodyFat,
                  valueSemanticLabel: Strings.typeValue(
                    '${Strings.fieldBodyFat} $fatText',
                  ),
                ),
              ),
            ],
          ),
        ),
        // Board 118: the line 12 under the cards.
        if (warning != null) ...[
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
        const SizedBox(height: AppSpace.xl),
        Text(Strings.addMeasurement, style: text.sectionLabel),
        const SizedBox(height: AppSpace.xs),
        for (final x in _extras) ...[
          _ExtraFields(
            key: ValueKey(x.id),
            extra: x,
            label: format.fieldLabel(
              BodyMetric(BodyMetricKind.fromMeasurement(x.kind)),
            ),
            onRemove: () => _removeExtra(x),
          ),
          const SizedBox(height: AppSpace.sm),
        ],
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final kind in MeasurementKind.values)
              if (kind == MeasurementKind.custom || !added.contains(kind))
                PillChip(
                  label: Strings.addMeasurementChip(
                    Strings.bodyMetric(
                      BodyMetricKind.fromMeasurement(kind),
                      null,
                    ),
                  ),
                  variant: PillChipVariant.dashed,
                  onPressed: () => _addExtra(kind),
                ),
          ],
        ),
        const SizedBox(height: 18),
        NotesField(controller: _notes),
      ],
    );
  }
}

/// The fields for one extra measurement: a value field (and name and unit
/// for Custom) with an X to remove it. Not wireframed (DECISIONS.md).
class _ExtraFields extends StatelessWidget {
  const _ExtraFields({
    super.key,
    required this.extra,
    required this.label,
    required this.onRemove,
  });

  final _Extra extra;
  final String label;
  final VoidCallback onRemove;

  static final _decimal = [
    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final custom = extra.kind == MeasurementKind.custom;
    final valueField = AppTextField(
      label: custom ? Strings.fieldValue : label,
      controller: extra.value,
      error: extra.error,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: _decimal,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: custom
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: AppTextField(
                            label: Strings.fieldName,
                            controller: extra.name,
                            placeholder: Strings.customNamePlaceholder,
                            maxLength: MeasurementRules.maxCustomNameLength,
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Expanded(
                          flex: 2,
                          child: AppTextField(
                            label: Strings.fieldUnit,
                            controller: extra.unit,
                            placeholder: Strings.customUnitPlaceholder,
                            maxLength: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    valueField,
                  ],
                )
              : valueField,
        ),
        const SizedBox(width: AppSpace.xxs),
        Padding(
          // Aligns the X with the 52 dp field below its label.
          padding: const EdgeInsets.only(top: 18 + 4),
          child: IconSquareButton(
            icon: AppIcons.close,
            iconSize: 16,
            color: t.muted,
            semanticLabel: Strings.removeMeasurement(
              custom ? Strings.customMeasurement : label,
            ),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
