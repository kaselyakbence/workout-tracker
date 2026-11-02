import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// A stat tile (wireframes 9, 12): `surface`, radius 16, padding 14, a
/// 12/w600 muted label and a mono 22 value ([dim] for "no data").
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.dim = false,
  });

  final String label;
  final String value;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.statTile),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.fieldLabel),
            const SizedBox(height: AppSpace.xxs),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dim
                  ? text.statLarge.copyWith(color: t.mutedDim)
                  : text.statLarge,
            ),
          ],
        ),
      ),
    );
  }
}
