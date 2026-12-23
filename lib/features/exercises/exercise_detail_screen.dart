import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/gestures/swipe_detectors.dart';
import '../../app/routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../cardio/cardio_detail_screen.dart';
import '../graph/exercise_graph_tab.dart';
import '../history/exercise_history_tab.dart';
import '../history/history_focus.dart';
import '../logging/log_tab.dart';
import '../routines/run_title.dart';

enum ExerciseTab { log, history, graph }

/// Exercise detail (wireframes 7 to 9): name, pencil to Edit exercise,
/// and the Log | History | Graph tabs.
///
/// Sprint 2: the tabs are pages of a [SwipeTabView] (sprint 3: shared by
/// every tabbed page, NAV-13), so they can be changed by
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
    this.historyFocus,
    this.openHistory = false,
  });

  final String exerciseId;

  /// Opens on the History tab at this session and set (PR-9).
  final HistoryFocus? historyFocus;

  /// Opens on the History tab (RATE-11).
  final bool openHistory;

  /// Opened from a routine or its run (ROUT-5, ROUT-15).
  final bool fromRun;

  @override
  ConsumerState<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  late ExerciseTab _tab = widget.openHistory || widget.historyFocus != null
      ? ExerciseTab.history
      : ExerciseTab.log;
  late final PageController _pages;

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _tab.index);
  }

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
    // A cardio activity has its own page (CARDIO-5); its type never
    // changes, so the switch happens at most once, before any input.
    if (exercise?.type == ExerciseType.cardio) {
      return CardioDetailScreen(
        exerciseId: widget.exerciseId,
        fromRun: widget.fromRun,
        openHistory: widget.openHistory,
        backLabel: Strings.a11yBack,
      );
    }
    // Blank while loading (no flicker); "Exercise" if the id is unknown.
    final title =
        exercise?.name ?? (async.hasValue ? Strings.titleExercise : '');
    return AppScaffold(
      title: title,
      // LOG-2 (sprint 5): the routine line under the name in a run.
      titleWidget: widget.fromRun
          ? RunTitle(exerciseId: widget.exerciseId, title: title)
          : null,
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
                  child: SwipeTabView(
                    controller: _pages,
                    onPageChanged: (i) =>
                        setState(() => _tab = ExerciseTab.values[i]),
                    children: [
                      LogTab(exercise: exercise),
                      ExerciseHistoryTab(
                        exercise: exercise,
                        focus: widget.historyFocus,
                        onLogSet: () => _select(ExerciseTab.log),
                      ),
                      ExerciseGraphTab(exercise: exercise),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
