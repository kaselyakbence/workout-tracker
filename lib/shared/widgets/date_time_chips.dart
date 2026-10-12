import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The date and time chips (wireframes 7, 12, 25): two `surface` buttons
/// with mono text; the date fills the row, the time is 96 wide.
class DateTimeChips extends StatelessWidget {
  const DateTimeChips({
    super.key,
    required this.date,
    required this.time,
    required this.dateSemanticLabel,
    required this.timeSemanticLabel,
    required this.onPickDate,
    required this.onPickTime,
  });

  final String date;
  final String time;
  final String dateSemanticLabel;
  final String timeSemanticLabel;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Chip(
            text: date,
            semanticLabel: dateSemanticLabel,
            onTap: onPickDate,
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: _Chip(
            text: time,
            semanticLabel: timeSemanticLabel,
            onTap: onPickTime,
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.semanticLabel,
    required this.onTap,
  });

  final String text;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      side: BorderSide(color: t.line),
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: t.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
              child: Center(
                widthFactor: 1,
                child: Text(text, maxLines: 1, style: context.text.mono),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
