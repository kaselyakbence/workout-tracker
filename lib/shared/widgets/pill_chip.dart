import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'dashed_border.dart';

enum PillChipVariant {
  /// Filter chips (Exercises): `border` outline; selected = accent fill.
  filter,

  /// Picker chips in sheets/forms: `border2` outline; selected = accent
  /// outline and accent text.
  picker,

  /// Dashed "+ New" chip.
  dashed,

  /// Graph metric chips (wireframes 9 and 190): `border2` outline, regular
  /// weight; selected = accent fill.
  metric,

  /// Statistics and routine picker chips: `border2` outline, w500;
  /// selected = accent fill with an accent outline (same size).
  toggle,
}

/// A 44-high pill chip (radius 22) from the wireframes.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.variant = PillChipVariant.filter,
    this.padding,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final PillChipVariant variant;

  /// Horizontal padding inside the outline, when the markup differs from
  /// the variant's (the cardio field chips use 14, wireframes 30, 47).
  final double? padding;

  /// A 16 dp icon before the label, 6 dp apart, in the label's colour
  /// (the routine picker's Cardio chip, wireframes 55, 56).
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.chip);

    final (Color fill, Color fg, Color? border, FontWeight weight) = switch ((
      variant,
      selected,
    )) {
      (PillChipVariant.filter, true) => (
        t.primary,
        t.onPrimary,
        null,
        FontWeight.w700,
      ),
      (PillChipVariant.filter, false) => (
        Colors.transparent,
        t.text,
        t.border,
        FontWeight.w500,
      ),
      // An accent outline: lime in dark, `primaryText` in light (D26).
      (PillChipVariant.picker, true) => (
        Colors.transparent,
        t.primaryText,
        t.primaryText,
        FontWeight.w700,
      ),
      // Sprint 3 markup (wireframes 4, 26): unselected w500.
      (PillChipVariant.picker, false) => (
        Colors.transparent,
        t.text,
        t.border2,
        FontWeight.w500,
      ),
      (PillChipVariant.metric, true) => (
        t.primary,
        t.onPrimary,
        null,
        FontWeight.w700,
      ),
      (PillChipVariant.metric, false) => (
        Colors.transparent,
        t.text,
        t.border2,
        FontWeight.w400,
      ),
      (PillChipVariant.toggle, true) => (
        t.primary,
        t.onPrimary,
        t.primary,
        FontWeight.w700,
      ),
      (PillChipVariant.toggle, false) => (
        Colors.transparent,
        t.text,
        t.border2,
        FontWeight.w500,
      ),
      (PillChipVariant.dashed, _) => (
        Colors.transparent,
        t.text,
        null,
        FontWeight.w400,
      ),
    };
    // Wireframe padding plus the outline (selected filter chips have none).
    final outline = border == null && variant != PillChipVariant.dashed
        ? 0.0
        : AppSize.border;
    final horizontal =
        (padding ?? (variant == PillChipVariant.filter ? 18.0 : 16.0)) +
        outline;

    final labelText = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.text.chip.copyWith(color: fg, fontWeight: weight),
    );
    Widget pill = Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: border == null ? BorderSide.none : BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.chipHeight,
            minWidth: AppSize.minTouch,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            child: Center(
              widthFactor: 1,
              // A label without an icon stays a plain Text, which clips a
              // too-long name instead of overflowing a Row.
              child: switch (icon) {
                null => labelText,
                final icon => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(icon, size: AppSize.chipIcon, color: fg),
                    const SizedBox(width: 6),
                    labelText,
                  ],
                ),
              },
            ),
          ),
        ),
      ),
    );
    if (variant == PillChipVariant.dashed) {
      pill = DashedBorder(radius: AppRadius.chip, strokeWidth: 1, child: pill);
    }
    return Semantics(
      button: true,
      selected: variant == PillChipVariant.dashed ? null : selected,
      enabled: onPressed != null,
      child: pill,
    );
  }
}
