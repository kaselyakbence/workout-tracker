import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/strings.dart';
import 'app_icon.dart';

/// The routine text line (HOME-2', CAL-4'): a small accent play glyph,
/// "Routine" in muted text and the routine's name in bold. Text, not a
/// badge. [RoutineLine.home] is wireframe 1's (14 dp text, 12 dp glyph,
/// gaps 8); [RoutineLine.card] the Calendar card's (13, 11, gaps 6).
class RoutineLine extends StatelessWidget {
  const RoutineLine.home({super.key, required this.name}) : _card = false;

  const RoutineLine.card({super.key, required this.name}) : _card = true;

  final String name;
  final bool _card;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final gap = _card ? 6.0 : 8.0;
    final label = _card ? text.secondary : text.inlineMuted;
    final strong = _card ? text.badgeLarge : text.bannerTitle;
    return MergeSemantics(
      child: Row(
        children: [
          ExcludeSemantics(
            child: AppIcon(
              AppIcons.play,
              size: _card ? 11 : 12,
              // Same lime in dark; the darker accent text colour in light.
              color: context.tokens.primaryText,
            ),
          ),
          SizedBox(width: gap),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: Strings.routineLine, style: label),
                  WidgetSpan(child: SizedBox(width: gap)),
                  TextSpan(text: name, style: strong),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
