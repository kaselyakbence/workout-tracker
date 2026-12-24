import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/services/screen_awake.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/motion.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/hold.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/press_scale.dart';
import 'hold_clock.dart';
import 'hold_controller.dart';

/// The full-screen stopwatch (TIME-6 to TIME-10 (sprint 8), boards 139 to
/// 144): 3, 2, 1 (TIME-15 (sprint 9), boards 181, 182), the hold counting
/// up in a ring, Stop, then the result view. The chevron (or a hard right)
/// minimizes it while the hold runs on. No ad (BannerPlacement), and the
/// screen stays awake while it is open.
class StopwatchScreen extends ConsumerStatefulWidget {
  const StopwatchScreen({super.key});

  @override
  ConsumerState<StopwatchScreen> createState() => _StopwatchScreenState();
}

class _StopwatchScreenState extends ConsumerState<StopwatchScreen> {
  late final ScreenAwake _awake;

  /// The hold shown, kept after Add or Discard ends it, so the screen
  /// does not blank while it closes.
  Hold? _last;

  /// The stored hold has been read back (TIME-13): only then does "no
  /// hold" mean there is nothing to show.
  var _restored = false;

  @override
  void initState() {
    super.initState();
    _awake = ref.read(screenAwakeProvider);
    unawaited(_awake.keepOn(true));
    unawaited(
      ref.read(holdProvider.notifier).restored.then((_) {
        if (mounted) setState(() => _restored = true);
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_awake.keepOn(false));
    super.dispose();
  }

  /// Back to the exercise's Log (TIME-10), whatever was below.
  void _leave(String exerciseId) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.exercise(exerciseId));
    }
  }

  void _add(Hold hold, int seconds) {
    unawaited(ref.read(holdProvider.notifier).add(seconds));
    _leave(hold.exerciseId);
  }

  void _discard(Hold hold) {
    ref.read(holdProvider.notifier).discard();
    _leave(hold.exerciseId);
  }

  @override
  Widget build(BuildContext context) {
    final hold = ref.watch(holdProvider) ?? _last;
    if (hold == null) {
      // Nothing to show (opened with no hold): go back.
      if (_restored) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) AppScaffold.popOrHome(context);
        });
      }
      return const AppScaffold(
        title: '',
        leading: AppBarLeading.minimize,
        body: SizedBox.shrink(),
      );
    }
    _last = hold;
    final exercise = ref.watch(exerciseByIdProvider(hold.exerciseId)).value;
    final name = exercise?.name ?? '';
    final kg = hold.weightKg;
    var subtitle = Strings.holdSet(hold.setNumber);
    if (kg != null && exercise != null) {
      final unit = exercise.effectiveWeightUnit(
        ref.watch(currentSettingsProvider),
      );
      final weight = ref.watch(numberFormatterProvider).weight(kg, unit);
      subtitle = Strings.holdSetWeight(
        hold.setNumber,
        '$weight ${Strings.unitLabel(unit)}',
      );
    }
    return AppScaffold(
      title: name,
      titleWidget: _Header(name: name, subtitle: subtitle),
      leading: AppBarLeading.minimize,
      onLeadingPressed: () => _leave(hold.exerciseId),
      body: hold.isRunning
          ? _RunningView(
              hold: hold,
              onStop: ref.read(holdProvider.notifier).stop,
              onStartNow: ref.read(holdProvider.notifier).startNow,
              onCancel: () => _discard(hold),
            )
          : _ResultView(
              hold: hold,
              onAdd: (seconds) => _add(hold, seconds),
              onDiscard: () => _discard(hold),
            ),
    );
  }
}

/// The exercise (18 bold, line 22) and "Set 4 · 10 kg" (12, line 16).
class _Header extends StatelessWidget {
  const _Header({required this.name, required this.subtitle});

  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.holdTitle,
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.hint,
          ),
        ],
      ),
    );
  }
}

/// Boards 139, 140, 144: the ring with the time, the goal line, "Last set"
/// and Stop. In the lead-in (boards 181, 182): the countdown in a draining
/// ring, "Get ready", the goal line, "Last set", Start now and Cancel.
class _RunningView extends StatelessWidget {
  const _RunningView({
    required this.hold,
    required this.onStop,
    required this.onStartNow,
    required this.onCancel,
  });

