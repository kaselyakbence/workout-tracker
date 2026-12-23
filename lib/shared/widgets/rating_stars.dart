import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/rating.dart';
import 'app_icon.dart';

/// One rating star: filled in the mark colour (LIGHT-6), or an outline in
/// [emptyColor]. The filled one is outlined too, so both are equally big.
class RatingStar extends StatelessWidget {
  const RatingStar({
    super.key,
    required this.filled,
    required this.size,
    required this.emptyColor,
  });

  final bool filled;
  final double size;
  final Color emptyColor;

  @override
  Widget build(BuildContext context) {
    final mark = context.tokens.mark;
    if (!filled) {
      return AppIcon(AppIcons.ratingStar, size: size, color: emptyColor);
    }
    return Stack(
      children: [
        AppIcon(AppIcons.ratingStarFill, size: size, color: mark),
        AppIcon(AppIcons.ratingStar, size: size, strokeWidth: 1.6, color: mark),
      ],
    );
  }
}

/// The five tappable stars (RATE-3, boards 170, 171): 34 dp stars on 48 dp
/// targets, 6 dp apart (closer on a screen under 340 dp, so all five keep
/// their size). A tap follows [RatingRules.tap]. For TalkBack they
/// are a "Rating" group of radio buttons ("4 stars").
class RatingInput extends StatelessWidget {
  const RatingInput({super.key, required this.rating, required this.onChanged});

  final int? rating;
  final ValueChanged<int?> onChanged;

  static const _target = 48.0;
  static const _star = 34.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: Strings.rating,
      child: LayoutBuilder(
        builder: (context, box) => _row(
          t,
          gap:
              ((box.maxWidth - RatingRules.stars * _target) /
                      (RatingRules.stars - 1))
                  .clamp(0.0, _gap),
        ),
      ),
    );
  }

  Widget _row(AppTokens t, {required double gap}) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var n = 1; n <= RatingRules.stars; n++) ...[
        if (n > 1) SizedBox(width: gap),
        Semantics(
          container: true,
          inMutuallyExclusiveGroup: true,
          checked: rating == n,
          label: Strings.stars(n),
          excludeSemantics: true,
          onTap: () => onChanged(RatingRules.tap(rating, n)),
          child: InkResponse(
            radius: _target / 2,
            onTap: () => onChanged(RatingRules.tap(rating, n)),
            child: SizedBox.square(
              dimension: _target,
              child: Center(
                child: RatingStar(
                  key: ValueKey('star$n'),
                  filled: n <= (rating ?? 0),
                  size: _star,
                  // Tappable, so 3:1 on the card (LIGHT-6, Q101).
                  emptyColor: t.muted,
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
