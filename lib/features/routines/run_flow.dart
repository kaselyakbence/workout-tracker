import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/finish_celebration.dart';
import '../../app/routes.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/routine_run.dart';
import '../../domain/supersets.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../hold/hold_controller.dart';
import 'routine_providers.dart';

/// Navigation and dialogs around a routine run (ROUT-4, ROUT-5, ROUT-9).
/// (React analogy: the action creators the run screens call.)

/// Starts [routine] (ROUT-4) and opens its run screen, or the Log screen
/// of [atExerciseId] on top of it (ROUT-14). If this routine is already
/// running it resumes it; if another one is, it asks first.
Future<void> startRoutine(
  BuildContext context,
  WidgetRef ref,
  Routine routine, {
  String? atExerciseId,
}) async {
  final router = GoRouter.of(context);
  final runs = ref.read(runRepositoryProvider);
  final current = await runs.active();
  if (current != null && current.run.routineId != routine.id) {
    if (!context.mounted) return;
    final choice = await _askConflict(
      context,
      current.routineName ?? Strings.workoutFallback,
    );
    if (choice == null) return;
    if (choice == _Conflict.resume) {
      router.go(Routes.routineRun);
      return;
    }
    if (_stopsForHold(router, ref, current)) return;
    // "Finish it and start": the current run ends as it is; its routine
    // keeps its list (no update question in this shortcut). Like any
    // finish, it records a completion if something was done (ROUT-16).
    await runs.finish(at: zonedNow(ref));
  }
  if (current == null || current.run.routineId != routine.id) {
    try {
      await runs.start(routine.id, at: zonedNow(ref));
    } on InvalidRoutineException {
      if (context.mounted) await _tellAllHidden(context);
      return;
    }
  }
  router.go(Routes.routineRun);
  if (atExerciseId != null) {
    final active = await runs.active();
    final item = active?.run.items
        .where((i) => i.exerciseId == atExerciseId)
        .firstOrNull;
    if (item != null) {
      unawaitedPush(
        router,
        runItemLocation(
          active!,
          item,
          cardio: cardioIdsOf(ref.read(exerciseSummariesProvider)),
        ),
      );
    }
  }
}

/// Before a run ends (A189): true when the stopwatch of one of its exercises
/// has time on it. It opens instead, to add the time or discard it first;
/// added later it would be outside the run.
bool _stopsForHold(GoRouter router, WidgetRef ref, ActiveRun active) {
  final released = ref.read(holdProvider.notifier).releaseForFinish([
    for (final i in active.run.items) i.exerciseId,
  ]);
  if (!released) unawaitedPush(router, Routes.stopwatch);
  return !released;
}

/// `router.push` returns a future that completes when the page pops; the
/// run flow never waits for it.
void unawaitedPush(GoRouter router, String location) {
  router.push<void>(location).ignore();
}

enum _Conflict { resume, finishAndStart }

