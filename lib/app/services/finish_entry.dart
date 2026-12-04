import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/finish_motion.dart';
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
