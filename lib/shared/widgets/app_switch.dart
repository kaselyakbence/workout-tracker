import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The wireframe's switch (Settings, wireframe 13): a 52 × 30 track
/// (radius 15, 3 padding, 1 px border) with a 22 dp thumb, inside a
/// 56 × 44 touch target. On: `accent` track and border, `onAccent` thumb
/// at the right. Off: `raised` track, `lineStrong` border, `muted` thumb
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
  final ValueChanged<bool> onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    void toggle() => onChanged(!value);
    return Semantics(
      container: true,
      toggled: value,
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
            child: Container(
              width: AppSize.switchTrackWidth,
              height: AppSize.switchTrackHeight,
              padding: const EdgeInsets.all(AppSize.switchTrackPadding),
              decoration: BoxDecoration(
                color: value ? t.accent : t.raised,
                borderRadius: BorderRadius.circular(AppRadius.switchTrack),
                border: Border.all(color: value ? t.accent : t.lineStrong),
              ),
              child: Align(
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: AppSize.switchThumb,
                  height: AppSize.switchThumb,
                  decoration: BoxDecoration(
                    color: value ? t.onAccent : t.muted,
                    shape: BoxShape.circle,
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
