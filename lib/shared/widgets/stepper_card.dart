import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// A stepper card (wireframes 7, 12): label, large mono value that can be
/// tapped to type, and minus/plus buttons (48 high, `lineStrong` outline).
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
  });

  final String label;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onTapValue;
  final String decreaseLabel;
  final String increaseLabel;
  final String valueSemanticLabel;

  /// Shows the value in `lineDashed` (wireframe 18: a fresh 0).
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
              padding: valuePadding,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: text.stepperValue.copyWith(
                    fontSize: valueSize,
                    color: dimmed ? t.lineDashed : t.text,
                  ),
                ),
              ),
            ),
          ),
        ),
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
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.line),
      ),
      child: Stack(
        children: [
          Padding(padding: const EdgeInsets.all(14), child: column),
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
      side: BorderSide(color: t.lineStrong),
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
                color: onPressed == null ? t.mutedDim : t.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
