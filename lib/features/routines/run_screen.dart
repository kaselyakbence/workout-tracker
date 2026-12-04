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
class RunScreen extends ConsumerWidget {
  const RunScreen({super.key});

  static bool canDiscard(ActiveRun a) => RunRules.canDiscard(
    a.run,
    a.done,
    a.draftSets,
    draftDurations: a.draftDurations,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeRunProvider).value;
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
                  onPressed: () => unawaited(discardWorkout(context, ref)),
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
                  onPressed: () =>
                      unawaited(finishWorkout(context, ref, active)),
                ),
              ],
            ),
      body: active == null || summaries == null
          ? const SizedBox.shrink()
          : _RunBody(active: active, summaries: summaries),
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
                    for (var i = 0; i < run.items.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpace.xxs),
                      Expanded(
                        child: Container(
                          height: AppSize.progressBarHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppRadius.progressBar,
                            ),
                            color: switch (RunRules.state(run.items[i], done)) {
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
        for (var i = 0; i < run.items.length; i++)
          if (summaries[run.items[i].exerciseId] case final summary?)
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.screen,
                i == 0 ? 0 : AppSpace.sm,
                AppSpace.screen,
                0,
              ),
              child: _ItemCard(
                item: run.items[i],
                summary: summary,
                original:
                    summaries[run.items[i].originalExerciseId]?.exercise.name,
                state: RunRules.state(run.items[i], done),
                isNext: identical(run.items[i], next),
                doneSets: active.doneSets[run.items[i].exerciseId],
                draftSets: active.draftSets[run.items[i].exerciseId],
                doneDuration: active.doneDurations[run.items[i].exerciseId],
                draftDuration: active.draftDurations[run.items[i].exerciseId],
                onOpen: () =>
                    context.push(Routes.exerciseInRun(run.items[i].exerciseId)),
                onSwap: () =>
                    unawaited(_swap(context, ref, run.items[i], summary)),
                onReopen: () => unawaited(_reopen(context, ref, run.items[i])),
                onSkip: (skipped) => unawaited(
                  runs.setSkipped(run.items[i].id, skipped: skipped),
                ),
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
    return AppCard(
      minHeight: AppSize.routineRowMinHeight,
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      borderColor: isNext ? t.primaryText : null,
      borderWidth: isNext ? AppSize.accentOutline : AppSize.border,
      onTap: onOpen,
      child: Row(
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
