import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/services/finish_entry.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/supersets.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../hold/hold_controller.dart';
import '../logging/exercise_rest_time.dart';
import '../logging/log_providers.dart';
import '../logging/log_tab.dart';
import '../logging/rest_timer_bar.dart';
import '../logging/rest_timer_controller.dart';
import '../logging/superset_member.dart';
import 'run_flow.dart';

/// The combined Log of a superset in a run (SSET-4 to SSET-7, boards 166,
/// 167): a switcher of the members in place of the Log | History | Graph
/// tabs, each member's own Log tab under it, and one bottom bar with the
/// rest timer and Finish superset.
///
/// Add set moves on to the next member (SSET-5); the rest timer starts
/// only after the round's last member, with the group's longest rest
/// (SSET-6; TIMER-1 (sprint 7) still applies). A detail page: no swipes
/// between the members (the switcher is the way).
class SupersetLogScreen extends ConsumerStatefulWidget {
  const SupersetLogScreen({super.key, required this.exerciseIds, this.at});

  /// The members still to do, in routine order (2 to 4).
  final List<String> exerciseIds;

  /// The member to open on; else the first that completes the round.
  final String? at;

  @override
  ConsumerState<SupersetLogScreen> createState() => _SupersetLogScreenState();
}

class _SupersetLogScreenState extends ConsumerState<SupersetLogScreen> {
  int? _selected;
  late final List<ValueNotifier<WorkoutSet?>> _editRequests = [
    for (final _ in widget.exerciseIds) ValueNotifier<WorkoutSet?>(null),
  ];

  @override
  void dispose() {
    for (final n in _editRequests) {
      n.dispose();
    }
    super.dispose();
  }

  int _groupRest() => SupersetRounds.restSeconds([
    for (final id in widget.exerciseIds)
      ref.read(exerciseRestSecondsProvider(id)),
  ]);

  /// SSET-5, SSET-6: after a set of [member], move on; after the round's
  /// last member start the group's longest rest, unless the stopwatch's
  /// Add already did ([restHandled], TIME-10) or another member's hold is
  /// on (TIME-11).
  void _added(int member, {required bool restHandled}) {
    final count = widget.exerciseIds.length;
    if (!restHandled &&
        SupersetRounds.restsAfter(member, count) &&
        ref.read(currentSettingsProvider).autoStartRestTimer &&
        !(ref.read(holdProvider)?.isRunning ?? false)) {
      ref
          .read(restTimerProvider.notifier)
          .afterSet(
            restSeconds: _groupRest(),
            exerciseId: widget.exerciseIds[member],
          );
    }
    if (!mounted) return;
    setState(() => _selected = SupersetRounds.nextAfter(member, count));
  }

  void _editOther(int member, WorkoutSet set) {
    setState(() => _selected = member);
    _editRequests[member].value = set;
  }

  Future<void> _finish(List<EntryDetail> drafts) async {
    if (!ref.read(holdProvider.notifier).releaseForFinish(widget.exerciseIds)) {
      unawaited(context.push<void>(Routes.stopwatch));
      return;
    }
    final entries = ref.read(entryRepositoryProvider);
    final withSets = [
      for (final d in drafts)
        if (d.sets.isNotEmpty) d.entry.id,
    ];
    // A member opened but never logged leaves no empty draft behind.
    for (final d in drafts) {
      if (d.sets.isEmpty) await entries.discardDraft(d.entry.id);
    }
    await finishSuperset(ref, withSets);
    // TIMER-11: Finish stops the timer (N13).
    ref.read(restTimerProvider.notifier).reset();
    if (!mounted) return;
    await continueRunAfterFinish(GoRouter.of(context), ref);
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.exerciseIds;
    final members = [
      for (final id in ids) ref.watch(exerciseByIdProvider(id)).value,
    ];
    final drafts = [for (final id in ids) ref.watch(draftProvider(id)).value];
    final ready = members.every((m) => m != null) && ids.length >= 2;
    final counts = [for (final d in drafts) d?.sets.length ?? 0];
    final selected =
        _selected ??
        (ids.contains(widget.at)
            ? ids.indexOf(widget.at!)
            : SupersetRounds.firstToDo(counts));
    final rests = [
      for (final id in ids) ref.watch(exerciseRestSecondsProvider(id)),
    ];
    // The bar shows the rest that will start: the longest member's.
    var longest = 0;
    for (var i = 1; i < rests.length; i++) {
      if (rests[i] > rests[longest]) longest = i;
    }
    final holdRest = SupersetRounds.restSeconds(rests);
    final logged = [...drafts.nonNulls];
    final canFinish = logged.any((d) => d.sets.isNotEmpty);
    return AppScaffold(
      title: Strings.supersetLabel,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToRoutine,
      detailTitle: true,
      bottomBar: ready
          ? BottomActionBar(
              top: 12,
              bottom: 20,
              children: [
                const RestAlertHint(),
                RestTimerBar(exerciseId: ids[longest]),
                const SizedBox(height: AppSpace.sm),
                AppButton(
                  kind: AppButtonKind.accentOutline,
                  label: Strings.finishSuperset,
                  onPressed: canFinish
                      ? () => unawaited(_finish(logged))
                      : null,
                ),
              ],
            )
          : null,
      body: !ready
          ? const SizedBox.shrink()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  child: Semantics(
                    label: Strings.supersetMembers,
                    container: true,
                    child: SegmentedTabs<int>(
                      track: SegmentedTrack.tabs,
                      segments: [
                        for (var i = 0; i < ids.length; i++)
                          (value: i, label: members[i]!.name),
                      ],
                      selected: selected,
                      onChanged: (i) => setState(() => _selected = i),
                    ),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: selected,
                    children: [
                      for (var i = 0; i < ids.length; i++)
                        TickerMode(
                          enabled: i == selected,
                          child: LogTab(
                            key: ValueKey(ids[i]),
                            exercise: members[i]!,
                            superset: SupersetMember(
                              members: [for (final m in members) m!],
                              index: i,
                              onAdded: ({required bool restHandled}) =>
                                  _added(i, restHandled: restHandled),
                              onEditOther: _editOther,
                              editRequest: _editRequests[i],
                              holdRest: SupersetRounds.restsAfter(i, ids.length)
                                  ? holdRest
                                  : 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
