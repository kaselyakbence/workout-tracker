import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'press_scale.dart';

enum AppButtonKind {
  primary,
  secondary,
  danger,

  /// Danger outline with a bold label: the confirming button of a
  /// destructive dialog (wireframe 25 "Delete").
  dangerConfirm,

  /// Accent outline and accent text ("Finish exercise"); `border` outline and
  /// `muted` text when disabled.
  accentOutline,

  /// The unusual-value button (WARN-2): a 1.5 dp `warning` outline on the
  /// `warningTint` fill with a `warning` 16/w700 label ("Add anyway").
  warning,
}

/// Wireframe buttons: primary (accent fill, 16/w700), secondary
/// (`border2` outline, 16/w600) and danger (red-tinted outline).
/// [compact] is the 52-high, 15/w600 variant (Hide, dialog buttons);
/// [small] the 44-high, 14/w600 one ("Use default rest time").
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.kind,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.strong = false,
    this.small = false,
    this.height,
    this.expand = false,
    this.radius = AppRadius.button,
  });

  const AppButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.strong = false,
    this.small = false,
    this.height,
    this.expand = false,
    this.radius = AppRadius.button,
  }) : kind = AppButtonKind.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.strong = false,
    this.small = false,
    this.height,
    this.expand = false,
    this.radius = AppRadius.button,
  }) : kind = AppButtonKind.secondary;

  final AppButtonKind kind;
  final String label;
  final VoidCallback? onPressed;
  final AppIconData? icon;
  final bool compact;
  final bool small;

  /// A w700 label on any kind ("Open Android settings", board 112).
  final bool strong;

  /// Overrides the standard height (54, or 52 when [compact]).
  final double? height;

  /// Fill the available width.
  final bool expand;

  /// Corner radius (16; "Save entry" on Weight is 18).
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final h =
        height ??
        (small
            ? AppSize.minTouch
            : compact
            ? AppSize.compactButtonHeight
            : AppSize.primaryButtonHeight);
    final enabled = onPressed != null;

    final (
      Color fill,
      Color fg,
      Color? border,
      TextStyle style,
    ) = switch (kind) {
      AppButtonKind.primary => (
        enabled ? t.primary : t.track,
        enabled ? t.onPrimary : t.muted,
        null,
        small
            ? text.buttonSmall.copyWith(fontWeight: FontWeight.w700)
            : compact
            ? text.buttonCompact.copyWith(fontWeight: FontWeight.w700)
            : text.button,
      ),
      AppButtonKind.secondary => (
        Colors.transparent,
        enabled ? t.text : t.muted,
        t.border2,
        small
            ? text.buttonSmall
            : compact
            ? text.buttonCompact
            : text.buttonSecondary,
      ),
      AppButtonKind.accentOutline => (
        Colors.transparent,
        enabled ? t.primaryText : t.muted,
        // Lime in dark; `primaryText` in light, where lime vanishes (D26).
        enabled ? t.primaryText : t.border,
        text.button,
      ),
      AppButtonKind.warning => (
        t.warningTint,
        t.warning,
        t.warning,
        text.button,
      ),
      AppButtonKind.danger || AppButtonKind.dangerConfirm => (
        Colors.transparent,
        enabled ? t.dangerText : t.muted,
        t.dangerLine,
        (compact ? text.buttonCompact : text.buttonSecondary).copyWith(
          fontWeight: kind == AppButtonKind.dangerConfirm
              ? FontWeight.w700
              : null,
        ),
      ),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: border == null
          ? BorderSide.none
          : BorderSide(
              color: border,
              width: kind == AppButtonKind.warning ? AppSize.warningOutline : 1,
            ),
    );

    Widget content = Text(
      label,
      textAlign: TextAlign.center,
      style: style.copyWith(
        color: fg,
        fontWeight: strong ? FontWeight.w700 : null,
      ),
    );
    if (icon != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon!, size: 20, strokeWidth: 2.4, color: fg),
          const SizedBox(width: AppSpace.xs),
          Flexible(child: content),
        ],
      );
    }

    final button = Semantics(
      button: true,
      enabled: enabled,
      child: PressScale(
        enabled: enabled,
        child: Material(
          color: fill,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: h,
                minWidth: AppSize.minTouch,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: Center(widthFactor: 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A text-only button in `muted` (15/w600) under the real ones: a dialog's
/// Cancel (48 high) and the rating page's Skip (44, board 171).
class QuietButton extends StatelessWidget {
  const QuietButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 48,
  });

  final String label;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.text.buttonCompact;
    return SizedBox(
      height: height,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(foregroundColor: t.muted, textStyle: style),
        child: Text(label, style: style.copyWith(color: t.muted)),
      ),
    );
  }
}
