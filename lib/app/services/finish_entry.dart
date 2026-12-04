import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/finish_motion.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../domain/routine_run.dart';
import '../../features/records/record_providers.dart';
import '../finish_celebration.dart';

/// Finishes the draft [entryId] (LOG-6, DRAFT-6 "Save as finished"). Every
/// way of finishing an exercise goes through here; the header's streak
/// pill follows the finished entries by itself (STREAK-10). It plays the
/// finish celebration (FIX-44): the routine one when this was the last
/// exercise of the run (ANIM-2), else the exercise one (ANIM-1). Then it
/// looks for new records (PR-5); their sheet shows when the celebration
/// ends.
Future<void> finishEntry(WidgetRef ref, String entryId) async {
  final entries = ref.read(entryRepositoryProvider);
  final runs = ref.read(runRepositoryProvider);
  final celebration = ref.read(finishCelebrationProvider.notifier);
  final records = ref.read(newRecordsProvider.notifier);
  final detail = await entries.byId(entryId);
  final exerciseId = detail?.entry.exerciseId;
  await entries.finishDraft(entryId);
  final active = await runs.active();
  final last =
      active != null &&
      exerciseId != null &&
      RunRules.finishesRun(active.run, exerciseId, active.done);
  last
      ? celebration.play(FinishKind.routine, routineName: active.routineName)
      : celebration.play(FinishKind.exercise);
  if (detail == null || exerciseId == null) return;
  final exercise = detail.exercise;
  if (RecordRules.kindsFor(exercise).isEmpty) return;
  final found = RecordRules.newAt(
    exercise,
    await entries.finishedForExercise(exerciseId),
    entryId,
  );
  if (found.isNotEmpty) records.offer(detail, found, active?.run.id);
}

/// Finish superset (SSET-7): finishes the member drafts [entryIds] at once,
/// each as a normal finished exercise, in one transaction that gives them
/// one superset key (SSET-8). The celebration plays once (the routine one
/// when this ended the run, ANIM-2) and one records sheet offers the new
/// records of every member (PR-5).
Future<void> finishSuperset(WidgetRef ref, List<String> entryIds) async {
  if (entryIds.isEmpty) return;
  final entries = ref.read(entryRepositoryProvider);
  final runs = ref.read(runRepositoryProvider);
  final celebration = ref.read(finishCelebrationProvider.notifier);
  final records = ref.read(newRecordsProvider.notifier);
  final details = [for (final id in entryIds) ?await entries.byId(id)];
  await entries.finishSupersetDrafts(entryIds);
  final active = await runs.active();
  final last =
      active != null &&
      details.any(
        (d) =>
            RunRules.finishesRun(active.run, d.entry.exerciseId, active.done),
      );
  last
      ? celebration.play(FinishKind.routine, routineName: active.routineName)
      : celebration.play(FinishKind.exercise);
  final found = <(EntryDetail, List<PersonalRecord>)>[];
  for (final d in details) {
    if (RecordRules.kindsFor(d.exercise).isEmpty) continue;
    final news = RecordRules.newAt(
      d.exercise,
      await entries.finishedForExercise(d.entry.exerciseId),
      d.entry.id,
    );
    if (news.isNotEmpty) found.add((d, news));
  }
  if (found.isNotEmpty) records.offerAll(found, active?.run.id);
}
