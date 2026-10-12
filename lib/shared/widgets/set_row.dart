import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'icon_square_button.dart';

/// One set: a 26 dp round number badge and mono text (`8 reps × 88 lb`),
/// optionally an X to remove it, with a hairline below (wireframes 1, 7,
/// 8, 14).
class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.number,
    required this.text,
    this.onRemove,
    this.removeLabel,
    this.divider = true,
  }) : assert(onRemove == null || removeLabel != null);

  final int number;
  final String text;
  final VoidCallback? onRemove;
  final String? removeLabel;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final styles = context.text;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.minTouch),
      decoration: divider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: t.hairline)),
            )
          : null,
      // One node per row: number and set text read together; the delete
      // button stays a separate action.
      child: Semantics(
        container: true,
        child: Row(
          children: [
            Expanded(
              child: MergeSemantics(
                child: Row(
                  children: [
                    SetNumberBadge(number: number, size: 26),
                    const SizedBox(width: 14),
                    Expanded(child: Text(text, style: styles.monoSet)),
                  ],
                ),
              ),
            ),
            if (onRemove != null)
              IconSquareButton(
                icon: AppIcons.close,
                iconSize: 16,
                color: t.muted,
                semanticLabel: removeLabel!,
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}

/// A set in a stacked list on a card (wireframes 1, 8, 11, 14): a 24 dp
/// number badge and mono 14 text, at least [minHeight] high plus a hairline
/// above.
class StackedSetRow extends StatelessWidget {
  const StackedSetRow({
    super.key,
    required this.number,
    required this.text,
    this.minHeight = 32,
  });

  final int number;
  final String text;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final styles = context.text;
    return MergeSemantics(
      child: Container(
        // CSS content-box: the min-height excludes the 1 dp top border.
        constraints: BoxConstraints(minHeight: minHeight + AppSize.border),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.hairline)),
        ),
        child: Row(
          children: [
            SetNumberBadge(number: number),
            const SizedBox(width: 14),
            Expanded(child: Text(text, style: styles.mono)),
          ],
        ),
      ),
    );
  }
}

/// The round set number (24 dp, `raised`, 12/w700); 28 dp with 13/w700
/// for the first-run steps.
class SetNumberBadge extends StatelessWidget {
  const SetNumberBadge({super.key, required this.number, this.size = 24});

  const SetNumberBadge.large({super.key, required this.number}) : size = 28;

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.tokens.raised,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: size >= 28 ? context.text.badgeLarge : context.text.badge,
      ),
    );
  }
}
