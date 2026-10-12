import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'dashed_border.dart';

enum PillChipVariant {
  /// Outlined; accent fill with `onAccent` text when selected.
  filled,

  /// Outlined; accent outline and accent text when selected (edit sheets).
  outlined,

  /// Dashed outline, used for "+ New" and "add measurement" chips.
  dashed,
}

/// A pill-shaped chip (radius 22). The visual pill is 36 high, but the hit
/// area is at least 44 high to meet the touch-target rule.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.variant = PillChipVariant.filled,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final PillChipVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final radius = BorderRadius.circular(AppRadius.chip);

    final (Color fill, Color fg, Color border) = switch ((variant, selected)) {
      (PillChipVariant.filled, true) => (t.accent, t.onAccent, t.accent),
      (PillChipVariant.outlined, true) => (t.surface, t.accentText, t.accent),
      (PillChipVariant.dashed, _) => (
        Colors.transparent,
        t.muted,
        t.lineDashed,
      ),
      (_, false) => (t.surface, t.text, t.lineStrong),
    };

    Widget pill = Container(
      constraints: const BoxConstraints(minHeight: AppSize.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: variant == PillChipVariant.dashed
            ? null
            : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSize.iconSmall, color: fg),
            const SizedBox(width: AppSpace.xxs + 2),
          ],
          Text(
            label,
            style: text.body.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (variant == PillChipVariant.dashed) {
      pill = DashedBorder(radius: AppRadius.chip, child: pill);
    }

    return Semantics(
      button: true,
      selected: selected,
      enabled: onPressed != null,
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minTouch,
            minWidth: AppSize.minTouch,
          ),
          child: Center(widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}
