import 'package:flutter/material.dart';

import '../../app/ads/banner_slot.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Bottom bar for screen-level actions (Edit exercise, Edit session, Log):
/// `surfaceDeep`, 1 px `line` top border, radius 22 top, padding
/// 14 20 22 20 (plus the system inset, so the bar reaches the screen edge).
/// Pass it as `AppScaffold.bottomBar`.
///
/// While the banner shows, the bar drops its bottom padding: the slot's
/// separator row below continues the bar's surface and keeps the 24 dp
/// gap to the ad (ADS-8, board 75).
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
    if (route != null) surfaces?.setRaised(route, raised: true);
  }

  void _release() {
    final route = _route;
    if (route != null) _surfaces?.setRaised(route, raised: false);
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final banner = BannerSlotScope.shownOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surfaceDeep,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.bottomBar),
        ),
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: Padding(
        // The bar runs to the screen edge; the system inset goes inside.
        padding: EdgeInsets.fromLTRB(
          AppSpace.screen,
          widget.top + AppSize.border, // below the top border
          AppSpace.screen,
          banner ? 0 : widget.bottom + MediaQuery.viewPaddingOf(context).bottom,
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
