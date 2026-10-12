import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// A 44x44 icon button: hamburger, back, close, share, pencil.
///
/// [filled] draws the rounded `surface` square used for the leading app-bar
/// button; trailing actions are usually unfilled. [semanticLabel] is
/// required because the button has no visible text.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.filled = false,
    this.color,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.iconButton);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: filled ? t.surface : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppSize.iconButton,
            child: Icon(
              icon,
              size: AppSize.icon,
              color: onPressed == null ? t.mutedDim : (color ?? t.text),
            ),
          ),
        ),
      ),
    );
  }
}
