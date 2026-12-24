import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../domain/routine_run.dart';
import '../../domain/run_order.dart';
import '../../domain/supersets.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/dashed_button.dart';
import 'exercise_picker_sheet.dart';
import 'routine_providers.dart';
import 'run_flow.dart';

/// Routine in progress (wireframes 34 and 43, ROUT-5 to ROUT-9, ROUT-17):
/// progress, one card per item (Done, To do with swap and skip, Skipped
/// with Undo), "+ Add exercise for today", and Finish workout or, while
/// nothing is done or in progress, Discard workout.
class RunScreen extends ConsumerStatefulWidget {
  const RunScreen({super.key});

  static bool canDiscard(ActiveRun a) => RunRules.canDiscard(
    a.run,
    a.done,
    a.draftSets,
    draftDurations: a.draftDurations,
  );

  @override
  ConsumerState<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends ConsumerState<RunScreen> {
  /// The run from the tap on Finish workout until the next page opens. The
  /// run itself is gone by then, and the rating page may wait for the
  /// finish animation (A153): the screen keeps showing it, without
  /// reacting, so a second tap can't finish twice.
  ActiveRun? _finishing;

  /// Open while Finish workout waits for this screen to be in front again.
  Completer<bool>? _onTop;

  Future<bool> _onTopAgain() {
    if (!mounted) return Future.value(false);
    final waiting = _onTop ??= Completer<bool>();
    _checkOnTop();
    return waiting.future;
  }

  /// After the frame: a sheet that closes to open a page leaves this screen
  /// in front only until that page is built.
  void _checkOnTop() {
    if (_onTop == null) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
        _onTop?.complete(true);
        _onTop = null;
      })
      ..ensureVisualUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again whenever a page or sheet opens or closes above.
    ModalRoute.isCurrentOf(context);
    _checkOnTop();
  }

  @override
  void dispose() {
    _onTop?.complete(false);
    super.dispose();
  }

  Future<void> _finish(ActiveRun active) async {
    if (_finishing != null) return;
    setState(() => _finishing = active);
    var finished = false;
    try {
      finished = await finishWorkout(
        context,
        ref,
        active,
        onTopAgain: _onTopAgain,
      );
    } finally {
      if (!finished && mounted) setState(() => _finishing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _finishing ?? ref.watch(activeRunProvider).value;
    final summaries = ref.watch(exerciseSummariesProvider);
    return AppScaffold(
      title: active?.routineName ?? Strings.workoutFallback,
      leading: AppBarLeading.back,
      detailTitle: true,
      bottomBar: active == null
          ? null
          // ROUT-17: Discard while nothing is done or in progress; it turns
          // into Finish workout by itself (the run is watched live).
          : RunScreen.canDiscard(active)
          ? BottomActionBar(
              children: [
                AppButton(
                  kind: AppButtonKind.dangerConfirm,
                  label: Strings.discardWorkout,
                  onPressed: () =>
                      unawaited(discardWorkout(context, ref, active)),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  Strings.discardWorkoutNote,
                  textAlign: TextAlign.center,
                  style: context.text.hint,
                ),
              ],
            )
          : BottomActionBar(
              children: [
                AppButton.primary(
                  label: Strings.finishWorkout,
                  onPressed: () => unawaited(_finish(active)),
                ),
              ],
            ),
      body: active == null || summaries == null
          ? const SizedBox.shrink()
          : AbsorbPointer(
              absorbing: _finishing != null,
              child: _RunBody(active: active, summaries: summaries),
            ),
    );
  }
}

class _RunBody extends ConsumerWidget {
  const _RunBody({required this.active, required this.summaries});

  final ActiveRun active;
  final Map<String, ExerciseSummary> summaries;

  Set<String> get _inRun => {for (final i in active.run.items) i.exerciseId};

  /// The pencil on a done item (sprint 7, RUN-13, RUN-14): reopens its
  /// latest finished session as a draft with its sets, then opens its Log.
  /// No confirmation: nothing is lost. With a draft already, the Log just
  /// opens on it (Q78a).
  Future<void> _reopen(
    BuildContext context,
    WidgetRef ref,
    RunItem item,
  ) async {
    final entryId = RunRules.reopenEntryId(
      item,
      active.done,
      doneEntryIds: active.doneEntryIds,
      hasDraft: active.hasDraft(item.exerciseId),
    );
    if (entryId != null) {
      await ref.read(entryRepositoryProvider).reopen(entryId);
    }
    if (!context.mounted) return;
    unawaited(context.push(Routes.exerciseInRun(item.exerciseId)));
  }

  /// The pencil on a done member of a superset (SSET-9, PROPOSED, A100):
  /// every done member of the group is reopened as a draft and the
  /// combined Log opens on the tapped one.
  Future<void> _reopenGroup(
    BuildContext context,
    WidgetRef ref,
    List<RunItem> group,
    RunItem item,
  ) async {
    final entries = ref.read(entryRepositoryProvider);
    final open = <String>[];
    for (final member in group) {
      if (RunRules.state(member, active.done) == RunItemState.skipped) {
        continue;
      }
      if (!active.done.contains(member.exerciseId)) {
        open.add(member.exerciseId);
        continue;
      }
      final entryId = RunRules.reopenEntryId(
        member,
        active.done,
        doneEntryIds: active.doneEntryIds,
        hasDraft: active.hasDraft(member.exerciseId),
      );
      if (entryId == null || await entries.reopen(entryId)) {
        open.add(member.exerciseId);
      }
    }
    if (!context.mounted) return;
    unawaited(
      context.push(
        open.length >= 2 && open.contains(item.exerciseId)
            ? Routes.supersetLog(open, at: item.exerciseId)
            : Routes.exerciseInRun(item.exerciseId),
      ),
    );
  }

  Future<void> _swap(
    BuildContext context,
    WidgetRef ref,
    RunItem item,
    ExerciseSummary current,
  ) async {
    final picked = await showExercisePicker(
      context: context,
      title: Strings.swapNamed(current.exercise.name),
      note: Strings.swapNote,
      confirmLabel: Strings.swap,
      exclude: _inRun,
      swapping: current,
    );
    if (picked == null || picked.isEmpty) return;
    await ref.read(runRepositoryProvider).swap(item.id, picked.single);
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final picked = await showExercisePicker(
      context: context,
      title: Strings.addForTodayTitle,
      note: Strings.addForTodayNote,
      confirmLabel: Strings.add,
      exclude: _inRun,
    );
    if (picked == null || picked.isEmpty) return;
    await ref.read(runRepositoryProvider).add(picked.single);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final run = active.run;
    final done = active.done;
    final progress = RunRules.progress(run, done);
    final next = RunRules.nextUp(run, done);
    final started = ref.watch(dateFormatterProvider).time(run.startedAt);
    final runs = ref.read(runRepositoryProvider);
    final cardio = cardioIdsOf(summaries);
    // ROUT-19: done, to do, skipped. SSET-3: a superset is one block; a
    // lone item (or one whose summary is missing) its own card.
    final order = RunOrder.blocks(active, cardio: cardio);
    final bar = [for (final block in order) ...block];
    final blocks = [
      for (final block in order)
        if (block.where((i) => summaries.containsKey(i.exerciseId)).toList()
            case final shown when shown.isNotEmpty)
          shown,
    ];

    Widget item(RunItem i, {required bool isNext, List<RunItem>? group}) {
      final summary = summaries[i.exerciseId]!;
      return _ItemCard(
        item: i,
        summary: summary,
        original: summaries[i.originalExerciseId]?.exercise.name,
        state: RunRules.state(i, done),
        isNext: isNext,
        grouped: group != null,
        doneSets: active.doneSets[i.exerciseId],
        draftSets: active.draftSets[i.exerciseId],
        doneDuration: active.doneDurations[i.exerciseId],
        draftDuration: active.draftDurations[i.exerciseId],
        onOpen: () => context.push(runItemLocation(active, i, cardio: cardio)),
        onSwap: () => unawaited(_swap(context, ref, i, summary)),
        onReopen: () => unawaited(
          group == null
              ? _reopen(context, ref, i)
              : _reopenGroup(context, ref, group, i),
        ),
        onSkip: (skipped) => unawaited(runs.setSkipped(i.id, skipped: skipped)),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.xxl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      Strings.runProgress(
                        progress.done,
                        progress.total,
                        progress.skipped,
                      ),
                      style: text.buttonSmall,
                    ),
                  ),
                  Text(Strings.runStarted(started), style: text.monoSmall),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final (i, item) in bar.indexed) ...[
                      if (i > 0) const SizedBox(width: AppSpace.xxs),
                      Expanded(
                        child: Container(
                          height: AppSize.progressBarHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppRadius.progressBar,
                            ),
                            color: switch (RunRules.state(item, done)) {
                              RunItemState.done => t.mark,
                              RunItemState.skipped => t.border2,
                              RunItemState.toDo => t.border,
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final (b, block) in blocks.indexed)
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.screen,
              b == 0 ? 0 : AppSpace.sm,
              AppSpace.screen,
              0,
            ),
            child: block.length == 1
                ? item(block.single, isNext: identical(block.single, next))
                : _SupersetBlock(
                    isNext: block.any((i) => identical(i, next)),
                    onOpen: () {
                      final toDo = SupersetLinks.toDo(block, done: done);
                      if (toDo.isEmpty) return;
                      unawaited(
                        context.push(
                          runItemLocation(
                            active,
                            block.firstWhere((i) => i.exerciseId == toDo.first),
                            cardio: cardio,
                          ),
                        ),
                      );
                    },
                    rows: [
                      for (final i in block)
                        item(i, isNext: false, group: block),
                    ],
                  ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.sm,
            AppSpace.screen,
            0,
          ),
          child: DashedButton(
            label: Strings.addForToday,
            onPressed: () => unawaited(_add(context, ref)),
          ),
        ),
      ],
    );
  }
}

