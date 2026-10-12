import 'package:flutter/material.dart';

import '../../app/app_scaffold.dart';
import '../../core/strings.dart';
import '../../shared/widgets/placeholder_body.dart';

/// Placeholder until its phase in MVP_PLAN.md is built.
class EditExerciseScreen extends StatelessWidget {
  const EditExerciseScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: Strings.titleEditExercise,
      leading: AppBarLeading.close,
      detailTitle: true,
      body: PlaceholderBody(),
    );
  }
}
