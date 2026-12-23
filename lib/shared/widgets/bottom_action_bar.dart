import 'package:flutter/material.dart';

import '../../app/ads/banner_slot.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Bottom bar for screen-level actions (Edit exercise, Edit session, Log):
/// `surface`, 1 px `border` top border, radius 22 top, padding
/// 14 20 22 20 (plus the system inset, so the bar reaches the screen edge).
/// Pass it as `AppScaffold.bottomBar`.
///
/// While the banner shows on a bottom-action screen, the bar drops its
/// bottom padding: the slot's 24 dp gap below continues the bar's surface,
/// with a plain line, down to the ad (ADS-19; boards 75, 102). The route
/// must be flagged in `BannerPlacement.bottomAction`; unflagged, the bar
/// keeps its padding.
class BottomActionBar extends StatefulWidget {
  const BottomActionBar({
    super.key,
    required this.children,
    this.top = 14,
    this.bottom = 22,
  });

  final List<Widget> children;

  /// Vertical padding: 14/22 on edit screens, 12/20 on the Log screen.
  final double top;
  final double bottom;

  @override
  State<BottomActionBar> createState() => _BottomActionBarState();
}

class _BottomActionBarState extends State<BottomActionBar> {
  BannerSurfaces? _surfaces;
  Route<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final surfaces = BannerSlotScope.surfacesOf(context);
    final route = ModalRoute.of(context);
    if (identical(surfaces, _surfaces) && identical(route, _route)) return;
    _release();
    _surfaces = surfaces;
    _route = route;
    if (route != null) {
      surfaces?.setRaised(route, raised: true);
    }
  }

  void _release() {
    final route = _route;
    if (route != null) {
      _surfaces?.setRaised(route, raised: false);
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final gap = BannerSlotScope.gapOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomBar),
        ),
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: Padding(
        // The bar runs to the screen edge; the system inset goes inside.
        padding: EdgeInsets.fromLTRB(
          AppSpace.screen,
          widget.top + AppSize.border, // below the top border
          AppSpace.screen,
          gap ? 0 : widget.bottom + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.children,
        ),
      ),
    );
  }
}

/// Lifts the bottom panel above the open keyboard (a Scaffold leaves its
/// bottom bar under it), so Save stays in reach while a note is typed. The
/// keyboard covers the navigation bar, so that inset goes meanwhile.
class AboveKeyboard extends StatelessWidget {
  const AboveKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery.removeViewPadding(
        context: context,
        removeBottom: keyboard > 0,
        child: child,
      ),
    );
  }
}
