import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Bottom bar for screen-level actions (Edit exercise, Edit session, Log):
/// `surfaceDeep`, 1 px `line` top border, radius 22 top, padding
/// 14 20 22 20 (plus the system inset, so the bar reaches the screen edge).
/// Pass it as `AppScaffold.bottomBar`.
class BottomActionBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = context.tokens;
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
          top + AppSize.border, // below the top border
          AppSpace.screen,
          bottom + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
