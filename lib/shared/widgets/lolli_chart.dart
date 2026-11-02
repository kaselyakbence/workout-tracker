import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/graph_series.dart';

/// The sizes of a lollipop plot: the exercise and Weight graphs (wireframes
/// 9, 12 and 20) and the Statistics chart (wireframe 39) draw the same
/// marks at different sizes.
@immutable
class LolliGeometry {
  const LolliGeometry({
    required this.height,
    required this.plotHeight,
    required this.dot,
    required this.xLabelTop,
    this.minYLabelWidth = 28,
    this.yLabelGap = 8,
    this.yLabelBox,
  });

  /// The whole plot: dots, stems, grid and x labels.
  final double height;

  /// From the top grid line to the baseline.
  final double plotHeight;

  /// Dot diameter.
  final double dot;

  /// Top of the x labels.
  final double xLabelTop;
  final double minYLabelWidth;
  final double yLabelGap;

  /// When set, the y labels are spread evenly over this box (CSS
  /// `space-between` with fixed line boxes, as wireframe 39 draws them)
  /// instead of being centred on the grid lines.
  final ({double top, double height, double line})? yLabelBox;

  /// The centre of y label [i] of [count], bottom first: on its grid line,
  /// or in its line box when [yLabelBox] is set.
  double yLabelCenter(int i, int count) {
    final fromTop = 1 - i / (count - 1);
    final box = yLabelBox;
    return box == null
        ? plotHeight * fromTop
        : box.top + (box.height - box.line) * fromTop + box.line / 2;
  }

  /// The exercise and Weight graphs.
  static const graph = LolliGeometry(
    height: LolliChart.height,
    plotHeight: LolliChart.plotHeight,
    dot: LolliChart.dot,
    xLabelTop: LolliChart.height - 20,
  );

  /// The Statistics workouts chart (wireframe 39): a 170 high area, a 150
  /// high plot, 12 dp dots, x labels in the bottom 18 dp, and y labels in a
  /// 30 dp column, each on its grid line like the exercise graph (STAT-10;
  /// the wireframe still spreads them over the area).
  static const statistics = LolliGeometry(
    height: 170,
    plotHeight: 150,
    dot: 12,
    xLabelTop: 152,
    minYLabelWidth: 30,
  );

  /// The cardio graph (wireframe 29): a 230 high area, a 206 high plot,
  /// x labels in the bottom 20 dp, and right-aligned y labels in a 32 dp
  /// column from 6 dp above the plot, spread over 218 dp.
  static const cardio = LolliGeometry(
    height: 230,
    plotHeight: 206,
    dot: LolliChart.dot,
    xLabelTop: 210,
    minYLabelWidth: 32,
    yLabelBox: (top: -6, height: 218, line: 13),
  );
}

/// The wireframe's "lollipop" chart card (wireframes 9 and 20).
///
/// Points sit in equal slots (CSS `space-around`); each is a 14 dp accent
/// dot whose top edge marks the value, on a 2 dp stem at 55 % opacity down
/// to the baseline. Four dashed bands and a solid baseline span the plot,
/// with y labels on the left and thinned date labels below. When there are
/// too many points for [minSlotWidth] slots, the plot scrolls horizontally
/// and opens at the newest end (GRAPH-6).
///
/// With no points it shows the empty chart with [emptyTitle] and
/// [emptyMessage] (GRAPH-5).
class LolliChart extends StatelessWidget {
  const LolliChart({
    super.key,
    required this.fractions,
    required this.xLabels,
    required this.yLabels,
    required this.semanticLabel,
    required this.emptyTitle,
    required this.emptyMessage,
    this.yLabelsRight = false,
    this.geometry = LolliGeometry.graph,
  }) : assert(fractions.length == xLabels.length);

  /// Each point's position on the y axis, 0 (bottom) to 1 (top).
  final List<double> fractions;
  final List<String> xLabels;

  /// Tick labels, bottom first (5 for the 4 bands).
  final List<String> yLabels;
  final String semanticLabel;
  final String emptyTitle;
  final String emptyMessage;

  /// Right-align the y labels in their column (wireframe 12); the exercise
  /// graph (9) left-aligns them.
  final bool yLabelsRight;

