import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// The unusual-value line (WARN-2, boards 114 to 119): a 20 dp alert icon
/// and 14/w600 `warning` text (line height 1.45), 10 apart, inset 2 dp.
/// It sits on the page, not on the tint (Q91: as the boards). Announced
/// as it appears (`role="alert"`).
class WarningLine extends StatelessWidget {
  const WarningLine(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.text.choiceBody.copyWith(
      color: t.warning,
      fontWeight: FontWeight.w600,
    );
    // The icon's box is centred on the first line (14 x 1.45 = 20.3).
    return Semantics(
      liveRegion: true,
      container: true,
      label: message,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              AppIcons.alert,
              size: AppSize.warningIcon,
              strokeWidth: 2,
              color: t.warning,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(message, style: style)),
          ],
        ),
      ),
    );
  }
}
