import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/cardio.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/cardio_rules.dart';
import '../../domain/validation/names.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/segmented_tabs.dart';

/// What the Custom field sheet resolves to.
enum CustomFieldAction {
  /// Save: [CustomFieldResult.edit] holds the checked name, unit and step.
  save,

  /// Hide field (CARDIO-4): the chip turns off.
  hide,

  /// Show field: the chip of a hidden field turns on again.
  show,
}

typedef CustomFieldResult = ({CustomFieldAction action, CustomFieldEdit edit});

/// Opens the Custom field sheet (wireframe 44, CARDIO-3, CARDIO-10) to add
/// a field ([initial] `null`) or edit one. Only an existing field offers
/// Hide field (or Show field when it is off). [takenNameKeys] are the
/// activity's other custom names (`NameRules.key`). Resolves to `null` on
/// Cancel.
Future<CustomFieldResult?> showCustomFieldSheet(
  BuildContext context, {
  CustomFieldEdit? initial,
  required Set<String> takenNameKeys,
}) => showAppBottomSheet<CustomFieldResult>(
  context: context,
  title: Strings.customFieldTitle,
  handleGap: AppSpace.lg,
  titleGap: AppSpace.lg,
  builder: (_) =>
      _CustomFieldBody(initial: initial, takenNameKeys: takenNameKeys),
);

class _CustomFieldBody extends StatefulWidget {
  const _CustomFieldBody({required this.initial, required this.takenNameKeys});

  final CustomFieldEdit? initial;
  final Set<String> takenNameKeys;

  @override
  State<_CustomFieldBody> createState() => _CustomFieldBodyState();
}

class _CustomFieldBodyState extends State<_CustomFieldBody> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _unit = TextEditingController(text: widget.initial?.unit);
  late double _step = widget.initial?.step ?? 1;
  late CardioScope _scope = widget.initial?.scope ?? CardioScope.interval;
  String? _nameError;
  String? _unitError;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    super.dispose();
  }

  CustomFieldEdit _edit(CardioFieldSpec spec) => CustomFieldEdit(
    id: widget.initial?.id,
    name: spec.name!,
    unit: spec.unit,
    step: spec.step!,
    on: widget.initial?.on ?? true,
    scope: _scope,
  );

  void _save() {
    try {
      final spec = CardioRules.custom(
        name: _name.text,
        unit: _unit.text,
        step: _step,
        takenNameKeys: widget.takenNameKeys,
      );
      Navigator.of(
        context,
      ).pop((action: CustomFieldAction.save, edit: _edit(spec)));
    } on InvalidCardioFieldException catch (e) {
      setState(() {
        switch (e.reason) {
          case 'unit':
            _unitError = Strings.unitTooLong(CardioRules.unitMaxLength);
          case 'duplicate':
            _nameError = Strings.fieldNameTaken;
          default:
            final error = NameRules.validate(
              _name.text,
              maxLength: CardioRules.customNameMaxLength,
            );
            _nameError = error == null
                ? null
                : Strings.nameError(error, CardioRules.customNameMaxLength);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final initial = widget.initial;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: Strings.fieldName,
          controller: _name,
          placeholder: Strings.customFieldNamePlaceholder,
          sunken: true,
          autofocus: initial == null,
          maxLength: CardioRules.customNameMaxLength,
          error: _nameError,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        const SizedBox(height: AppSpace.lg),
        AppTextField(
          label: Strings.fieldUnitOptional,
          controller: _unit,
          placeholder: Strings.customUnitPlaceholderCardio,
          sunken: true,
          maxLength: CardioRules.unitMaxLength,
          hint: Strings.customUnitHint,
          error: _unitError,
          onChanged: (_) {
            if (_unitError != null) setState(() => _unitError = null);
          },
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(Strings.fieldStep, style: text.fieldLabel),
        const SizedBox(height: 6),
        Consumer(
          builder: (context, ref, _) {
            // `0.1`, `1`, `5`, `10` in the device locale (`0,1` in de).
            final numbers = ref.watch(numberFormatterProvider);
            return SegmentedTabs<double>(
              track: SegmentedTrack.sunken,
              mono: true,
              segments: [
                for (final s in CardioRules.steps)
                  (value: s, label: numbers.decimal(s)),
              ],
              selected: _step,
              onChanged: (s) => setState(() => _step = s),
            );
          },
        ),
        const SizedBox(height: 6),
        Text(Strings.customStepHint, style: text.hint),
        // INT-6 (board 163): how the field counts.
        const SizedBox(height: AppSpace.lg),
        Text(Strings.howItCounts, style: text.fieldLabel),
        const SizedBox(height: 6),
        SegmentedTabs<CardioScope>(
          track: SegmentedTrack.sunken,
          segments: const [
            (value: CardioScope.interval, label: Strings.perInterval),
            (value: CardioScope.session, label: Strings.wholeSession),
          ],
          selected: _scope,
          onChanged: (s) => setState(() => _scope = s),
        ),
        const SizedBox(height: 6),
        Text(Strings.scopeNote, style: text.fieldNote),
        // Board 163: the buttons 16 below the note, 10 apart.
        const SizedBox(height: AppSpace.lg),
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: Strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton.primary(label: Strings.save, onPressed: _save),
            ),
          ],
        ),
        if (initial != null && initial.id != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, AppSpace.xl, 0, 14),
            child: Divider(height: 1, color: context.tokens.border),
          ),
          AppButton.secondary(
            label: initial.on ? Strings.hideField : Strings.showField,
            compact: true,
            onPressed: () => Navigator.of(context).pop((
              action: initial.on
                  ? CustomFieldAction.hide
                  : CustomFieldAction.show,
              edit: initial,
            )),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(Strings.hideFieldHint, style: text.fieldNote),
        ],
      ],
    );
  }
}
