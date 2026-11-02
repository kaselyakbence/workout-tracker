import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// Visual style of an [IconSquareButton].
enum IconSquareStyle {
  /// Rounded `surface` square (app-bar leading button).
  filled,

  /// No background (trailing app-bar actions, card actions).
  plain,

  /// Transparent with a 1 px `border` border (settings steppers).
  outlined,
}

/// A 44×44 icon button: menu, back, close, share, pencil, steppers.
///
/// [semanticLabel] is required because the button has no visible text.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.style = IconSquareStyle.plain,
    this.iconSize = AppSize.icon,
    this.strokeWidth,
    this.color,
  });

  final AppIconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final IconSquareStyle style;
  final double iconSize;
  final double? strokeWidth;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      side: style == IconSquareStyle.outlined
          ? BorderSide(color: t.border)
          : BorderSide.none,
    );
    // Its own node, so a label never merges into an enclosing card.
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: style == IconSquareStyle.filled ? t.surface : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppSize.iconButton,
            child: Center(
              child: AppIcon(
                icon,
                size: iconSize,
                strokeWidth: strokeWidth,
                color: enabled ? (color ?? t.text) : t.mutedDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
