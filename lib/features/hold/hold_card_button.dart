import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';

/// The Time card's corner button (TIME-5 (sprint 8)): a 44 dp target with
/// a 34 dp disc. Idle, an outlined play that starts the stopwatch (boards
/// 133, 134); while a hold is on, a filled stop (board 135). Disabled
/// (35 %), it does nothing: another exercise's hold is on, or a set is
/// being edited.
class HoldCardButton extends StatelessWidget {
  const HoldCardButton({
    super.key,
    required this.running,
    required this.onPressed,
  });

  final bool running;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: running ? Strings.stopStopwatch : Strings.startStopwatch,
      onTap: onPressed,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Padding(
            // Markup: a 44 dp target 6 from the card's inner edge
            // (margin-right -8 on 14 of padding); the slot sits at 4.
            padding: const EdgeInsets.only(right: 2),
            child: SizedBox.square(
              dimension: AppSize.minTouch,
              child: Center(
                child: Container(
                  width: AppSize.holdDisc,
                  height: AppSize.holdDisc,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: running ? t.primary : null,
                    border: running
                        ? null
                        : Border.all(
                            color: t.mark,
                            width: AppSize.holdDiscOutline,
                          ),
                  ),
                  child: Center(
                    child: AppIcon(
                      running ? AppIcons.stopSquare : AppIcons.play,
                      size: 16,
                      color: running ? t.onPrimary : t.mark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
