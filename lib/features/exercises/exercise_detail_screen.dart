import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../graph/exercise_graph_tab.dart';
import '../history/exercise_history_tab.dart';
import '../logging/log_tab.dart';

final _exerciseProvider = StreamProvider.autoDispose.family<Exercise?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchById(id),
);

enum ExerciseTab { log, history, graph }

/// Exercise detail (wireframes 7 to 9): name, pencil to Edit exercise,
/// and the Log | History | Graph tabs.
class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  ExerciseTab _tab = ExerciseTab.log;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_exerciseProvider(widget.exerciseId));
    final exercise = async.value;
    return AppScaffold(
      // Blank while loading (no flicker); "Exercise" if the id is unknown.
      title: exercise?.name ?? (async.hasValue ? Strings.titleExercise : ''),
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToExercises,
      detailTitle: true,
      actions: [
        IconSquareButton(
          icon: AppIcons.pencil,
          iconSize: 20,
          semanticLabel: Strings.editExercise,
          onPressed: () => context.push(Routes.editExercise(widget.exerciseId)),
        ),
      ],
      bottomBar: exercise != null && _tab == ExerciseTab.log
          ? LogBottomBar(exerciseId: widget.exerciseId)
          : null,
      body: exercise == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  child: SegmentedTabs<ExerciseTab>(
                    track: SegmentedTrack.tabs,
                    segments: const [
                      (value: ExerciseTab.log, label: Strings.tabLog),
                      (value: ExerciseTab.history, label: Strings.tabHistory),
                      (value: ExerciseTab.graph, label: Strings.tabGraph),
                    ],
                    selected: _tab,
                    onChanged: (t) => setState(() => _tab = t),
                  ),
                ),
                Expanded(
                  child: switch (_tab) {
                    ExerciseTab.log => LogTab(exercise: exercise),
                    ExerciseTab.history => ExerciseHistoryTab(
                      exercise: exercise,
                      onLogSet: () => setState(() => _tab = ExerciseTab.log),
                    ),
                    ExerciseTab.graph => ExerciseGraphTab(exercise: exercise),
                  },
                ),
              ],
            ),
    );
  }
}
