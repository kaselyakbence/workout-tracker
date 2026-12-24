import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/empty_state.dart';

/// The empty variant (wireframe 23) of the Weight page's History and Graph.
class WeightEmpty extends StatelessWidget {
  const WeightEmpty({
    super.key,
    required this.title,
    required this.message,
    required this.onAdd,
  });

  final String title;
  final String message;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: AppIcons.scale,
    title: title,
    message: message,
    actionLabel: onAdd == null ? null : Strings.addFirstEntry,
    actionIcon: null,
    onAction: onAdd,
    bottomPadding: 60,
  );
}
