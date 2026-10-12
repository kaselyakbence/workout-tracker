import 'package:flutter/material.dart';

import '../../app/app_scaffold.dart';
import '../../core/strings.dart';
import '../../shared/widgets/placeholder_body.dart';

/// Placeholder until its phase in MVP_PLAN.md is built.
class EditSessionScreen extends StatelessWidget {
  const EditSessionScreen({super.key, required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: Strings.titleEditSession,
      leading: AppBarLeading.close,
      detailTitle: true,
      body: PlaceholderBody(),
    );
  }
}
