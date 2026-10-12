import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'dashed_border.dart';

/// A full-width dashed "add" button (wireframe 25 "+ Add set"): 52 high,
/// radius 14, 1.5 `lineDashed` dashes, 15/w600 label.
class DashedButton extends StatelessWidget {
  const DashedButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.input);
    return Semantics(
      button: true,
      child: DashedBorder(
        radius: AppRadius.input,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: SizedBox(
              height: AppSize.compactButtonHeight,
              width: double.infinity,
              child: Center(
                child: Text(label, style: context.text.buttonCompact),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