/// One run item (wireframe 34).
class _ItemCard extends ConsumerWidget {
  const _ItemCard({
    required this.item,
    required this.summary,
    required this.original,
    required this.state,
    required this.isNext,
    this.grouped = false,
    required this.doneSets,
    required this.draftSets,
    this.doneDuration,
    this.draftDuration,
    required this.onOpen,
    required this.onSwap,
    required this.onReopen,
    required this.onSkip,
  });

  final RunItem item;
  final ExerciseSummary summary;
  final String? original;
  final RunItemState state;
  final bool isNext;

  /// A member row inside a superset's block (SSET-3): no card of its own.
  final bool grouped;
  final List<SetData>? doneSets;
  final int? draftSets;

  /// A cardio activity's done or in-progress duration (CARDIO-12).
  final int? doneDuration;
  final int? draftDuration;
  final VoidCallback onOpen;
  final VoidCallback onSwap;
  final VoidCallback onReopen;
  final ValueChanged<bool> onSkip;

  /// A cardio activity's line: its duration instead of sets (CARDIO-12).
  String _cardioMeta() {
    switch (state) {
      case RunItemState.skipped:
        return Strings.skippedState;
      case RunItemState.done:
        final d = doneDuration;
        return d == null ? '' : CardioDuration.format(d);
      case RunItemState.toDo:
        if (draftDuration case final d?) {
          return Strings.inProgressDuration(CardioDuration.format(d));
        }
        final last = summary.lastDurationSeconds;
        return last == null
            ? Strings.neverLogged
            : Strings.lastDuration(CardioDuration.format(last));
    }
  }

