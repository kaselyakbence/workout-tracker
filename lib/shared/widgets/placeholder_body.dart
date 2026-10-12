import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/strings.dart';
import 'empty_state.dart';

/// Temporary body for screens that a later phase builds. Delete once every
/// screen is real.
class PlaceholderBody extends StatelessWidget {
  const PlaceholderBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: LucideIcons.hammer,
      title: Strings.placeholderTitle,
      message: Strings.placeholderBody,
    );
  }
}
