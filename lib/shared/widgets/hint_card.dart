import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';

/// A one-time hint's frame (HINT-3, wireframes 65 to 71): the tinted
/// `hintSurface` card with a 1 dp accent border. With [arrowRight] it is a
/// callout: a 12 dp square turned 45° sits on the top edge and points at
/// the control above. [arrowRight] is from the card's outer right edge to
/// the unturned square's right edge: the markup's `right` plus the 1 dp
/// border. The arrow draws outside the card, so leave room above it.
///
/// Marks use `accentText` (LIGHT-1): the lime vanishes on light surfaces.
class HintCard extends StatelessWidget {
  const HintCard({
    super.key,
    required this.child,
    required this.padding,
    this.radius = AppRadius.hintCard,
    this.arrowRight,
  });

  final Widget child;

  /// Inside the border, as in the markup (border-box padding).
  final EdgeInsets padding;
  final double radius;
  final double? arrowRight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final side = BorderSide(color: t.accentText);
    final card = Container(
      padding: padding + const EdgeInsets.all(AppSize.border),
      decoration: BoxDecoration(
        color: t.hintSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.fromBorderSide(side),
      ),
      child: child,
    );
    // The markup's role="note": one container, its button a node of its own.
    final note = Semantics(container: true, child: card);
    final right = arrowRight;
    if (right == null) return note;
    // CSS `top: -7px` from the padding box: the square's centre sits on
    // the card's outer top edge.
    const half = AppSize.hintArrow / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        note,
        Positioned(
          top: -half,
          right: right,
          child: ExcludeSemantics(
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: AppSize.hintArrow,
                height: AppSize.hintArrow,
                decoration: BoxDecoration(
                  color: t.hintSurface,
                  border: Border(left: side, top: side),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A text button inside a hint (44 dp high, 14/700): "Got it" or a link
/// such as "Open Import / Export". [color] defaults to `accentText`.
class HintTextButton extends StatelessWidget {
  const HintTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.horizontalPadding = 6,
    this.color,
  });

  /// "Got it" (HINT-1); TalkBack hears "Dismiss hint", as in the markup.
  const HintTextButton.gotIt({
    super.key,
    required this.onPressed,
    this.horizontalPadding = 6,
    this.color,
  }) : label = Strings.gotIt,
       semanticLabel = Strings.a11yDismissHint;

  final String label;
  final String? semanticLabel;
  final VoidCallback onPressed;
  final double horizontalPadding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel ?? label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minTouch,
            minWidth: AppSize.minTouch,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.text.bannerTitle.copyWith(
                  color: color ?? t.accentText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
