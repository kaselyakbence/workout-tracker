import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Small uppercase section heading ("DETAILS", "THIS SESSION").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final style = context.text.sectionLabel;
    return Semantics(
      header: true,
      child: Row(
        children: [
          Expanded(child: Text(label.toUpperCase(), style: style)),
          ?trailing,
        ],
      ),
    );
  }
}
