import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/pill_chip.dart';
import 'custom_field_sheet.dart';

/// A change to the Fields to log state, applied to the current values.
typedef CardioFieldsChange =
    (Set<CardioPreset>, List<CustomFieldEdit>) Function(
      Set<CardioPreset> presets,
      List<CustomFieldEdit> customs,
    );

/// The "Fields to log" chips of New and Edit cardio activity (wireframes
/// 30 and 47, CARDIO-3, CARDIO-10): Duration locked, the six presets as
/// toggles, each custom field as a toggle with a pencil that opens the
/// Custom field sheet, and a dashed "+ Custom field".
///
/// Holds no state: every change goes to [onChanged] as a function of the
/// parent's *current* values, so several taps in one frame all count.
class CardioFieldsGroup extends StatelessWidget {
  const CardioFieldsGroup({
    super.key,
    required this.presetsOn,
    required this.customs,
    required this.onChanged,
  });

  final Set<CardioPreset> presetsOn;
  final List<CustomFieldEdit> customs;
  final void Function(CardioFieldsChange change) onChanged;

  /// Wireframes 30, 47: chips are padded 14 (presets) inside the outline.
  static const _chipPadding = 14.0;

  /// The markup's Duration chip, custom field chips and "+ Custom field" are
  /// content-box (`div`/`a`, not `button`): min-height 44 plus a 1 px border
  /// on both sides, as the "+ New" category chip (wireframes 30, 47).
  static const _contentBoxChipHeight = AppSize.chipHeight + 2 * AppSize.border;

  void _togglePreset(CardioPreset p) => onChanged(
    (presets, customs) => (
      presets.contains(p) ? ({...presets}..remove(p)) : {...presets, p},
      customs,
    ),
  );

  /// Replaces custom field [index] with [change] of its current value.
  void _changeCustom(
    int index,
    CustomFieldEdit Function(CustomFieldEdit c) change,
  ) => onChanged(
    (presets, customs) =>
        (presets, [...customs]..[index] = change(customs[index])),
  );

  Set<String> _takenExcept(int? index) => {
    for (var i = 0; i < customs.length; i++)
      if (i != index) NameRules.key(customs[i].name),
  };

  Future<void> _edit(BuildContext context, int index) async {
    final result = await showCustomFieldSheet(
      context,
      initial: customs[index],
      takenNameKeys: _takenExcept(index),
    );
    if (result == null) return;
    _changeCustom(
      index,
      (c) => switch (result.action) {
        CustomFieldAction.save => result.edit.copyWith(on: c.on),
        CustomFieldAction.hide => c.copyWith(on: false),
        CustomFieldAction.show => c.copyWith(on: true),
      },
    );
  }

  Future<void> _add(BuildContext context) async {
    final result = await showCustomFieldSheet(
      context,
      takenNameKeys: _takenExcept(null),
    );
    if (result == null) return;
    onChanged((presets, customs) => (presets, [...customs, result.edit]));
  }

  @override
  Widget build(BuildContext context) {
    // Centred: the markup's flex rows stretch a 44 dp button beside a 46 dp
    // content-box chip, so their text lines up.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        const _DurationChip(),
        for (final p in CardioPreset.values)
          PillChip(
            label: Strings.cardioPreset(p),
            variant: PillChipVariant.picker,
            padding: _chipPadding,
            selected: presetsOn.contains(p),
            onPressed: () => _togglePreset(p),
          ),
        for (var i = 0; i < customs.length; i++)
          _CustomChip(
            field: customs[i],
            onToggle: () => _changeCustom(i, (c) => c.copyWith(on: !c.on)),
            onEdit: () => _edit(context, i),
          ),
        SizedBox(
          height: _contentBoxChipHeight,
          child: PillChip(
            label: Strings.addCustomField,
            variant: PillChipVariant.dashed,
            padding: _chipPadding,
            onPressed: () => _add(context),
          ),
        ),
      ],
    );
  }
}

/// Duration, always logged (wireframes 30, 47): `raised` fill,
/// `lineStrong` outline, a 14 dp check and muted 14 text.
class _DurationChip extends StatelessWidget {
  const _DurationChip();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: Strings.durationAlwaysLogged,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: CardioFieldsGroup._contentBoxChipHeight,
        ),
        // The decorated Container insets its border itself (border-box).
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: t.raised,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(color: t.lineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.check, size: 14, strokeWidth: 2.4, color: t.muted),
            const SizedBox(width: 6),
            Text(
              Strings.fieldDuration,
              style: context.text.chip.copyWith(
                color: t.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A custom field chip (wireframe 30): the name toggles the field; the
/// pencil (36 × 44) opens the Custom field sheet. On: accent outline and
/// 700 accent text; off: `lineStrong` and 500.
class _CustomChip extends StatelessWidget {
  const _CustomChip({
    required this.field,
    required this.onToggle,
    required this.onEdit,
  });

  final CustomFieldEdit field;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = field.on;
    final color = on ? t.accentText : t.text;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: on ? t.accentText : t.lineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      // The outline is painted over the content: 1 dp above and below.
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSize.border),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // A long name (up to 30 characters) shrinks with an ellipsis so
            // the chip and its pencil stay on screen.
            Flexible(
              child: Semantics(
                container: true,
                button: true,
                selected: on,
                label: field.name,
                onTap: onToggle,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onToggle,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSize.chipHeight,
                      minWidth: AppSize.minTouch,
                    ),
                    child: Padding(
                      // 14 + the outline; the pencil's target makes the rest.
                      padding: const EdgeInsets.only(left: 14 + AppSize.border),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          field.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.chip.copyWith(
                            color: color,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              container: true,
              button: true,
              label: Strings.editCustomField(field.name),
              onTap: onEdit,
              excludeSemantics: true,
              child: InkWell(
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4 + AppSize.border),
                  // Markup: 36 wide; 39 makes the target (with the padding)
                  // the 44 dp minimum. The pencil sits 1.5 dp further right.
                  child: SizedBox(
                    width: AppSize.minTouch - 4 - AppSize.border,
                    height: AppSize.chipHeight,
                    child: Center(
                      child: AppIcon(AppIcons.pencil, size: 14, color: color),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
