import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/placeholder_body.dart';

final _exerciseProvider = StreamProvider.autoDispose.family<Exercise?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchById(id),
);

/// Exercise detail. Phase 2: the header (name + pencil to Edit exercise)
/// only; Phase 3 adds the Log / History / Graph tabs.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(_exerciseProvider(exerciseId)).value;
    return AppScaffold(
      title: exercise?.name ?? Strings.titleExercise,
      leading: AppBarLeading.back,
      detailTitle: true,
      actions: [
        IconSquareButton(
          icon: AppIcons.pencil,
          iconSize: 20,
          semanticLabel: Strings.a11yEdit,
          onPressed: () => context.push(Routes.editExercise(exerciseId)),
        ),
      ],
      body: const PlaceholderBody(),
    );
  }
}
