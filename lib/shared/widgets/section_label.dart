import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Small uppercase section heading ("APPEARANCE", "DETAILS"): 12/w700,
/// 0.08em, `muted`, indented 4 as in the wireframes. [top] is the gap
/// above (6 for the first section, 20 for later ones).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.top = 20, this.trailing});

  final String label;
  final double top;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, top, 0, 8),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: context.text.sectionLabel,
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
