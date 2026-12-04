import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../domain/typed_time.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../hold/hold_controller.dart';
import 'exercise_rest_time.dart';
import 'rest_timer_controller.dart';

/// The rest timer row (wireframe 7, TIMER-2): reset, minus, `MM:SS`, plus,
/// play/pause. It repaints a few times a second while running; the time
/// itself always comes from `endsAt`.
///
/// Idle, it shows [exerciseId]'s rest time (TIMER-10), and minus/plus
/// step that rest time (saved for the exercise, TIMER-3'). Running or
/// paused, minus/plus change only the remaining time.
class RestTimerBar extends ConsumerStatefulWidget {
  const RestTimerBar({super.key, required this.exerciseId});

  final String exerciseId;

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
    final rest = ref.watch(exerciseRestSecondsProvider(widget.exerciseId));
    final now = ref.watch(clockProvider).now().millisecondsSinceEpoch;
    final ticking = state.isTicking(now);
    _syncRepaint(ticking);
    final time = formatMinutesSeconds(
      state.displaySeconds(now, restSeconds: rest),
    );

    void adjust(int steps) {
      // Read now, not at build time: the run may have ended meanwhile.
      final current = ref.read(restTimerProvider);
      final at = ref.read(clockProvider).now().millisecondsSinceEpoch;
      if (current.isIdle(at)) {
        unawaited(
          ref.read(exerciseRestWriterProvider).adjust(widget.exerciseId, steps),
        );
      } else {
        timer.adjust(steps);
      }
    }

    // POP-4: the number types this exercise's rest time; while the timer
    // runs (or is paused) it also sets the time left.
    Future<void> type() async {
      final at = ref.read(clockProvider).now().millisecondsSinceEpoch;
      final current = ref.read(restTimerProvider);
      final running = !current.isIdle(at);
      final ownRest = ref.read(exerciseRestSecondsProvider(widget.exerciseId));
      final seconds = await showTypedTimeDialog(
        context: context,
        title: Strings.fieldRestTime,
        note: running ? Strings.restTimeRunningNote : Strings.restTimeNote,
        initialSeconds: running
            ? current.displaySeconds(at, restSeconds: ownRest)
            : ownRest,
        kind: TypedTimeKind.rest,
      );
      if (seconds == null || !mounted) return;
      final writer = ref.read(exerciseRestWriterProvider);
      // Read the timer again: it may have ended while the pop-up was open.
      timer.setRemaining(seconds);
      await writer.set(widget.exerciseId, seconds);
    }

    // TIME-11 (sprint 8): a hold never runs together with the rest timer,
    // so its play is off while one runs (A121).
    final holdRuns = ref.watch(holdProvider)?.isRunning ?? false;
    final VoidCallback? toggle = holdRuns
        ? null
        : () => timer.toggle(
            restSeconds: ref.read(
              exerciseRestSecondsProvider(widget.exerciseId),
            ),
            exerciseId: widget.exerciseId,
          );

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
          onPressed: () => adjust(-1),
        ),
        // Shrinks rather than overflowing on narrow phones with large text.
        // Tappable since sprint 8 (POP-4), with a 44 dp tap area.
        Flexible(
          child: Semantics(
            button: true,
            label: Strings.restTimeTap(time),
            onTap: type,
            excludeSemantics: true,
            child: InkWell(
              onTap: type,
              borderRadius: BorderRadius.circular(AppRadius.iconButton),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSize.iconButton,
                  minWidth: AppSize.iconButton,
                ),
                child: Center(
                  widthFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(time, maxLines: 1, style: context.text.timer),
                  ),
                ),
              ),
            ),
          ),
        ),
        IconSquareButton(
          icon: AppIcons.plus,
          semanticLabel: Strings.increaseRestTime,
          onPressed: () => adjust(1),
        ),
        Semantics(
          button: true,
          label: ticking ? Strings.pauseRestTimer : Strings.startRestTimer,
          enabled: toggle != null,
          onTap: toggle,
          excludeSemantics: true,
          child: Material(
            color: t.track,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: toggle,
              child: SizedBox.square(
                dimension: AppSize.iconButton,
                child: Center(
                  child: AppIcon(
                    ticking ? AppIcons.pause : AppIcons.play,
                    size: 20,
                    color: toggle == null ? t.muted : t.text,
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
