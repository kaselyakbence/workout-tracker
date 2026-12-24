import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The grid every chart of the app draws: 1 dp lines dashed 3 3 at the
/// [dashed] heights and a solid [baseline], from [left] to [right].
void paintChartGrid(
  Canvas canvas,
  AppTokens t, {
  double left = 0,
  required double right,
  required Iterable<double> dashed,
  required double baseline,
}) {
  final dash = Paint()
    ..color = t.border
    ..strokeWidth = 1;
  for (final y in dashed) {
    for (var x = left; x < right; x += 6) {
      canvas.drawLine(
        Offset(x, y + 0.5),
        Offset(math.min(x + 3, right), y + 0.5),
        dash,
      );
    }
  }
  canvas.drawLine(
    Offset(left, baseline - 0.5),
    Offset(right, baseline - 0.5),
    Paint()
      ..color = t.border2
      ..strokeWidth = 1,
  );
}

/// One line of text on a canvas, laid out; call [TextPainter.dispose].
TextPainter layoutChartText(String s, TextStyle style, TextScaler scaler) =>
    TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();

/// The size [s] takes on a chart.
Size measureChartText(String s, TextStyle style, TextScaler scaler) {
  final tp = layoutChartText(s, style, scaler);
  final size = tp.size;
  tp.dispose();
  return size;
}

/// The words in the middle of an empty chart (GRAPH-5). The chart's own
/// label should say them, so they are left out of the semantics.
class ChartEmptyMessage extends StatelessWidget {
  const ChartEmptyMessage({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
      child: Center(
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, textAlign: TextAlign.center, style: text.tileTitle),
              const SizedBox(height: AppSpace.xxs),
              Text(message, textAlign: TextAlign.center, style: text.smallNote),
            ],
          ),
        ),
      ),
    );
  }
}
