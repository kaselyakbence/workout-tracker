import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'chart_grid.dart';

/// A place on a [LineChart]: 0 (left, bottom) to 1 (right, top).
typedef ChartPoint = ({double x, double y});

/// A label under a [LineChart], centred on [x].
typedef ChartXLabel = ({double x, String text});

/// The tapped point of a [LineChart] and its label: the text and, in mono,
/// the value after it.
typedef ChartMark = ({ChartPoint at, String text, String value});

/// A line on a real time axis (boards 190 and 191, BODY-15): it always fits
/// the width and never scrolls. Dots for single values sit behind the
/// [line]; a line of one point is a dot (BODY-22).
///
/// Only taps are used, never a drag, so a swipe that starts on the chart
/// still changes the tab (BODY-20).
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.line,
    this.dots = const [],
    required this.yLabels,
    required this.xLabels,
    this.mark,
    this.onTap,
    this.onTapOutside,
  });

  /// Left to right.
  final List<ChartPoint> line;
  final List<ChartPoint> dots;

  /// Bottom first (5 for the 4 bands).
  final List<String> yLabels;

  /// The sets of x labels to choose from, the fullest first: the first one
  /// that fits whole is drawn (BODY-19).
  final List<List<ChartXLabel>> xLabels;

  final ChartMark? mark;

  /// A tap, as a place on the chart; it can lie outside 0 to 1.
  final ValueChanged<ChartPoint>? onTap;
  final VoidCallback? onTapOutside;

  // The boards' numbers, dp.
  static const height = 250.0;
  static const plotTop = 10.0;
  static const baseline = 222.0;
  static const lineWidth = 2.5;
  static const dotRadius = 2.8;
  static const dotOpacity = 0.42;
  static const _xLabelTop = 233.0;
  static const _yLabelWidth = 22.0;
  static const _yLabelGap = 8.0;

  /// Between the grid's left end and the first day, the last day and the
  /// right edge, and the grid's right end and that edge.
  static const _before = 8.0;
  static const _after = 14.0;
  static const _gridAfter = 2.0;

  /// The least space between two x labels.
  static const xLabelGap = 8.0;

  /// The dot of a line with a single point.
  static const _singleRadius = 4.0;
  static const _markRadius = 5.5;
  static const _markOutline = 2.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final axisStyle = context.text.monoAxis;
    final scaler = MediaQuery.textScalerOf(context);
    final left =
        yLabels
            .map((l) => measureChartText(l, axisStyle, scaler).width)
            .fold(_yLabelWidth, math.max) +
        _yLabelGap;
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final plot = _Plot(axis: left, width: box.maxWidth);
          return TapRegion(
            onTapOutside: onTapOutside == null ? null : (_) => onTapOutside!(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: onTap == null
                  ? null
                  : (d) => onTap!(plot.at(d.localPosition)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _LinePainter(
                        tokens: t,
                        plot: plot,
                        line: line,
                        dots: dots,
                        yLabels: yLabels,
                        xLabels: placeXLabels(
                          xLabels,
                          width: plot.width,
                          centre: plot.x,
                          widthOf: (s) =>
                              measureChartText(s, axisStyle, scaler).width,
                        ),
                        mark: mark?.at,
                        labelStyle: axisStyle,
                        textScaler: scaler,
                      ),
                    ),
                  ),
                  if (mark case final mark?)
                    Positioned.fill(
                      child: CustomSingleChildLayout(
                        delegate: _MarkLabelLayout(plot.offsetOf(mark.at)),
                        child: _MarkLabel(mark),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// The first of [sets] whose labels keep their distance, each moved
  /// inwards where it would cross an edge of [width] (BODY-19). The last set
  /// should be a single label, which always fits.
  @visibleForTesting
  static List<({double left, String text})> placeXLabels(
    List<List<ChartXLabel>> sets, {
    required double width,
    required double Function(double x) centre,
    required double Function(String text) widthOf,
  }) {
    var placed = <({double left, String text})>[];
    for (final set in sets) {
      placed = [];
      var free = double.negativeInfinity;
      var fits = true;
      for (final label in set) {
        final own = widthOf(label.text);
        final left = (centre(label.x) - own / 2)
            .clamp(0, math.max(0, width - own))
            .toDouble();
        if (left < free) {
          fits = false;
          break;
        }
        free = left + own + xLabelGap;
        placed.add((left: left, text: label.text));
      }
      if (fits) return placed;
    }
    return placed;
  }
}

/// Where things are on the canvas: [axis] is the grid's left end.
@immutable
class _Plot {
  const _Plot({required this.axis, required this.width});

  final double axis;
  final double width;

  double get _first => axis + LineChart._before;
  double get _last => width - LineChart._after;
  double get gridRight => width - LineChart._gridAfter;

  double x(double fraction) => _first + (_last - _first) * fraction;

  double y(double fraction) =>
      LineChart.baseline -
      (LineChart.baseline - LineChart.plotTop) * fraction.clamp(0, 1);

  Offset offsetOf(ChartPoint p) => Offset(x(p.x), y(p.y));

  ChartPoint at(Offset o) => (
    x: (o.dx - _first) / (_last - _first),
    y: (LineChart.baseline - o.dy) / (LineChart.baseline - LineChart.plotTop),
  );

  @override
  bool operator ==(Object other) =>
      other is _Plot && other.axis == axis && other.width == width;

  @override
  int get hashCode => Object.hash(axis, width);
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.tokens,
    required this.plot,
    required this.line,
    required this.dots,
    required this.yLabels,
    required this.xLabels,
    required this.mark,
    required this.labelStyle,
    required this.textScaler,
  });

  final AppTokens tokens;
  final _Plot plot;
  final List<ChartPoint> line;
  final List<ChartPoint> dots;
  final List<String> yLabels;
  final List<({double left, String text})> xLabels;
  final ChartPoint? mark;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    paintChartGrid(
      canvas,
      tokens,
      left: plot.axis,
      right: plot.gridRight,
      dashed: [
        for (final f in const [1.0, 0.75, 0.5, 0.25]) plot.y(f),
      ],
      baseline: LineChart.baseline,
    );
    for (final (i, label) in yLabels.indexed) {
      final tp = layoutChartText(label, labelStyle, textScaler);
      tp.paint(
        canvas,
        Offset(
          plot.axis - LineChart._yLabelGap - tp.width,
          plot.y(i / (yLabels.length - 1)) - tp.height / 2,
        ),
      );
      tp.dispose();
    }
    for (final label in xLabels) {
      final tp = layoutChartText(label.text, labelStyle, textScaler);
      tp.paint(canvas, Offset(label.left, LineChart._xLabelTop));
      tp.dispose();
    }

    final color = tokens.mark;
    final dot = Paint()
      ..color = color.withValues(alpha: color.a * LineChart.dotOpacity);
    for (final p in dots) {
      canvas.drawCircle(plot.offsetOf(p), LineChart.dotRadius, dot);
    }
    final at = mark == null ? null : plot.offsetOf(mark!);
    if (at != null) {
      canvas.drawLine(
        Offset(at.dx, LineChart.plotTop),
        Offset(at.dx, LineChart.baseline),
        Paint()
          ..color = tokens.muted
          ..strokeWidth = 1,
      );
    }
    if (line.length == 1) {
      canvas.drawCircle(
        plot.offsetOf(line.single),
        LineChart._singleRadius,
        Paint()..color = color,
      );
    } else if (line.isNotEmpty) {
      canvas.drawPath(
        Path()..addPolygon([for (final p in line) plot.offsetOf(p)], false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = LineChart.lineWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (at != null) {
      // The outline is centred on the edge, as in the markup.
      canvas
        ..drawCircle(
          at,
          LineChart._markRadius + LineChart._markOutline / 2,
          Paint()..color = tokens.surface,
        )
        ..drawCircle(
          at,
          LineChart._markRadius - LineChart._markOutline / 2,
          Paint()..color = tokens.text,
        );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.tokens != tokens ||
      old.plot != plot ||
      old.line != line ||
      old.dots != dots ||
      old.yLabels != yLabels ||
      old.xLabels != xLabels ||
      old.mark != mark ||
      old.labelStyle != labelStyle ||
      old.textScaler != textScaler;
}

/// Puts the tap label over the top of the line, centred on it and inside
/// the chart. A point that high would be covered: the label goes below it.
class _MarkLabelLayout extends SingleChildLayoutDelegate {
  const _MarkLabelLayout(this.at);

  final Offset at;

  static const _top = -4.0;
  static const _gap = 6.0;
  static const _reach = LineChart._markRadius + LineChart._markOutline / 2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    (at.dx - child.width / 2).clamp(0, math.max(0, size.width - child.width)),
    at.dy - _reach < _top + child.height ? at.dy + _reach + _gap : _top,
  );

  @override
  bool shouldRelayout(_MarkLabelLayout old) => old.at != at;
}

class _MarkLabel extends StatelessWidget {
  const _MarkLabel(this.mark);

  final ChartMark mark;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.chartMarkLabel),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: t.track,
          borderRadius: BorderRadius.circular(AppRadius.chartMarkLabel),
          border: Border.all(color: t.border2),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          // Never cut off: a long custom unit is drawn smaller.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                text: mark.text,
                children: [
                  TextSpan(
                    text: mark.value,
                    style: text.monoRank.copyWith(
                      color: t.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              style: text.fieldLabel.copyWith(color: t.text),
            ),
          ),
        ),
      ),
    );
  }
}
