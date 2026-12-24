import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// A stat tile (wireframes 9, 12): `surface`, radius 16, padding 14, a
/// 12/w600 muted label and a mono 22 value ([dim] for "no data"). The
/// Weight graph's are [compact] (board 190): padding 12 14, the label
/// regular, the value 20 and drawn smaller rather than cut off.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.dim = false,
    this.compact = false,
  });

  final String label;
  final String value;
  final bool dim;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final style = (compact ? text.statValue : text.statLarge).copyWith(
      color: dim ? t.muted : t.text,
    );
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: compact ? AppSpace.md : 14,
        ),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.statTile),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: compact ? text.hint : text.fieldLabel),
            const SizedBox(height: AppSpace.xxs),
            if (compact)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, maxLines: 1, style: style),
              )
            else
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
          ],
        ),
      ),
    );
  }
}
