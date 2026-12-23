import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/gestures/swipe_detectors.dart';
import '../../app/routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/unusual_values.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../routines/run_title.dart';
import '../warnings/unusual_warnings.dart';
import 'cardio_graph_tab.dart';
import 'cardio_history_tab.dart';
import 'cardio_log_tab.dart';
import 'cardio_providers.dart';

enum _CardioTab { log, history, graph }

/// A cardio activity (wireframe 29, CARDIO-5 to CARDIO-9): back arrow,
/// name, pencil to Edit cardio activity, and the Log | History | Graph
/// tabs of a [SwipeTabView] (NAV-13), kept alive like an exercise's.
///
/// Opened from the Cardio list (`/cardio/:id`), or as `/exercises/:id`
/// from a routine run, the Unfinished sheet or anywhere an exercise id is
/// pushed: `ExerciseDetailScreen` shows this page for a cardio activity.
class CardioDetailScreen extends ConsumerStatefulWidget {
  const CardioDetailScreen({
    super.key,
    required this.exerciseId,
    this.fromRun = false,
    this.backLabel = Strings.backToCardio,
    this.openHistory = false,
  });

  final String exerciseId;

  /// Opened from a routine or its run (CARDIO-12).
  final bool fromRun;
  final String backLabel;

  /// Opens on the History tab (RATE-11).
  final bool openHistory;

  @override
  ConsumerState<CardioDetailScreen> createState() => _CardioDetailScreenState();
}

class _CardioDetailScreenState extends ConsumerState<CardioDetailScreen> {
  late _CardioTab _tab = widget.openHistory
      ? _CardioTab.history
      : _CardioTab.log;
  late final PageController _pages;
  late final CardioLogController _log;

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _tab.index);
    _log = cardioLogController(ref, widget.exerciseId);
    // Edit cardio activity changes the Log's cards (fields turned on or
    // off). Heard here, not in the Log tab: a page opened on History builds
    // that tab only later (RATE-11).
    ref.listenManual(cardioFieldsProvider(widget.exerciseId), (_, next) {
      final fields = next.value;
      if (fields != null) _log.fieldsChanged(fields);
    });
    // WARN-7: the Log checks the total against this activity's sessions.
    ref.listenManual(
      unusualReferenceProvider((
        exerciseId: widget.exerciseId,
        excludeEntryId: null,
      )),
      (_, next) => _log.reference = next.value?[UnusualKind.duration],
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    _log.dispose();
    super.dispose();
  }

  void _select(_CardioTab tab) {
    setState(() => _tab = tab);
    _pages.jumpToPage(tab.index);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(exerciseByIdProvider(widget.exerciseId));
    final exercise = async.value;
    final title = exercise?.name ?? (async.hasValue ? Strings.navCardio : '');
    return AppScaffold(
      title: title,
      // LOG-2 (sprint 5) on the cardio page too (Q48).
      titleWidget: widget.fromRun
          ? RunTitle(exerciseId: widget.exerciseId, title: title)
          : null,
      leading: AppBarLeading.back,
      leadingSemanticLabel: widget.fromRun
          ? Strings.backToRoutine
          : widget.backLabel,
      detailTitle: true,
      actions: [
        IconSquareButton(
          icon: AppIcons.pencil,
          iconSize: 20,
          semanticLabel: Strings.editCardio,
          onPressed: () => context.push(Routes.editCardio(widget.exerciseId)),
        ),
      ],
      bottomBar: exercise != null && _tab == _CardioTab.log
          ? CardioBottomBar(controller: _log, fromRun: widget.fromRun)
          : null,
      body: exercise == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  child: SegmentedTabs<_CardioTab>(
                    track: SegmentedTrack.tabs,
                    segments: const [
                      (value: _CardioTab.log, label: Strings.tabLog),
                      (value: _CardioTab.history, label: Strings.tabHistory),
                      (value: _CardioTab.graph, label: Strings.tabGraph),
                    ],
                    selected: _tab,
                    onChanged: _select,
                  ),
                ),
                Expanded(
                  child: SwipeTabView(
                    controller: _pages,
                    onPageChanged: (i) =>
                        setState(() => _tab = _CardioTab.values[i]),
                    children: [
                      CardioLogTab(controller: _log),
                      CardioHistoryTab(
                        exercise: exercise,
                        onLog: () => _select(_CardioTab.log),
                      ),
                      CardioGraphTab(exercise: exercise),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
