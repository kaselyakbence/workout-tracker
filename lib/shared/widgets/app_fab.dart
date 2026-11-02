import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'app_icon.dart';

/// The 60×60 rounded-square "+" button (radius 20, accent), or a play
/// button ([icon] [AppIcons.play], wireframe 37).
class AppFab extends StatelessWidget {
  const AppFab({
    super.key,
    required this.semanticLabel,
    required this.onPressed,
    this.icon = AppIcons.plus,
  });

  final String semanticLabel;
  final VoidCallback onPressed;
  final AppIconData icon;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      tooltip: semanticLabel,
      child: AppIcon(
        icon,
        size: 26,
        strokeWidth: 2.4,
        color: context.tokens.onPrimary,
      ),
    );
  }
}

/// Places the FAB 20 from the right and 28 above the content bottom, as in
/// the wireframes (Material's default is 16/16). `AppScaffold` makes the
/// content bottom the safe-area edge, so the FAB never sits under the
/// system navigation bar (LAYOUT-1).
class WireframeFabLocation extends FloatingActionButtonLocation {
  const WireframeFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry g) {
    final x =
        g.scaffoldSize.width -
        g.minInsets.right -
        g.floatingActionButtonSize.width -
        20;
    final y = g.contentBottom - g.floatingActionButtonSize.height - 28;
    return Offset(x, y);
  }
}
