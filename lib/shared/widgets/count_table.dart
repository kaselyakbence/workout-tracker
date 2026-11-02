import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The counts box of a preview dialog (wireframes 24, 64): `bg` fill,
/// 1 px `border` border, radius 16, padding 4 16; rows of at least 44 dp
/// with a muted 14 label and a mono 15 value, a `divider` between rows.
class CountTable extends StatelessWidget {
  const CountTable({super.key, required this.rows});

  final List<(String label, String value)> rows;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpace.xxs,
        horizontal: AppSpace.lg,
      ),
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            MergeSemantics(
              child: Container(
                constraints: BoxConstraints(
                  minHeight: AppSize.minTouch + (i > 0 ? AppSize.border : 0),
                ),
                decoration: i > 0
                    ? BoxDecoration(
                        border: Border(top: BorderSide(color: t.divider)),
                      )
                    : null,
                child: Row(
                  children: [
                    Expanded(child: Text(rows[i].$1, style: text.inlineMuted)),
                    Text(rows[i].$2, style: text.monoSet),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