  String _meta(WidgetRef ref) {
    if (summary.exercise.type == ExerciseType.cardio) return _cardioMeta();
    final numbers = ref.watch(numberFormatterProvider);
    final unit = summary.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    String top(SetData s) =>
        numbers.topSet(s, unit, useWeight: summary.exercise.useWeight);
    switch (state) {
      case RunItemState.skipped:
        return Strings.skippedState;
      case RunItemState.done:
        final sets = doneSets ?? const <SetData>[];
        final best = topSet(sets, summary.exercise);
        return best == null ? '' : Strings.doneSummary(sets.length, top(best));
      case RunItemState.toDo:
        if (draftSets case final n?) return Strings.inProgressSets(n);
        final last = summary.topSet;
        return [
          ?summary.category?.name,
          if (last == null) Strings.neverLogged else Strings.lastTop(top(last)),
        ].join(Strings.metaSeparator);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final name = summary.exercise.name;
    final meta = _meta(ref);
    final swapped = original != null && state != RunItemState.done;
    final row = Row(
      children: [
        _StatusDot(state: state),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isNext) ...[
                Text(
                  Strings.nextUp.toUpperCase(),
                  style: text.drawerSection.copyWith(color: t.primaryText),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                name,
                style: text.rowTitle.copyWith(
                  color: state == RunItemState.skipped ? t.muted : t.text,
                ),
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(meta, style: text.secondary),
              ],
              if (swapped) ...[
                const SizedBox(height: 2),
                Text(Strings.insteadOf(original!), style: text.hint),
              ],
            ],
          ),
        ),
        switch (state) {
          RunItemState.toDo => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _IconAction(
                icon: AppIcons.swap,
                label: Strings.swapNamed(name),
                onTap: onSwap,
              ),
              const SizedBox(width: 2),
              _IconAction(
                icon: AppIcons.skip,
                label: Strings.skipNamed(name),
                onTap: () => onSkip(true),
              ),
            ],
          ),
          RunItemState.skipped => Padding(
            padding: const EdgeInsets.only(right: AppSpace.xxs),
            child: _UndoPill(
              label: Strings.undoSkipNamed(name),
              onTap: () => onSkip(false),
            ),
          ),
          // RUN-13: a pencil in place of the chevron.
          RunItemState.done => _IconAction(
            icon: AppIcons.pencil,
            label: Strings.reopenNamed(name),
            onTap: onReopen,
          ),
        },
      ],
    );
    if (grouped) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSize.routineRowMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: row,
            ),
          ),
        ),
      );
    }
    return AppCard(
      minHeight: AppSize.routineRowMinHeight,
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      borderColor: isNext ? t.primaryText : null,
      borderWidth: isNext ? AppSize.accentOutline : AppSize.border,
      onTap: onOpen,
      child: row,
    );
  }
}

