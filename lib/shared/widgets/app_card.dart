import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The standard card: `surface` fill, 1 px `border` border, rounded corners
/// (16 for list rows, 18 for settings cards and tiles).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.radius = AppRadius.card,
    this.minHeight = 0,
    this.onTap,
    this.borderColor,
    this.borderWidth = AppSize.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double minHeight;
  final VoidCallback? onTap;

  /// Defaults to `border`; the accent outline is 1.5 wide (wireframes 31,
  /// 34, 36).
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? t.border, width: borderWidth),
    );
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      // + the outline, which takes layout space in the wireframes.
      child: Padding(
        padding: padding.add(EdgeInsets.all(borderWidth)),
        child: child,
      ),
    );
    return Material(
      color: t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
