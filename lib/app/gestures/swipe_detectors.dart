import 'package:flutter/material.dart';

import 'page_type.dart';

/// Thresholds of the swipe convention (NAV-10).
abstract final class SwipeGestures {
  /// A hard right starts within this distance of the left screen edge.
  static const edgeWidth = 24.0;

  /// A swipe counts once the finger has moved this far...
  static const minDistance = 56.0;

  /// ...or was flung at least this fast (dp per second) in its direction.
  static const minFlingVelocity = 500.0;

  /// Whether a horizontal drag of [dx] dp ending at [velocity] dp/s is a
  /// swipe to the right (positive) or left (negative): +1, -1 or 0.
  static int direction(double dx, double velocity) {
    if (dx.abs() >= minDistance) return dx.sign.toInt();
    if (velocity.abs() >= minFlingVelocity && velocity.sign == dx.sign) {
      return velocity.sign.toInt();
    }
    return 0;
  }
}

/// A horizontal drag reduced to its direction on release
/// ([SwipeGestures.direction]).
class _HorizontalSwipe extends StatefulWidget {
  const _HorizontalSwipe({required this.onSwipe, required this.child});

  final ValueChanged<int> onSwipe;
  final Widget child;

  @override
  State<_HorizontalSwipe> createState() => _HorizontalSwipeState();
}

class _HorizontalSwipeState extends State<_HorizontalSwipe> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    // Also catches drags that start on empty space; taps still reach the
    // widgets underneath.
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => _dx = 0,
    onHorizontalDragUpdate: (d) => _dx += d.primaryDelta ?? 0,
    onHorizontalDragEnd: (d) {
      final dir = SwipeGestures.direction(_dx, d.primaryVelocity ?? 0);
      if (dir != 0) widget.onSwipe(dir);
    },
    child: widget.child,
  );
}

/// The hard right on detail pages (NAV-12): a strip along the left edge
/// that runs [onBack], the same action as the back arrow or X.
///
/// It sits above the page, so it wins over the page's own horizontal
/// gestures (tabs, charts) inside the strip only. With gesture navigation
/// the system owns the edge and already sends Back (NAV-16), so the strip
/// is left out and never doubles it.
class EdgeBackStrip extends StatelessWidget {
  const EdgeBackStrip({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.systemGestureInsetsOf(context).left > 0) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: SwipeGestures.edgeWidth,
        height: double.infinity,
        child: _HorizontalSwipe(
          onSwipe: (dir) {
            if (dir > 0) onBack();
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Soft swipes of a page with a period (NAV-14): right = earlier, left =
/// later. A null callback means there is nothing in that direction.
typedef PeriodSwipe = ({VoidCallback? earlier, VoidCallback? later});

/// Wraps a period page's body (see `AppScaffold.periodSwipe`). Horizontal
/// scrollables inside (month pills, chips) win drags on themselves,
/// because they are deeper in the gesture arena (NAV-15).
class PeriodSwipeDetector extends StatelessWidget {
  const PeriodSwipeDetector({
    super.key,
    required this.swipe,
    required this.child,
  });

  final PeriodSwipe swipe;
  final Widget child;

  @override
  Widget build(BuildContext context) => _HorizontalSwipe(
    onSwipe: (dir) => (dir > 0 ? swipe.earlier : swipe.later)?.call(),
    child: child,
  );
}

/// The tab pages of a tabbed page (NAV-13, NAV-1 to NAV-3): a [PageView]
/// whose pages stay alive once built, so switching tabs never loses state.
/// A scrollable chart inside wins drags on itself (NAV-3).
class SwipeTabView extends StatelessWidget {
  const SwipeTabView({
    super.key,
    required this.controller,
    required this.onPageChanged,
    required this.children,
  });

  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    assert(() {
      final type = PageTypeScope.maybeOf(context);
      return type == null || type == PageType.tabbed;
    }(), 'SwipeTabView on a page that is not declared PageType.tabbed');
    return PageView(
      controller: controller,
      onPageChanged: onPageChanged,
      children: [for (final c in children) _KeepAlive(child: c)],
    );
  }
}

/// Keeps a tab page alive when it scrolls out of the [PageView] (NAV-2).
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
