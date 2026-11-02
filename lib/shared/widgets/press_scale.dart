import 'package:flutter/widgets.dart';

import '../../app/motion.dart';
import '../../core/motion.dart';

/// Presses [child] in to `AppMotion.pressScale` while a finger is down on
/// it and back out when it lifts (ANIM-7). It only watches the pointer, so
/// the tap itself is never delayed; reduced motion leaves it still.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.enabled, required this.child});

  /// A disabled button does not press in.
  final bool enabled;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  var _down = false;

  void _set(bool down) {
    if (down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    return Listener(
      onPointerDown: (_) => _set(widget.enabled && !still),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? AppMotion.pressScale : 1,
        duration: AppMotion.press,
        curve: AppMotion.enter.curve,
        child: widget.child,
      ),
    );
  }
}
