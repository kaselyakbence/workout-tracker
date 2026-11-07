import 'package:flutter/material.dart';

import '../../app/motion.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/motion.dart';

/// The wireframe's switch (Settings, wireframe 13): a 52 × 30 track
/// (radius 15, 3 padding, 1 px border) with a 22 dp thumb, inside a
/// 56 × 44 touch target. On: `primary` track and border, `onPrimary` thumb
/// at the right. Off: `track` track, `border2` border, `muted` thumb
/// at the left. Tokens only; Material's Switch is not used, so its look
/// never leaks in.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;

  /// `null` disables the switch: drawn at half opacity, no tap (board
  /// 112, notifications refused).
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // The knob slides and the colours follow (ANIM-7).
    final duration = AppMotion.orNone(
      AppMotion.toggle,
      reduced: reducedMotion(context),
    );
    final curve = AppMotion.enter.curve;
    final onChanged = this.onChanged;
    final toggle = onChanged == null ? null : () => onChanged(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: toggle != null,
      label: semanticLabel,
      onTap: toggle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: toggle,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AppSize.switchTargetWidth,
          height: AppSize.minTouch,
          child: Center(
            child: Opacity(
              opacity: toggle == null ? 0.5 : 1,
              child: AnimatedContainer(
                duration: duration,
                curve: curve,
                width: AppSize.switchTrackWidth,
                height: AppSize.switchTrackHeight,
                padding: const EdgeInsets.all(AppSize.switchTrackPadding),
                decoration: BoxDecoration(
                  color: value ? t.primary : t.track,
                  borderRadius: BorderRadius.circular(AppRadius.switchTrack),
                  border: Border.all(color: value ? t.primary : t.border2),
                ),
                child: AnimatedAlign(
                  duration: duration,
                  curve: curve,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: duration,
                    curve: curve,
                    width: AppSize.switchThumb,
                    height: AppSize.switchThumb,
                    decoration: BoxDecoration(
                      color: value ? t.onPrimary : t.muted,
                      shape: BoxShape.circle,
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
