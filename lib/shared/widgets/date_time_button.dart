import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// The Log screen's date/time button (wireframes 7 and 42, LOG-1'): 54 x 54,
/// `lineStrong` outline, radius 16, the calendar-clock icon (22, stroke 1.9)
/// and a 9 dp accent dot (`accentText`) at the top right when the session's
/// time was changed (LOG-12).
class DateTimeButton extends StatelessWidget {
  const DateTimeButton({
    super.key,
    required this.changed,
    required this.semanticLabel,
    required this.onPressed,
    this.semanticValue,
  });

  final bool changed;
  final String semanticLabel;

  /// Read after the label, e.g. the changed time.
  final String? semanticValue;
  final VoidCallback onPressed;

  static const size = AppSize.primaryButtonHeight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
      side: BorderSide(color: t.lineStrong),
    );
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      value: semanticValue,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CalendarClockIcon(maskColor: t.surfaceDeep, color: t.text),
                if (changed)
                  Positioned(
                    // Markup: right 9, top 9 inside the 1 dp border.
                    right: 9 + AppSize.border,
                    top: 9 + AppSize.border,
                    child: Container(
                      key: const ValueKey('dateTimeChangedDot'),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        // `accentText`: the lime is too faint on light
                        // backgrounds for a state marker (same as dark).
                        color: t.accentText,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
