import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'icon_square_button.dart';

/// Minus / value / plus with 44×44 outlined buttons (gap 4): the Settings
/// rows and Edit exercise's rest time (wireframes 13 and 26).
class InlineStepper extends StatelessWidget {
  const InlineStepper({
    super.key,
    required this.value,
    required this.valueWidth,
    required this.valueStyle,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
    this.onValueTap,
    this.valueTapLabel,
  });

  final String value;
  final double valueWidth;
  final TextStyle valueStyle;
  final String decreaseLabel;
  final String increaseLabel;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  /// Tapping the value types it (POP-4: Edit exercise's rest time opens the
  /// typed-time pop-up); 44 dp tall. [valueTapLabel] is its spoken label.
  final VoidCallback? onValueTap;
  final String? valueTapLabel;

  Widget _value() => Text(
    value,
    textAlign: TextAlign.center,
    maxLines: 1,
    softWrap: false,
    style: valueStyle,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconSquareButton(
          icon: AppIcons.minus,
          iconSize: AppSize.iconSmall,
          semanticLabel: decreaseLabel,
          onPressed: onDecrease,
          style: IconSquareStyle.outlined,
        ),
        const SizedBox(width: AppSpace.xxs),
        // At least the wireframe width; grows with large text instead of
        // wrapping "01:45".
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: valueWidth,
            minHeight: onValueTap == null ? 0 : AppSize.iconButton,
          ),
          child: onValueTap == null
              ? Semantics(liveRegion: true, child: _value())
              : Semantics(
                  button: true,
                  label: valueTapLabel ?? value,
                  onTap: onValueTap,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onValueTap,
                    borderRadius: BorderRadius.circular(AppRadius.iconButton),
                    child: Center(widthFactor: 1, child: _value()),
                  ),
                ),
        ),
        const SizedBox(width: AppSpace.xxs),
        IconSquareButton(
          icon: AppIcons.plus,
          iconSize: AppSize.iconSmall,
          semanticLabel: increaseLabel,
          onPressed: onIncrease,
          style: IconSquareStyle.outlined,
        ),
      ],
    );
  }
}
