import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/hold.dart';

/// Rebuilds [builder] with the hold's whole seconds each time they change
/// (TIME-13: derived from the timestamps, one timer to the next second).
/// A stopped hold never ticks.
class HoldClock extends ConsumerStatefulWidget {
  const HoldClock({super.key, required this.hold, required this.builder});

  final Hold hold;
  final Widget Function(BuildContext context, int elapsedSeconds) builder;

  @override
  ConsumerState<HoldClock> createState() => _HoldClockState();
}

class _HoldClockState extends ConsumerState<HoldClock> {
  Timer? _tick;

  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(HoldClock old) {
    super.didUpdateWidget(old);
    if (old.hold != widget.hold) _schedule();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _schedule() {
    _tick?.cancel();
    if (!widget.hold.isRunning) return;
    final wait = HoldRules.nextTickMillis(widget.hold, _now);
    _tick = Timer(Duration(milliseconds: wait), () {
      if (!mounted) return;
      // Only a new second rebuilds (and so moves the ring).
      final elapsed = widget.hold.elapsedSeconds(_now);
      if (elapsed != _shown) setState(() {});
      _schedule();
    });
  }

  int? _shown;

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.hold.elapsedSeconds(_now);
    _shown = elapsed;
    return widget.builder(context, elapsed);
  }
}
