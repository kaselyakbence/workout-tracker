import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// The accent rounded square with the centred flame: 52 / radius 16 / a
/// flame about 30 dp tall on the streak sheet (wireframe 40, FIX-38).
///
/// [ringed] adds the perfect streak's double ring (wireframe 83, FIX-39b):
/// a 4 dp gap in the sheet colour, then a 2 dp ring in `primaryText` (a
/// mark, so it stays visible in light mode, FIX-39d). The ring is painted
/// outside the block and takes no layout space, like the wireframe's
/// box-shadow.
class FlameSquare extends StatelessWidget {
  const FlameSquare({
    super.key,
    this.size = AppSize.flameBlock,
    this.radius = AppRadius.flame,
    this.glyph = AppSize.flameGlyph,
    this.ringed = false,
  });

  final double size;
  final double radius;
  final double glyph;
  final bool ringed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.primary,
        borderRadius: BorderRadius.circular(radius),
        // Painted in order: the ring first, the gap on top of it.
        boxShadow: ringed
            ? [
                BoxShadow(
                  color: t.primaryText,
                  spreadRadius: AppSize.perfectRingGap + AppSize.perfectRing,
                ),
                BoxShadow(
                  color: t.surface,
                  spreadRadius: AppSize.perfectRingGap,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: AppIcon(AppIcons.flameCentred, size: glyph, color: t.onPrimary),
    );
  }
}