  final Hold hold;
  final VoidCallback onStop;
  final VoidCallback onStartNow;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final last = hold.lastSetSeconds;
    return HoldClock(
      hold: hold,
      builder: (context, now) {
        final elapsed = now.elapsed;
        final leadIn = now.leadIn > 0;
        final goal = hold.goalSeconds;
        final over = hold.hasGoal && elapsed >= goal;
        final Widget under;
        if (!hold.hasGoal) {
          under = Text(Strings.noTarget, style: text.holdOf);
        } else if (over) {
          under = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIcons.tick, size: 20, strokeWidth: 2.4, color: t.mark),
              const SizedBox(width: 6),
              Text('+${formatHold(elapsed - goal)}', style: text.holdOvertime),
            ],
          );
        } else {
          under = Text(Strings.holdOf(formatHold(goal)), style: text.holdOf);
        }
        final note = leadIn
            ? (hold.hasGoal
                  ? Strings.holdOf(formatHold(goal))
                  : Strings.noTarget)
            : !hold.hasGoal
            ? Strings.ringIsOneMinute
            : over
            ? Strings.goalReached
            : '';
        final time = formatHold(elapsed);
        return Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screen,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: _Ring(
                        // Start now moves the start: the ring begins again
                        // instead of gliding there.
                        key: ValueKey(hold.startedAtMillis),
                        size: AppSize.holdRing,
                        elapsed: leadIn ? -now.leadIn : elapsed,
                        goalSeconds: goal,
                        glide: true,
                        child: Semantics(
                          liveRegion: false,
                          label: leadIn
                              ? Strings.startingIn(now.leadIn)
                              : Strings.holdElapsed(time),
                          excludeSemantics: true,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: leadIn
                                ? [
                                    Text(
                                      '${now.leadIn}',
                                      style: text.leadInCount,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      Strings.getReady,
                                      style: text.getReady,
                                    ),
                                  ]
                                : [
                                    Text(
                                      time,
                                      style: text.stopwatchTime.copyWith(
                                        color: t.mark,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpace.sm),
                                    under,
                                  ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // The board's 20 px box (an empty note keeps its place),
                    // scaled with the font. The 16 px line is taller than
                    // that: it overflows visibly, as in the board's CSS,
                    // instead of being clipped (Y8).
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(20),
                      child: OverflowBox(
                        maxHeight: double.infinity,
                        alignment: Alignment.topCenter,
                        child: Text(
                          note,
                          textAlign: TextAlign.center,
                          style: leadIn ? text.leadInTarget : text.holdNote,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: AppSize.minTouch,
                      child: last == null
                          ? null
                          : MergeSemantics(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppIcon(
                                    AppIcons.lastSetClock,
                                    size: 16,
                                    color: t.muted,
                                  ),
                                  const SizedBox(width: AppSpace.xs),
                                  Text(
                                    Strings.lastSet,
                                    style: text.inlineMuted,
                                  ),
                                  const SizedBox(width: AppSpace.xs),
                                  Text(formatHold(last), style: text.mono),
                                ],
                              ),
                            ),
                    ),
                    if (leadIn) ...[
                      const SizedBox(height: AppSpace.xxs),
                      _StartNow(onPressed: onStartNow),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                0,
                AppSpace.screen,
                28,
              ),
              child: _HoldButton(
                height: AppSize.stopButton,
                radius: AppRadius.stopButton,
                filled: !leadIn,
                outline: t.border2,
                semanticLabel: leadIn ? Strings.cancel : Strings.stop,
                onPressed: leadIn ? onCancel : onStop,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    leadIn
                        ? AppIcon(
                            AppIcons.close,
                            size: 22,
                            strokeWidth: 2.4,
                            color: t.text,
                          )
                        : AppIcon(
                            AppIcons.stopSquare,
                            size: 22,
                            color: t.onPrimary,
                          ),
                    const SizedBox(width: AppSpace.md),
                    Text(
                      leadIn ? Strings.cancel : Strings.stop,
                      style: leadIn
                          ? text.stopButton.copyWith(color: t.text)
                          : text.stopButton,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The lead-in's quiet link (TIME-16): 15 bold, a 44 dp target.
class _StartNow extends StatelessWidget {
  const _StartNow({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: Strings.startNow,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          height: AppSize.minTouch,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Center(
            widthFactor: 1,
            child: Text(
              Strings.startNow,
              style: context.text.holdDiscard.copyWith(
                color: context.tokens.primaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Boards 141 to 143 (and 144's result): "YOU HELD", the time, the goal
/// line, the Add buttons (the suggested one filled) and Discard.
class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.hold,
    required this.onAdd,
    required this.onDiscard,
  });

  final Hold hold;
  final ValueChanged<int> onAdd;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final held = hold.elapsedSeconds(0);
    final result = HoldRules.result(held, hold.goalSeconds);
    final goal = formatHold(hold.goalSeconds);
    final line = result.line;
    final lineText = switch (line.seconds) {
      null => Strings.noTarget,
      final s when line.isShort => Strings.holdGoalShort(goal, formatHold(s)),
      final s => Strings.holdGoalOver(goal, formatHold(s)),
    };
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: Center(
              child: _Ring(
                size: AppSize.holdResultRing,
                elapsed: held,
                goalSeconds: hold.goalSeconds,
                glide: false,
                child: MergeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(Strings.youHeld, style: text.sectionLabel),
                      Text(formatHold(held), style: text.stopwatchHeld),
                      Text(lineText, style: text.holdResultLine),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.xl,
          ),
          child: Column(
            children: [
              for (final (i, choice) in result.choices.indexed) ...[
                _Choice(
                  choice: choice,
                  filled: i == 0,
                  onPressed: () => onAdd(choice.seconds),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              _DiscardButton(onPressed: onDiscard),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Add 1:00" over "your goal": filled (the suggestion) or outlined.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.choice,
    required this.filled,
    required this.onPressed,
  });

  final HoldChoice choice;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final fg = filled ? t.onPrimary : t.primaryText;
    final title = Strings.addHold(formatHold(choice.seconds));
    final sub = switch (choice.kind) {
      HoldChoiceKind.goal => Strings.yourGoal,
      HoldChoiceKind.held => Strings.whatYouHeld,
      HoldChoiceKind.longest => Strings.longestHoldSet,
    };
    return _HoldButton(
      height: AppSize.holdChoice,
      radius: AppRadius.holdChoice,
      filled: filled,
      semanticLabel: '$title, $sub',
      onPressed: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: text.dialogTitle.copyWith(color: fg)),
          Opacity(
            opacity: filled ? 0.8 : 0.85,
            child: Text(sub, style: text.fieldLabel.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

class _DiscardButton extends StatelessWidget {
  const _DiscardButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: Strings.discard,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: SizedBox(
          height: AppSize.minTouch,
          width: double.infinity,
          child: Center(
            child: Text(Strings.discard, style: context.text.holdDiscard),
          ),
        ),
      ),
    );
  }
}

/// The stopwatch's big buttons: a `primary` fill, or an [outline] (`mark`
/// unless given).
class _HoldButton extends StatelessWidget {
  const _HoldButton({
    required this.height,
    required this.radius,
    required this.filled,
    this.outline,
    required this.semanticLabel,
    required this.onPressed,
    required this.child,
  });

  final double height;
  final double radius;
  final bool filled;
  final Color? outline;
  final String semanticLabel;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: filled
          ? BorderSide.none
          : BorderSide(
              color: outline ?? t.mark,
              width: AppSize.holdChoiceOutline,
            ),
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onPressed,
      child: PressScale(
        enabled: true,
        child: Material(
          color: filled ? t.primary : Colors.transparent,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onPressed,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The progress ring (TIME-6): `track` underneath, the hold in `mark`
/// clockwise from the top, and past the goal a `text` arc (board 140).
/// Before the start ([elapsed] below 0) what is left of the lead-in in
/// `muted`, draining (TIME-16, boards 181, 182).
/// While it runs it glides into each next second ([AppMotion.holdRing]);
/// with reduced motion it steps.
class _Ring extends StatelessWidget {
  const _Ring({
    super.key,
    required this.size,
    required this.elapsed,
    required this.goalSeconds,
    required this.glide,
    required this.child,
  });

  final double size;
  final int elapsed;
  final int goalSeconds;
  final bool glide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final reduced = reducedMotion(context);
    final smooth = glide && !reduced;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(size, constraints.biggest.shortestSide);
        return SizedBox.square(
          dimension: side,
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: elapsed.toDouble(),
              end: smooth ? elapsed + 1.0 : elapsed.toDouble(),
            ),
            duration: smooth ? AppMotion.holdRing : Duration.zero,
            curve: MotionCurve.linear.curve,
            builder: (context, value, child) {
              final ring = HoldRules.ring(value, goalSeconds);
              return CustomPaint(
                painter: _RingPainter(
                  leadIn: ring.leadIn,
                  progress: ring.progress,
                  overtime: ring.overtime,
                  rest: t.muted,
                  track: t.track,
                  mark: t.mark,
                  over: t.text,
                ),
                child: child,
              );
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSize.holdRingStroke * 2),
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.leadIn,
    required this.progress,
    required this.overtime,
    required this.rest,
    required this.track,
    required this.mark,
    required this.over,
  });

  final double leadIn;
  final double progress;
  final double overtime;

  /// What is left of the lead-in.
  final Color rest;
  final Color track;
  final Color mark;
  final Color over;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = AppSize.holdRingStroke;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - stroke / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    Paint paint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, paint(track)..strokeCap = StrokeCap.butt);
    void arc(double fraction, Color c) {
      if (fraction <= 0) return;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * math.min(fraction, 1),
        false,
        paint(c),
      );
    }

    arc(leadIn, rest);
    arc(progress, mark);
    arc(overtime, over);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.leadIn != leadIn ||
      old.progress != progress ||
      old.overtime != overtime ||
      old.rest != rest ||
      old.track != track ||
      old.mark != mark ||
      old.over != over;
}
