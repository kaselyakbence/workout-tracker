import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import 'app_icon.dart';
import 'rating_stars.dart';

/// The line above a routine's exercises (HOME-15, CAL-7): a small accent
/// play glyph, "Routine" in muted text, the routine's name in bold, its
/// start time when there are several, and the small stars at the right end
/// (RATE-13; none for an unrated run). With [routine] false it heads the
/// loose exercises (HOME-16, CAL-8): the glyph and the bold [name] only.
///
/// [RoutineLine.home] is board 176's (14 dp text, 12 dp glyph, gaps 8);
/// [RoutineLine.card] the Calendar card's (13, 11, gaps 6).
class RoutineLine extends StatelessWidget {
  const RoutineLine.home({
    super.key,
    required this.name,
    this.routine = true,
    this.startTime,
    this.rating,
  }) : _card = false;

  const RoutineLine.card({
    super.key,
    required this.name,
    this.routine = true,
    this.startTime,
    this.rating,
  }) : _card = true;

  final String name;
  final bool routine;

  /// The formatted start, or `null` to leave it out.
  final String? startTime;
  final int? rating;
  final bool _card;

  /// RATE-13: five 14 dp stars, 2 dp apart.
  static const _star = 14.0;
  static const _starGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final gap = _card ? 6.0 : 8.0;
    final label = _card ? text.secondary : text.inlineMuted;
    final strong = _card ? text.badgeLarge : text.bannerTitle;
    final space = WidgetSpan(child: SizedBox(width: gap));
    return MergeSemantics(
      child: Row(
        children: [
          ExcludeSemantics(
            child: AppIcon(
              AppIcons.play,
              size: _card ? 11 : 12,
              // Same lime in dark; the darker accent text colour in light.
              color: t.primaryText,
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (routine) ...[
                    TextSpan(text: Strings.routineLine, style: label),
                    space,
                  ],
                  TextSpan(text: name, style: strong),
                  if (startTime case final time?) ...[
                    space,
                    TextSpan(text: Strings.startTime(time), style: label),
                  ],
                ],
              ),
            ),
          ),
          if (rating case final rating?) ...[
            const SizedBox(width: AppSpace.xs),
            RatingDisplay(
              rating: rating,
              size: _star,
              gap: _starGap,
              // Not tappable, so the quiet line colour (LIGHT-6, Q101).
              emptyColor: t.border2,
            ),
          ],
        ],
      ),
    );
  }
}
