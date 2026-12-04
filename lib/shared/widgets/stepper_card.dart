import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// A stepper card (wireframes 7, 12): label, large mono value that can be
/// tapped to type, and minus/plus buttons (48 high, `border2` outline).
class StepperCard extends StatelessWidget {
  const StepperCard({
    super.key,
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    required this.onTapValue,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.valueSemanticLabel,
    this.dimmed = false,
    this.valueSize = 44,
    this.valuePadding = const EdgeInsets.fromLTRB(0, 8, 0, 12),
    this.headerTrailing,
    this.warned = false,
    this.subline,
    this.valueColor,
    this.stepsFaded = false,
  });

  final String label;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onTapValue;
  final String decreaseLabel;
  final String increaseLabel;
  final String valueSemanticLabel;

  /// Shows the value in `border2` (wireframe 18: a fresh 0).
  final bool dimmed;
  final double valueSize;

  /// Space around the value: 8/12 (wireframe 7); 6/10 on the cardio
  /// field cards (wireframe 29).
  final EdgeInsets valuePadding;

  /// A control at the right of the label (the Weight card's `kg | lb`
  /// switch, wireframe 7). Its 44-high row starts at the card's inner top
  /// (markup: margin -14 0) and reaches 10 into the right padding (markup:
  /// -8, with 40-wide targets; ours are 44, so the right pill keeps its
  /// place). The label and value sit where they do without it.
  final Widget? headerTrailing;

  /// An unusual value (WARN-2): a 2 dp `warning` outline (the padding drops
  /// by 1, so the card keeps its size) and the value in `warning`.
  final bool warned;

  /// The value's colour instead of `text` (the Time card while a hold
  /// runs: the mark colour, board 135). [warned] and [dimmed] win.
  final Color? valueColor;

  /// The −/+ buttons drawn at 35 % and inert (board 135: a hold runs).
  final bool stepsFaded;

  /// A line under the value (the Time card, boards 133, 136: 16 high,
  /// centred, 12 above the buttons; "No target" for 0:00, else empty). The
  /// value then has no space below it.
  final String? subline;

  Widget _faded(Widget steps) => stepsFaded
      ? Opacity(
          opacity: 0.35,
          child: IgnorePointer(child: ExcludeSemantics(child: steps)),
        )
      : steps;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final trailing = headerTrailing;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trailing == null)
          Text(label, style: text.fieldLabel)
        else
          Padding(
            // Clear of the control's first pill (its target starts 78 from
            // the content's right edge; the pill about 6 further in). At
            // 360 dp and 1.3x text the label shrinks rather than clipping.
            padding: const EdgeInsets.only(right: 72),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, maxLines: 1, style: text.fieldLabel),
            ),
          ),
        Semantics(
          button: true,
          label: valueSemanticLabel,
          onTap: onTapValue,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTapValue,
            borderRadius: BorderRadius.circular(AppRadius.iconButton),
            child: Padding(
              padding: subline == null
                  ? valuePadding
                  : valuePadding.copyWith(bottom: 0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: text.stepperValue.copyWith(
                    fontSize: valueSize,
                    color: warned
                        ? t.warning
                        : dimmed
                        ? t.border2
                        : valueColor ?? t.text,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (subline case final line?)
          Padding(
            padding: EdgeInsets.only(bottom: valuePadding.bottom),
            child: SizedBox(
              height: AppSize.stepperSubline,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(line, maxLines: 1, style: text.fieldLabel),
                ),
              ),
            ),
          ),
        _faded(
          Row(
            children: [
              Expanded(
                child: _StepButton(
                  icon: AppIcons.minus,
                  label: decreaseLabel,
                  onPressed: onDecrease,
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: _StepButton(
                  icon: AppIcons.plus,
                  label: increaseLabel,
                  onPressed: onIncrease,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: warned
            ? Border.all(color: t.warning, width: AppSize.warnedField)
            : Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          Padding(padding: EdgeInsets.all(warned ? 13 : 14), child: column),
          if (trailing != null)
            Positioned(
              top: 0,
              right: 4,
              child: SizedBox(height: AppSize.minTouch, child: trailing),
            ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      side: BorderSide(color: t.border2),
    );
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: SizedBox(
            height: 48,
            child: Center(
              child: AppIcon(
                icon,
                size: 20,
                strokeWidth: 2.2,
                color: onPressed == null ? t.muted : t.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
