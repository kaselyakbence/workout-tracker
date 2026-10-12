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
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: t.raised,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$number',
                        style: styles.caption.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        text,
                        style: styles.mono.copyWith(fontSize: 15),
                      ),
                    ),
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
