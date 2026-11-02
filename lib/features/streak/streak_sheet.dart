import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/motion.dart';
import '../../core/strings.dart';
import '../../domain/sparkle_motion.dart';
import '../../domain/streaks.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/flame_square.dart';
import 'streak_pill.dart';

/// The streak details sheet (STREAK-11 to STREAK-13, screen 40): padding
/// 10 / 20 / 22, the flame block with the current and best streak, a
/// hairline, then the last 12 weeks as dots. With a workout in all 12
/// weeks it shows the perfect state (FIX-39, screen 83).
Future<void> showStreakSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  title: null,
  semanticLabel: Strings.streakDetails,
  topGap: 10,
  handleGap: 14,
  bottomGap: 22,
  builder: (_) => const _StreakSheetBody(),
);

class _StreakSheetBody extends ConsumerStatefulWidget {
  const _StreakSheetBody();

  @override
  ConsumerState<_StreakSheetBody> createState() => _StreakSheetBodyState();
}

/// Plays the perfect state's animation once per opening (FIX-39c, ANIM-3):
/// the dots fill left to right, then the ring pulses; then the sparkles
/// twinkle and drift (ANIM-4) until the sheet closes. Reduced motion shows
/// the still state at once.
class _StreakSheetBodyState extends ConsumerState<_StreakSheetBody>
    with TickerProviderStateMixin {
  late final AnimationController _controller;

  /// The sparkles' loop: a ticker, so it only gets frames while the sheet
  /// is on screen (it is muted under another route, and the app draws no
  /// frames in the background); it is disposed with the sheet.
  late final Ticker _loop;
  final _loopTime = ValueNotifier(Duration.zero);
  var _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: PerfectStreakMotion.total,
    )..addStatusListener(_opened);
    _loop = createTicker((elapsed) => _loopTime.value = elapsed);
  }

  void _opened(AnimationStatus status) {
    if (status.isCompleted && mounted && !_loop.isActive) _loop.start();
  }

  @override
  void dispose() {
    _loop.dispose();
    _controller.dispose();
    _loopTime.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sheet = ref.watch(streakSheetProvider);
    if (sheet == null) return const SizedBox.shrink();
    final perfect = sheet.perfect;
    final still = reducedMotion(context);
    if (perfect && !still && !_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    }
    if (still && _loop.isActive) _loop.stop();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _content(
        context,
        sheet,
        // Not perfect, or no motion: the end state.
        progress: perfect && !still ? _controller.value : 1,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    StreakSheet sheet, {
    required double progress,
  }) {
    final t = context.tokens;
    final text = context.text;
    final perfect = sheet.perfect;
    final flameRow = Semantics(
      container: true,
      label: Strings.streakSemantics(sheet.current, sheet.best),
      excludeSemantics: true,
      child: Row(
        children: [
          Transform.scale(
            scale: perfect ? PerfectStreakMotion.ringScale(progress) : 1,
            child: FlameSquare(ringed: perfect),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.weeks(sheet.current), style: text.streakValue),
                const SizedBox(height: 1),
                Text(Strings.currentStreakNote, style: text.secondary),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Strings.best, style: text.caption),
              const SizedBox(height: 1),
              Text(Strings.weeks(sheet.best), style: text.monoSet),
            ],
          ),
        ],
      ),
    );
    final dots = Semantics(
      image: true,
      label: perfect
          ? Strings.perfectStreakDotsSemantics
          : Strings.streakDotsSemantics(
              trained: sheet.trained,
              current: sheet.current,
              thisWeekOpen: sheet.thisWeekOpen,
            ),
      excludeSemantics: true,
      child: _WeekDots(
        weeks: sheet.weeks,
        thisWeekOpen: sheet.thisWeekOpen,
        fill: perfect
            ? (i) => PerfectStreakMotion.dotFill(i, progress)
            : (_) => 1,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (perfect)
          _Sparkles(
            _Sparkles.aroundFlame,
            first: 0,
            time: _loopTime,
            child: flameRow,
          )
        else
          flameRow,
        const SizedBox(height: 14),
        Container(height: AppSize.border, color: t.border),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  Strings.lastTwelveWeeks.toUpperCase(),
                  style: text.sectionLabel,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (perfect) ...[
                  // Marks on the sheet: primaryText (FIX-39d).
                  AppIcon(
                    AppIcons.star,
                    size: AppSize.perfectStar,
                    color: t.primaryText,
                  ),
                  const SizedBox(width: AppSpace.xs),
                ],
                Text(
                  Strings.weeksOf(sheet.trained, StreakRules.windowWeeks),
                  style: perfect
                      ? text.monoSmall.copyWith(color: t.primaryText)
                      : text.monoSmall,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (perfect)
          _Sparkles(
            _Sparkles.aroundDots,
            first: _Sparkles.aroundFlame.length,
            time: _loopTime,
            child: dots,
          )
        else
          dots,
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(Strings.twelveWeeksAgo, style: text.caption),
              Text(Strings.thisWeek, style: text.caption),
            ],
          ),
        ),
      ],
    );
  }
}