  /// The plot's sizes: the exercise and Weight graphs by default, the
  /// smaller cardio graph (wireframe 29) with [LolliGeometry.cardio].
  final LolliGeometry geometry;

  static const height = 250.0;
  static const plotHeight = 226.0;
  static const dot = 14.0;
  static const xLabelWidth = 40.0;

  /// Narrowest slot before the chart scrolls: a dot plus a small gap, so
  /// dots never overlap (GRAPH-6, see DECISIONS.md).
  static const minSlotWidth = 16.0;

  bool get _empty => fractions.isEmpty;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: _empty
            ? const EdgeInsets.all(AppSpace.lg)
            : const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.md,
              ),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.settingsCard),
          border: Border.all(color: t.border),
        ),
        child: SizedBox(
          height: geometry.height,
          child: _empty ? _buildEmpty(context) : _buildChart(context),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: geometry.plotHeight,
        child: CustomPaint(
          painter: _GridPainter(tokens: t, leftAxis: true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
            child: Center(
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      emptyTitle,
                      textAlign: TextAlign.center,
                      style: text.tileTitle,
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      emptyMessage,
                      textAlign: TextAlign.center,
                      style: text.smallNote,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChart(BuildContext context) => LolliPlot(
    fractions: fractions,
    xLabels: xLabels,
    yLabels: yLabels,
    yLabelsRight: yLabelsRight,
    geometry: geometry,
  );

  static Size _measure(String s, TextStyle style, TextScaler scale) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scale,
      maxLines: 1,
    )..layout();
    final size = tp.size;
    tp.dispose();
    return size;
  }
}

/// The plot of a lollipop chart without its card: y labels, grid, dots on
/// stems and x labels, sized by [geometry]. Too many points for
/// [LolliChart.minSlotWidth] slots scroll horizontally, opening at the
/// newest end (GRAPH-6). With [thinLabels] the x labels are thinned to fit
/// (GRAPH-2); otherwise every non-empty label is drawn (callers thin them,
/// STATS-5). With no points only the grid is drawn.
class LolliPlot extends StatelessWidget {
  const LolliPlot({
    super.key,
    required this.fractions,
    required this.xLabels,
    required this.yLabels,
    this.geometry = LolliGeometry.graph,
    this.yLabelsRight = false,
    this.thinLabels = true,
  }) : assert(fractions.length == xLabels.length);

  final List<double> fractions;
  final List<String> xLabels;

  /// Bottom first.
  final List<String> yLabels;
  final LolliGeometry geometry;
  final bool yLabelsRight;
  final bool thinLabels;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final g = geometry;
    final axisStyle = context.text.monoAxis;
    final scale = MediaQuery.textScalerOf(context);
    final yLabelWidth = math.max(
      g.minYLabelWidth,
      yLabels
          .map((l) => LolliChart._measure(l, axisStyle, scale).width)
          .fold<double>(0, math.max),
    );
    return SizedBox(
      height: g.height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: yLabelWidth,
            child: CustomPaint(
              painter: _YLabelPainter(
                yLabels,
                axisStyle,
                scale,
                geometry: g,
                alignRight: yLabelsRight,
              ),
            ),
          ),
          SizedBox(width: g.yLabelGap),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final plotWidth = constraints.maxWidth;
                final n = fractions.length;
                if (n == 0) {
                  return CustomPaint(
                    size: Size(plotWidth, g.height),
                    painter: _GridPainter(tokens: t, geometry: g),
                  );
                }
                final slot = math.max(plotWidth / n, LolliChart.minSlotWidth);
                final contentWidth = slot * n;
                final stride = thinLabels
                    ? GraphBuilder.labelStride(
                        slot,
                        math.max(
                          LolliChart.xLabelWidth,
                          LolliChart._measure(
                                xLabels.last,
                                axisStyle,
                                scale,
                              ).width +
                              4,
                        ),
                      )
                    : 1;
                final chart = CustomPaint(
                  size: Size(contentWidth, g.height),
                  painter: _LolliPainter(
                    tokens: t,
                    geometry: g,
                    fractions: fractions,
                    xLabels: xLabels,
                    slot: slot,
                    stride: stride,
                    labelStyle: axisStyle,
                    textScaler: scale,
                  ),
                );
                if (contentWidth <= plotWidth + 0.5) return chart;
                // `reverse` opens the scroll view at the newest (right) end
                // while keeping the content left to right.
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: chart,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Dashed bands at 0, 25, 50 and 75 % from the top and a solid baseline;
/// optionally the left axis line of the empty chart.
class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.tokens,
    this.geometry = LolliGeometry.graph,
    this.leftAxis = false,
  });

  final AppTokens tokens;
  final LolliGeometry geometry;
  final bool leftAxis;

  @override
  void paint(Canvas canvas, Size size) {
    paintGrid(canvas, size.width, tokens, geometry.plotHeight);
    if (leftAxis) {
      canvas.drawLine(
        const Offset(0.75, 0),
        Offset(0.75, geometry.plotHeight),
        Paint()
          ..color = tokens.border2
          ..strokeWidth = 1.5,
      );
    }
  }

  static void paintGrid(
    Canvas canvas,
    double width,
    AppTokens t,
    double plotHeight,
  ) {
    final dashed = Paint()
      ..color = t.border
      ..strokeWidth = 1;
    for (final f in const [0.0, 0.25, 0.5, 0.75]) {
      final y = plotHeight * f + 0.5;
      for (var x = 0.0; x < width; x += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, width), y),
          dashed,
        );
      }
    }
    canvas.drawLine(
      Offset(0, plotHeight - 0.5),
      Offset(width, plotHeight - 0.5),
      Paint()
        ..color = t.border2
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.tokens != tokens ||
      old.geometry != geometry ||
      old.leftAxis != leftAxis;
}