/// A superset in the routine in progress (SSET-3, board 165): one card
/// with "SUPERSET · NEXT UP" (or "SUPERSET" when another item is next)
/// over its members, a hairline between them, each with its own Swap and
/// Skip. A tap on the header opens the combined Log.
class _SupersetBlock extends StatelessWidget {
  const _SupersetBlock({
    required this.isNext,
    required this.onOpen,
    required this.rows,
  });

  final bool isNext;
  final VoidCallback onOpen;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = isNext ? t.primaryText : t.muted;
    return AppCard(
      padding: const EdgeInsets.only(top: 10),
      borderColor: isNext ? t.mark : null,
      borderWidth: isNext ? AppSize.accentOutline : AppSize.border,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.link,
                    size: 14,
                    strokeWidth: 2.4,
                    color: isNext ? t.mark : t.muted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      (isNext ? Strings.supersetNextUp : Strings.supersetLabel)
                          .toUpperCase(),
                      style: context.text.drawerSection.copyWith(color: label),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(height: AppSize.border, color: t.divider),
              ),
            row,
          ],
        ],
      ),
    );
  }
}

/// 28 dp status dot: accent with a check (Done), a `border2` ring (To
/// do), a `border2` ring with a dash (Skipped).
class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.state});

  final RunItemState state;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return switch (state) {
      RunItemState.done => Semantics(
        label: Strings.doneState,
        child: Container(
          width: AppSize.statusDot,
          height: AppSize.statusDot,
          decoration: BoxDecoration(shape: BoxShape.circle, color: t.primary),
          alignment: Alignment.center,
          child: AppIcon(AppIcons.check, size: 14, color: t.onPrimary),
        ),
      ),
      RunItemState.toDo => Container(
        width: AppSize.statusDot,
        height: AppSize.statusDot,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: t.border2, width: AppSize.accentOutline),
        ),
      ),
      RunItemState.skipped => Container(
        width: AppSize.statusDot,
        height: AppSize.statusDot,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: t.border2, width: AppSize.accentOutline),
        ),
        alignment: Alignment.center,
        child: AppIcon(
          AppIcons.minus,
          size: 12,
          strokeWidth: 3,
          color: t.muted,
        ),
      ),
    };
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.iconButton);
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSize.minTouch,
          child: Center(
            child: AppIcon(icon, size: 20, color: context.tokens.text),
          ),
        ),
      ),
    );
  }
}

class _UndoPill extends StatelessWidget {
  const _UndoPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: t.border2),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg + AppSize.border,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(Strings.undo, style: context.text.buttonSmall),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
