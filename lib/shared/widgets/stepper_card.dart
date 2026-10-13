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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: text.fieldLabel),
          Semantics(
            button: true,
            label: valueSemanticLabel,
            onTap: onTapValue,
            excludeSemantics: true,
            child: InkWell(
              onTap: onTapValue,
              borderRadius: BorderRadius.circular(AppRadius.iconButton),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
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