/// The perfect streak's timing (FIX-39c, PROPOSED): dot `i` fills over
/// [dotFade] starting `i` × [dotStep], then the flame block pulses (scale
/// 1.00 to [peakScale] and back) over [pulse].
abstract final class PerfectStreakMotion {
  static final dotStep = AppMotion.dotStep.inMilliseconds;
  static final dotFade = AppMotion.dotFade.inMilliseconds;
  static final pulse = AppMotion.pulse.inMilliseconds;
  static const peakScale = AppMotion.pulseScale;

  static final _pulseStart = dotStep * (StreakRules.windowWeeks - 1) + dotFade;
  static final total = Duration(milliseconds: _pulseStart + pulse);

  /// How far dot [i] is filled (0 to 1) at [progress] of [total].
  static double dotFill(int i, double progress) {
    final at = progress * total.inMilliseconds - dotStep * i;
    return (at / dotFade).clamp(0.0, 1.0);
  }

  /// The block's scale at [progress]: up and back down during the pulse.
  static double ringScale(double progress) {
    final at = (progress * total.inMilliseconds - _pulseStart) / pulse;
    if (at <= 0 || at >= 1) return 1;
    final up = at < 0.5 ? at * 2 : (1 - at) * 2;
    return 1 + (peakScale - 1) * AppMotion.loop.curve.transform(up);
  }
}

/// Small four-point sparkles around [child] (wireframe 83, FIX-39b), placed
/// as the board places them but relative to the flame row or the dot row,
/// so they follow the layout at other widths and text sizes. They twinkle
/// and drift with [time] (ANIM-4, `SparkleMotion`); only they repaint.
class _Sparkles extends StatelessWidget {
  const _Sparkles(
    this.sparkles, {
    required this.first,
    required this.time,
    required this.child,
  });

  /// (start, top, end, size), with one of start and end null: the board's
  /// sheet coordinates less the content origin (20, 28), the ones on the
  /// right measured from the end.
  final List<(double?, double, double?, double)> sparkles;

  /// The first sparkle's number in `SparkleMotion`.
  final int first;
  final ValueListenable<Duration> time;
  final Widget child;

  static const aroundFlame = [
    (-12.0, -6.0, null, 12.0),
    (56.0, 2.0, null, 9.0),
    (50.0, 56.0, null, 8.0),
    (null, 0.0, 60.0, 10.0),
    (null, 34.0, 23.0, 7.0),
  ];
  static const aroundDots = [
    (-17.0, -10.0, null, 9.0),
    (null, -6.0, -16.0, 9.0),
  ];

  @override
  Widget build(BuildContext context) {
    // Marks on the sheet: primaryText (FIX-39d).
    final color = context.tokens.primaryText;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        for (final (i, (start, top, end, size)) in sparkles.indexed)
          PositionedDirectional(
            start: start,
            top: top,
            end: end,
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: ValueListenableBuilder(
                  valueListenable: time,
                  builder: (context, elapsed, icon) {
                    final f = SparkleMotion.frame(first + i, elapsed);
                    // Transform and opacity only (ANIM-10).
                    return Transform.translate(
                      offset: Offset(f.dx, f.dy),
                      child: Transform.scale(
                        scale: f.scale,
                        child: Opacity(opacity: f.opacity, child: icon),
                      ),
                    );
                  },
                  child: AppIcon(AppIcons.sparkle, size: size, color: color),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 12 static 22 dp dots spread across the width, oldest first (STREAK-12,
/// STREAK-13): accent for a trained week, `border` for a missed one, and an
/// accent ring for this week until it has a finished workout.
class _WeekDots extends StatelessWidget {
  const _WeekDots({
    required this.weeks,
    required this.thisWeekOpen,
    required this.fill,
  });

  final List<bool> weeks;
  final bool thisWeekOpen;

  /// How far each trained dot is filled (0 to 1): the perfect state's
  /// animation (FIX-39c); 1 otherwise.
  final double Function(int) fill;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // This week's dot, ringed while it is open (StreakSheet.thisWeekOpen).
    final ring = thisWeekOpen ? weeks.length - 1 : -1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < weeks.length; i++)
          Container(
            width: AppSize.streakDot,
            height: AppSize.streakDot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Dots are marks: primaryText keeps them visible in light
              // mode (D26).
              color: weeks[i]
                  ? Color.lerp(t.border, t.primaryText, fill(i))
                  : i == ring
                  ? null
                  : t.border,
              border: i == ring
                  ? Border.all(
                      color: t.primaryText,
                      width: AppSize.streakDotRing,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