class _LolliPainter extends CustomPainter {
  _LolliPainter({
    required this.tokens,
    required this.geometry,
    required this.fractions,
    required this.xLabels,
    required this.slot,
    required this.stride,
    required this.labelStyle,
    required this.textScaler,
  });

  final AppTokens tokens;
  final LolliGeometry geometry;
  final List<double> fractions;
  final List<String> xLabels;
  final double slot;
  final int stride;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = geometry.plotHeight;
    final dot = geometry.dot;
    _GridPainter.paintGrid(canvas, size.width, tokens, plot);
    // `primaryText`: the lime in dark mode as drawn; in light mode the lime
    // is ~1.2:1 on white, below the 3:1 chart marks need (DECISIONS.md).
    final mark = tokens.primaryText;
    final dotPaint = Paint()..color = mark;
    final stemPaint = Paint()..color = mark.withValues(alpha: mark.a * 0.55);
    for (var i = 0; i < fractions.length; i++) {
      final cx = (i + 0.5) * slot;
      // The dot's top edge marks the value, as drawn; it never dips below
      // the baseline.
      final top = math.min(plot * (1 - fractions[i].clamp(0, 1)), plot - dot);
      canvas.drawRect(
        Rect.fromLTRB(cx - 1, top + dot, cx + 1, plot),
        stemPaint,
      );
      canvas.drawCircle(Offset(cx, top + dot / 2), dot / 2, dotPaint);
      if (i % stride == 0 && xLabels[i].isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: xLabels[i], style: labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, geometry.xLabelTop));
        tp.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_LolliPainter old) =>
      old.tokens != tokens ||
      old.geometry != geometry ||
      old.fractions != fractions ||
      old.xLabels != xLabels ||
      old.slot != slot ||
      old.stride != stride ||
      old.labelStyle != labelStyle ||
      old.textScaler != textScaler;
}

/// Y labels, left-aligned, each centred on its grid line (bottom first).
class _YLabelPainter extends CustomPainter {
  _YLabelPainter(
    this.labels,
    this.style,
    this.textScaler, {
    required this.geometry,
    this.alignRight = false,
  });

  final List<String> labels;
  final TextStyle style;
  final TextScaler textScaler;
  final LolliGeometry geometry;
  final bool alignRight;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < labels.length; i++) {
      final y = geometry.yLabelCenter(i, labels.length);
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      tp.paint(
        canvas,
        Offset(alignRight ? size.width - tp.width : 0, y - tp.height / 2),
      );
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_YLabelPainter old) =>
      old.labels != labels ||
      old.geometry != geometry ||
      old.style != style ||
      old.textScaler != textScaler ||
      old.alignRight != alignRight;
}
