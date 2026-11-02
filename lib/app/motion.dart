import 'package:flutter/widgets.dart';

import '../core/motion.dart';

/// The one reduced-motion check (ANIM-10): the system "remove animations"
/// setting. Every animation reads it here, never `MediaQuery` directly.
/// Also valid above `MaterialApp`, where the view's `MediaQuery` is.
bool reducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The motion constants' curves as Flutter curves.
extension MotionCurveFlutter on MotionCurve {
  Curve get curve => Cubic(a, b, c, d);
}
