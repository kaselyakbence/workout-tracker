import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/graph_series.dart';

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

  static const height = 250.0;
  static const plotHeight = 226.0;
  static const dot = 14.0;
  static const minYLabelWidth = 28.0;
  static const yLabelGap = 8.0;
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
          border: Border.all(color: t.line),
        ),
        child: SizedBox(
          height: height,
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
        height: plotHeight,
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

  Widget _buildChart(BuildContext context) {
    final t = context.tokens;
    final axisStyle = context.text.monoAxis;
    final scale = MediaQuery.textScalerOf(context);
    final yLabelWidth = math.max(
      minYLabelWidth,
      yLabels
          .map((l) => _measure(l, axisStyle, scale).width)
          .fold<double>(0, math.max),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: yLabelWidth,
          child: CustomPaint(
            painter: _YLabelPainter(
              yLabels,
              axisStyle,
              scale,
              alignRight: yLabelsRight,
            ),
          ),
        ),
        const SizedBox(width: yLabelGap),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final plotWidth = constraints.maxWidth;
              final n = fractions.length;
              final slot = math.max(plotWidth / n, minSlotWidth);
              final contentWidth = slot * n;
              final stride = GraphBuilder.labelStride(
                slot,
                math.max(
                  xLabelWidth,
                  _measure(xLabels.last, axisStyle, scale).width + 4,
                ),
              );
              final chart = CustomPaint(
                size: Size(contentWidth, height),
                painter: _LolliPainter(
                  tokens: t,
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
    );
  }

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

/// Dashed bands at 0, 25, 50 and 75 % from the top and a solid baseline;
/// optionally the left axis line of the empty chart.
class _GridPainter extends CustomPainter {
  _GridPainter({required this.tokens, this.leftAxis = false});

  final AppTokens tokens;
  final bool leftAxis;

  @override
  void paint(Canvas canvas, Size size) {
    paintGrid(canvas, size.width, tokens);
    if (leftAxis) {
      canvas.drawLine(
        const Offset(0.75, 0),
        const Offset(0.75, LolliChart.plotHeight),
        Paint()
          ..color = tokens.lineStrong
          ..strokeWidth = 1.5,
      );
    }
  }

  static void paintGrid(Canvas canvas, double width, AppTokens t) {
    final dashed = Paint()
      ..color = t.line
      ..strokeWidth = 1;
    for (final f in const [0.0, 0.25, 0.5, 0.75]) {
      final y = LolliChart.plotHeight * f + 0.5;
      for (var x = 0.0; x < width; x += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, width), y),
          dashed,
        );
      }
    }
    canvas.drawLine(
      const Offset(0, LolliChart.plotHeight - 0.5),
      Offset(width, LolliChart.plotHeight - 0.5),
      Paint()
        ..color = t.lineStrong
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.tokens != tokens || old.leftAxis != leftAxis;
}

class _LolliPainter extends CustomPainter {
  _LolliPainter({
    required this.tokens,
    required this.fractions,
    required this.xLabels,
    required this.slot,
    required this.stride,
    required this.labelStyle,
    required this.textScaler,
  });

  final AppTokens tokens;
  final List<double> fractions;
  final List<String> xLabels;
  final double slot;
  final int stride;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    const plot = LolliChart.plotHeight;
    const dot = LolliChart.dot;
    _GridPainter.paintGrid(canvas, size.width, tokens);
    // `accentText`: the lime in dark mode as drawn; in light mode the lime
    // is ~1.2:1 on white, below the 3:1 chart marks need (DECISIONS.md).
    final mark = tokens.accentText;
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
      if (i % stride == 0) {
        final tp = TextPainter(
          text: TextSpan(text: xLabels[i], style: labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, LolliChart.height - 20));
        tp.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_LolliPainter old) =>
      old.tokens != tokens ||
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
    this.alignRight = false,
  });

  final List<String> labels;
  final TextStyle style;
  final TextScaler textScaler;
  final bool alignRight;

  @override
  void paint(Canvas canvas, Size size) {
    final bands = labels.length - 1;
    for (var i = 0; i < labels.length; i++) {
      final y = LolliChart.plotHeight * (1 - i / bands);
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
      old.style != style ||
      old.textScaler != textScaler ||
      old.alignRight != alignRight;
}
