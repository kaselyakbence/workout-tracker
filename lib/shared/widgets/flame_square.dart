import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// The accent rounded square with the flame: 44 / radius 14 / 22 glyph on
/// the streak sheet (wireframe 40).
class FlameSquare extends StatelessWidget {
  const FlameSquare({
    super.key,
    this.size = AppSize.flameBlock,
    this.radius = AppRadius.flame,
    this.glyph = 22,
  });

  final double size;
  final double radius;
  final double glyph;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.accent,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: AppIcon(AppIcons.flame, size: glyph, color: t.onAccent),
    );
  }
}
