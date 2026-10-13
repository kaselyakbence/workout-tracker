import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import 'rest_timer_controller.dart';

/// The rest timer row (wireframe 7, TIMER-2): reset, minus, `MM:SS`, plus,
/// play/pause. It repaints a few times a second while running; the time
/// itself always comes from `endsAt`.
class RestTimerBar extends ConsumerStatefulWidget {
  const RestTimerBar({super.key});

  @override
  ConsumerState<RestTimerBar> createState() => _RestTimerBarState();
}

class _RestTimerBarState extends ConsumerState<RestTimerBar> {
  Timer? _repaint;

  @override
  void dispose() {
    _repaint?.cancel();
    super.dispose();
  }

  void _syncRepaint(bool ticking) {
    if (ticking && _repaint == null) {
      _repaint = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => mounted ? setState(() {}) : null,
      );
    } else if (!ticking && _repaint != null) {
      _repaint!.cancel();
      _repaint = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final state = ref.watch(restTimerProvider);
    final timer = ref.read(restTimerProvider.notifier);
    final now = ref.watch(clockProvider).now().millisecondsSinceEpoch;
    final ticking = state.isTicking(now);
    _syncRepaint(ticking);
    final time = formatMinutesSeconds(state.displaySeconds(now));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconSquareButton(
          icon: AppIcons.reset,
          strokeWidth: 1.9,
          semanticLabel: Strings.resetRestTimer,
          onPressed: timer.reset,
        ),
        IconSquareButton(
          icon: AppIcons.minus,
          semanticLabel: Strings.decreaseRestTime,
          onPressed: () => timer.adjust(-1),
        ),
        // Shrinks rather than overflowing on narrow phones with large text.
        Flexible(
          child: Semantics(
            label: Strings.restRemaining(time),
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(time, maxLines: 1, style: context.text.timer),
            ),
          ),
        ),
        IconSquareButton(
          icon: AppIcons.plus,
          semanticLabel: Strings.increaseRestTime,
          onPressed: () => timer.adjust(1),
        ),
        Semantics(
          button: true,
          label: ticking ? Strings.pauseRestTimer : Strings.startRestTimer,
          onTap: timer.toggle,
          excludeSemantics: true,
          child: Material(
            color: t.barControl,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: timer.toggle,
              child: SizedBox.square(
                dimension: AppSize.iconButton,
                child: Center(
                  child: AppIcon(
                    ticking ? AppIcons.pause : AppIcons.play,
                    size: 20,
                    color: t.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
