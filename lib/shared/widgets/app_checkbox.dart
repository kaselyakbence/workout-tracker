import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';

/// Wireframes 55, 56, 62, 63: a 24 dp square (radius 7) with a 2 dp
/// `lineDashed` outline; checked, an accent fill with a 14 dp tick in
/// `onPrimary`. A mark only: the row around it carries the semantics.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: AppSize.checkbox,
      height: AppSize.checkbox,
      decoration: BoxDecoration(
        color: checked ? t.primary : null,
        borderRadius: BorderRadius.circular(AppRadius.checkbox),
        border: checked ? null : Border.all(color: t.lineDashed, width: 2),
      ),
      alignment: Alignment.center,
      child: checked
          ? AppIcon(
              AppIcons.tick,
              size: AppSize.checkboxTick,
              color: t.onPrimary,
            )
          : null,
    );
  }
}