Future<_Conflict?> _askConflict(BuildContext context, String current) =>
    showDialog<_Conflict>(
      context: context,
      builder: (context) => StackedDialog(
        title: Strings.runConflictTitle,
        message: Strings.runConflictMessage(current),
        actions: [
          AppButton.primary(
            label: Strings.resumeCurrent,
            compact: true,
            onPressed: () => Navigator.of(context).pop(_Conflict.resume),
          ),
          AppButton.secondary(
            label: Strings.finishAndStart,
            compact: true,
            onPressed: () =>
                Navigator.of(context).pop(_Conflict.finishAndStart),
          ),
        ],
        textAction: (
          label: Strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );

Future<void> _tellAllHidden(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AppDialog(
    title: Strings.allHiddenTitle,
    body: const Padding(
      padding: EdgeInsets.only(top: 8),
      child: DialogMessage(Strings.allHiddenMessage),
    ),
    actions: [
      AppButton.secondary(
        label: Strings.ok,
        compact: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);

/// After Finish exercise, Finish session or Finish superset opened from
/// the run (ROUT-18): the first exercise still to do, the same as NEXT UP,
/// else the run screen. The finished entry is already saved, so the run's
/// Done states include it.
Future<void> continueRunAfterFinish(GoRouter router, WidgetRef ref) async {
  final active = await ref.read(runRepositoryProvider).active();
  if (active == null) {
    router.go(Routes.home);
    return;
  }
  final next = RunRules.nextUp(active.run, active.done);
  if (next == null) {
    router.go(Routes.routineRun);
  } else {
    router
        .pushReplacement<void>(
          runItemLocation(
            active,
            next,
            cardio: cardioIdsOf(ref.read(exerciseSummariesProvider)),
          ),
        )
        .ignore();
  }
}

/// The ids of the cardio activities among [summaries] (they never join a
/// superset, SSET-1).
Set<String> cardioIdsOf(Map<String, ExerciseSummary>? summaries) => {
  for (final s in (summaries ?? const {}).values)
    if (s.exercise.type == ExerciseType.cardio) s.exercise.id,
};

/// Where a run item opens (SSET-3, SSET-4): a member of a superset with
/// two or more members still to do opens the group's combined Log on it;
/// anything else (a lone item, the last member left) its own Log.
String runItemLocation(
  ActiveRun active,
  RunItem item, {
  required Set<String> cardio,
}) {
  for (final block in SupersetLinks.runBlocks(active.run, cardio: cardio)) {
    if (block.length < 2 || !block.any((i) => i.id == item.id)) continue;
    final toDo = SupersetLinks.toDo(block, done: active.done);
    if (toDo.length >= 2 && toDo.contains(item.exerciseId)) {
      return Routes.supersetLog(toDo, at: item.exerciseId);
    }
  }
  return Routes.exerciseInRun(item.exerciseId);
}

/// Finish workout (ROUT-9): no dialog when the run matches its routine
/// (or the routine is gone); otherwise update, keep, or keep training.
/// Then the rating page of the finished run (RATE-1), or Home when the
/// finish recorded no completion (nothing done, or the routine deleted
/// meanwhile) or no session belongs to it. Returns whether the run was finished.
///
/// [onTopAgain] completes once the run screen is the page in front (true)
/// or gone (false): a row of the new-record sheet leads on to the record's
/// details and its session, which the rating page must not replace.
Future<bool> finishWorkout(
  BuildContext context,
  WidgetRef ref,
  ActiveRun active, {
  required Future<bool> Function() onTopAgain,
}) async {
  final router = GoRouter.of(context);
  final runs = ref.read(runRepositoryProvider);
  final entries = ref.read(entryRepositoryProvider);
  final celebration = ref.read(finishCelebrationProvider.notifier);
  if (_stopsForHold(router, ref, active)) return false;
  Future<bool> leave(RoutineCompletion? completion) async {
    // A run can end with only a draft an earlier run left behind: that
    // session stays the earlier run's (A105), so there is nothing to rate.
    if (completion == null ||
        (await entries.watchFinishedOfCompletion(completion.id).first)
            .isEmpty) {
      router.go(Routes.home);
    } else {
      // A fast tap finishes at once, but the page waits for the finish
      // animation and the new-record sheet (A153).
      await celebration.over;
      if (await onTopAgain()) router.go(Routes.rateRoutine(completion.id));
    }
    return true;
  }

  final diff = RunRules.differences(active.run, active.done);
  final name = active.routineName;
  if (!diff.any || name == null) {
    return leave(await runs.finish(at: zonedNow(ref)));
  }
  final routine = await ref
      .read(routineRepositoryProvider)
      .byId(active.run.routineId!);
  final updated = RunRules.updatedExerciseIds(
    active.run,
    active.done,
    routineExerciseIds: routine?.exerciseIds ?? const [],
  );
  if (!context.mounted) return false;
  final parts = [
    if (diff.skipped > 0) Strings.diffSkipped(diff.skipped),
    if (diff.notDone > 0) Strings.diffNotDone(diff.notDone),
    if (diff.swapped > 0) Strings.diffSwapped(diff.swapped),
    if (diff.added > 0) Strings.diffAdded(diff.added),
  ];
  final choice = await showDialog<_Finish>(
    context: context,
    builder: (context) => FinishWorkoutDialog(
      message: Strings.finishWorkoutMessage(name, parts),
      canUpdate: updated.isNotEmpty,
    ),
  );
  switch (choice) {
    case _Finish.update:
      return leave(
        await runs.finish(
          at: zonedNow(ref),
          updateRoutineTo: updated,
          // SSET-1: linked neighbours that both stay keep their link.
          updateLinks: SupersetLinks.keptLinks(
            [for (final i in active.run.items) i.exerciseId],
            [for (final i in active.run.items) i.linkedNext],
            kept: updated,
          ),
        ),
      );
    case _Finish.keep:
      return leave(await runs.finish(at: zonedNow(ref)));
    case null:
      return false; // Keep training
  }
}

enum _Finish { update, keep }

/// Discard workout (ROUT-17, wireframe 43): after the confirmation the
/// run is deleted (nothing recorded) and the Routines list opens. If
/// something was logged meanwhile, the repository refuses and the run
/// screen shows Finish workout again.
Future<void> discardWorkout(
  BuildContext context,
  WidgetRef ref,
  ActiveRun active,
) async {
  final router = GoRouter.of(context);
  if (_stopsForHold(router, ref, active)) return;
  final ok = await showConfirmDialog(
    context: context,
    title: Strings.discardWorkoutTitle,
    message: Strings.discardWorkoutMessage,
    cancelLabel: Strings.cancel,
    confirmLabel: Strings.discard,
    confirmKind: AppButtonKind.dangerConfirm,
  );
  if (!ok) return;
  if (await ref.read(runRepositoryProvider).discard()) {
    router.go(Routes.routines);
  }
}

/// The Finish workout dialog (wireframe 34, ROUT-9'): "keep" is the
/// primary button, "update" the outlined one below it, shown only when
/// something was done (a routine needs an exercise).
class FinishWorkoutDialog extends StatelessWidget {
  const FinishWorkoutDialog({
    super.key,
    required this.message,
    required this.canUpdate,
  });

  final String message;
  final bool canUpdate;

  @override
  Widget build(BuildContext context) {
    return StackedDialog(
      title: Strings.finishWorkoutTitle,
      message: message,
      actions: [
        AppButton.primary(
          label: Strings.finishKeep,
          compact: true,
          onPressed: () => Navigator.of(context).pop(_Finish.keep),
        ),
        if (canUpdate)
          AppButton.secondary(
            label: Strings.finishAndUpdate,
            compact: true,
            onPressed: () => Navigator.of(context).pop(_Finish.update),
          ),
      ],
      textAction: (
        label: Strings.keepTraining,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
