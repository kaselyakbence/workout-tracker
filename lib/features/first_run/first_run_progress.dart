import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';

/// The first-run header's step bar (wireframes 59 to 62, 87; four steps since RUN-9): [count] 4 dp
/// segments with a gap of 4 and 8 dp side padding; the first [step] lit.
class FirstRunProgress extends StatelessWidget {
  const FirstRunProgress({super.key, required this.step, this.count = 4});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: Strings.a11yStepOf(step, count),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
        child: Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.xxs),
              Expanded(
                child: Container(
                  height: AppSize.pageBarSegment,
                  decoration: BoxDecoration(
                    // A thin mark like the page bar: primaryText (D26).
                    color: i < step ? t.primaryText : t.border,
                    borderRadius: BorderRadius.circular(
                      AppRadius.pageBarSegment,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
