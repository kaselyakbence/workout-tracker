import 'dart:async';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import '../domain/finish_motion.dart';
import '../features/records/new_record_sheet.dart';
import '../features/records/record_providers.dart';
import '../shared/widgets/app_icon.dart';
import 'motion.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// One finish to celebrate. [seq] tells two equal finishes apart.
typedef FinishCelebration = ({int seq, FinishKind kind, String? routineName});

/// The latest finish (FIX-44). `finishEntry` plays it; the layer above the
/// navigator draws it, so it carries on across the route change.
final finishCelebrationProvider =
    NotifierProvider<FinishCelebrationController, FinishCelebration?>(
      FinishCelebrationController.new,
    );

class FinishCelebrationController extends Notifier<FinishCelebration?> {
  @override
  FinishCelebration? build() => null;

  /// Open from a finish until its animation is over and its new-record
  /// sheet, if any, is closed.
  Completer<void>? _moment;

  void play(FinishKind kind, {String? routineName}) {
    begin();
    state = (seq: (state?.seq ?? 0) + 1, kind: kind, routineName: routineName);
  }

  /// Completes when no celebration plays and no new-record sheet is open:
  /// the rating page waits for it, so it never covers either (RATE-1,
  /// A153).
  Future<void> get over => _moment?.future ?? Future.value();

  /// For [FinishCelebrationLayer], which draws the moment.
  void begin() => _moment ??= Completer<void>();
  void end() {
    _moment?.complete();
    _moment = null;
  }
}

/// Draws the finish celebrations (ANIM-1, ANIM-2) over the navigator, so
/// they stop above the ad strip (the slot is below the navigator). Never
/// takes a tap or a semantics node: input and going back stay free.
class FinishCelebrationLayer extends ConsumerStatefulWidget {
  const FinishCelebrationLayer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FinishCelebrationLayer> createState() =>
      _FinishCelebrationLayerState();
}

