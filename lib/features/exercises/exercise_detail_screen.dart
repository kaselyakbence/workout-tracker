import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../graph/exercise_graph_tab.dart';
import '../history/exercise_history_tab.dart';
import '../logging/log_tab.dart';

enum ExerciseTab { log, history, graph }

/// Exercise detail (wireframes 7 to 9): name, pencil to Edit exercise,
/// and the Log | History | Graph tabs.
///
/// Sprint 2: the tabs are pages of a [PageView], so they can be changed by
/// swiping as well as by tapping (NAV-1), and all three stay alive once
/// built, so nothing is lost when switching (NAV-2: stepper values not yet
/// added, notes, date/time chips, the Graph's metric and range). On the
/// Graph, a drag on a scrollable chart scrolls the chart; elsewhere it
/// changes the tab (NAV-3).
class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.exerciseId,
    this.fromRun = false,
  });

  final String exerciseId;

  /// Opened from a routine or its run (ROUT-5, ROUT-15).
  final bool fromRun;

  @override
  ConsumerState<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  ExerciseTab _tab = ExerciseTab.log;
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// A tap on a tab switches at once, as before (no slide through the
  /// tabs in between); a swipe animates (NAV-1).
  void _select(ExerciseTab tab) {
    setState(() => _tab = tab);
    _pages.jumpToPage(tab.index);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(exerciseByIdProvider(widget.exerciseId));
    final exercise = async.value;
    return AppScaffold(
      // Blank while loading (no flicker); "Exercise" if the id is unknown.
      title: exercise?.name ?? (async.hasValue ? Strings.titleExercise : ''),
      leading: AppBarLeading.back,
      leadingSemanticLabel: widget.fromRun
          ? Strings.backToRoutine
          : Strings.backToExercises,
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
          ? LogBottomBar(exerciseId: widget.exerciseId, fromRun: widget.fromRun)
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
                    onChanged: _select,
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (i) =>
                        setState(() => _tab = ExerciseTab.values[i]),
                    children: [
                      _KeepAlive(child: LogTab(exercise: exercise)),
                      _KeepAlive(
                        child: ExerciseHistoryTab(
                          exercise: exercise,
                          onLogSet: () => _select(ExerciseTab.log),
                        ),
                      ),
                      _KeepAlive(child: ExerciseGraphTab(exercise: exercise)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Keeps a tab page alive when it scrolls out of the [PageView] (NAV-2).
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
