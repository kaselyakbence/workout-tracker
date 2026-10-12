import 'package:flutter/material.dart';

import '../../core/strings.dart';
import 'app_icon.dart';
import 'empty_state.dart';

/// Temporary body for screens that a later phase builds. Delete once every
/// screen is real.
class PlaceholderBody extends StatelessWidget {
  const PlaceholderBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: AppIcons.tools,
      title: Strings.placeholderTitle,
      message: Strings.placeholderBody,
    );
  }
}