class _FinishCelebrationLayerState extends ConsumerState<FinishCelebrationLayer>
    with SingleTickerProviderStateMixin {
  // Reduced motion is handled by FinishMotion (a flash or a fade), so the
  // controller keeps its duration when animations are off.
  late final AnimationController _controller;
  FinishCelebration? _playing;
  var _reduced = false;
  var _hapticsDone = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
            vsync: this,
            animationBehavior: AnimationBehavior.preserve,
          )
          ..addListener(_haptics)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              setState(() => _playing = null);
              _showRecords();
            }
          });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start(FinishCelebration c) {
    setState(() {
      _playing = c;
      _reduced = reducedMotion(context);
      _hapticsDone = 0;
    });
    _controller
      ..duration = FinishMotion.total(c.kind, reduced: _reduced)
      ..forward(from: 0);
    _haptics();
  }

  /// Shows the waiting new-record sheet (PR-5) once no celebration plays:
  /// after the finish animation, over the screen the app went to, on the
  /// navigator (so it ends above the banner slot).
  Future<void> _showRecords() async {
    if (_playing != null || !mounted) return;
    final moment = ref.read(finishCelebrationProvider.notifier);
    final navigator = ref.read(routerProvider).routerDelegate.navigatorKey;
    final context = navigator.currentContext;
    final records = context == null || ref.read(newRecordsProvider) == null
        ? null
        : ref.read(newRecordsProvider.notifier).take();
    if (records != null) {
      moment.begin();
      await showNewRecordSheet(context!, records);
      // Another finish may be playing by now; it ends the moment itself.
      if (_playing != null) return;
    }
    moment.end();
  }

  Duration get _elapsed => _controller.duration! * _controller.value;

  /// Fires each haptic once, when its moment has passed.
  void _haptics() {
    final c = _playing;
    if (c == null) return;
    final moments = FinishMotion.haptics(c.kind);
    while (_hapticsDone < moments.length && _elapsed >= moments[_hapticsDone]) {
      _hapticsDone++;
      switch (c.kind) {
        case FinishKind.exercise:
          HapticFeedback.selectionClick();
        case FinishKind.routine:
          HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(finishCelebrationProvider, (_, next) {
        if (next != null) _start(next);
      })
      // Records are found just after the finish; when the animation is
      // already over (or none plays) the sheet shows at once.
      ..listen(newRecordsProvider, (_, next) {
        if (next != null) _showRecords();
      });
    final playing = _playing;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (playing != null)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  // Above the navigator there is no Material: the name
                  // would otherwise get the missing-style underline.
                  child: Material(
                    type: MaterialType.transparency,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => _FinishOverlay(
                        frame: FinishMotion.frame(
                          playing.kind,
                          _elapsed,
                          reduced: _reduced,
                        ),
                        name: playing.kind == FinishKind.routine
                            ? (playing.routineName == null
                                  ? Strings.workoutDone
                                  : Strings.routineDone(playing.routineName!))
                            : null,
                      ),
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

/// One frame: the streak, flash and edge glow painted, the check and the
/// name as widgets (storyboard 98: a 60 dp circle centred at 39 % of the
/// height, its 30 dp tick in `onPrimary`, the name below it).
class _FinishOverlay extends StatelessWidget {
  const _FinishOverlay({required this.frame, required this.name});

  final FinishFrame frame;
  final String? name;

  static const _check = 60.0;
  static const _checkCentre = 0.39;
  static const _nameGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: FinishPainter(frame: frame, color: t.mark),
            ),
          ),
          if (name != null && frame.checkOpacity > 0)
            Positioned(
              left: 24,
              right: 24,
              top: box.maxHeight * _checkCentre - _check / 2,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: frame.checkOpacity,
                    child: Transform.scale(
                      scale: frame.checkScale,
                      child: Container(
                        key: const ValueKey('finishCheck'),
                        width: _check,
                        height: _check,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: t.primary.withValues(alpha: 0x88 / 255),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: AppIcon(
                          AppIcons.tick,
                          size: 30,
                          color: t.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: _nameGap),
                  Opacity(
                    opacity: frame.nameOpacity,
                    child: Text(
                      name!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.dialogTitle.copyWith(color: t.text),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The streak, the reduced-motion outline flash and the edge glow, along
/// the content edge: inset 2 dp, corner radius 16 dp (storyboards 97, 98).
class FinishPainter extends CustomPainter {
  const FinishPainter({required this.frame, required this.color});

  final FinishFrame frame;
  final Color color;

  static const inset = 2.0;
  static const radius = 16.0;

  /// The edge glow: a 22 dp blur inside a 20 dp-radius edge (storyboard
  /// 98's inset shadow).
  static const glowBlur = 22.0;
  static const glowRadius = 20.0;

  /// The streak's glow blur (storyboard: standard deviation 2.5).
  static const streakBlur = 2.5;

  /// The edge, clockwise from the end of the top-left corner (as an SVG
  /// rect's outline starts).
  static Path edge(Size size) {
    final r = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    const k = radius;
    return Path()
      ..moveTo(r.left + k, r.top)
      ..lineTo(r.right - k, r.top)
      ..arcToPoint(Offset(r.right, r.top + k), radius: const Radius.circular(k))
      ..lineTo(r.right, r.bottom - k)
      ..arcToPoint(
        Offset(r.right - k, r.bottom),
        radius: const Radius.circular(k),
      )
      ..lineTo(r.left + k, r.bottom)
      ..arcToPoint(
        Offset(r.left, r.bottom - k),
        radius: const Radius.circular(k),
      )
      ..lineTo(r.left, r.top + k)
      ..arcToPoint(Offset(r.left + k, r.top), radius: const Radius.circular(k))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    if (frame.edgeGlow > 0) {
      final box = RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(glowRadius),
      );
      canvas
        ..save()
        ..clipRRect(box)
        ..drawRRect(
          box,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = glowBlur
            ..color = color.withValues(alpha: frame.edgeGlow)
            ..maskFilter = const MaskFilter.blur(
              BlurStyle.normal,
              glowBlur / 2,
            ),
        )
        ..restore();
    }
    if (frame.outline > 0) {
      canvas.drawPath(
        edge(size),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = FinishMotion.exerciseWidth
          ..color = color.withValues(alpha: frame.outline),
      );
    }
    final s = frame.streak;
    if (s == null || s.opacity <= 0) return;
    final metric = edge(size).computeMetrics().first;
    _dash(
      canvas,
      metric,
      s.tail,
      s.glowLength,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s.glowWidth
        ..color = color.withValues(alpha: FinishMotion.glowOpacity * s.opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, streakBlur),
    );
    _dash(
      canvas,
      metric,
      s.tail,
      s.length,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s.width
        ..color = color.withValues(alpha: s.opacity),
    );
  }

  /// The part of the edge from [tail] for [length], both in laps; it may
  /// wrap past the start.
  static void _dash(
    Canvas canvas,
    PathMetric metric,
    double tail,
    double length,
    Paint paint,
  ) {
    final total = metric.length;
    final start = (tail % 1) * total;
    final end = start + length * total;
    canvas.drawPath(metric.extractPath(start, end.clamp(0, total)), paint);
    if (end > total) canvas.drawPath(metric.extractPath(0, end - total), paint);
  }

  @override
  bool shouldRepaint(FinishPainter old) =>
      old.frame != frame || old.color != color;
}
