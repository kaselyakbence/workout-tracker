import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/finish_motion.dart';
import '../../domain/routine_run.dart';
import '../finish_celebration.dart';

/// Finishes the draft [entryId] (LOG-6, DRAFT-6 "Save as finished"). Every
/// way of finishing an exercise goes through here; the header's streak
/// pill follows the finished entries by itself (STREAK-10). It plays the
/// finish celebration (FIX-44): the routine one when this was the last
/// exercise of the run (ANIM-2), else the exercise one (ANIM-1).
Future<void> finishEntry(WidgetRef ref, String entryId) async {
  final entries = ref.read(entryRepositoryProvider);
  final runs = ref.read(runRepositoryProvider);
  final celebration = ref.read(finishCelebrationProvider.notifier);
  final exerciseId = (await entries.byId(entryId))?.entry.exerciseId;
  await entries.finishDraft(entryId);
  final active = await runs.active();
  final last =
      active != null &&
      exerciseId != null &&
      RunRules.finishesRun(active.run, exerciseId, active.done);
  last
      ? celebration.play(FinishKind.routine, routineName: active.routineName)
      : celebration.play(FinishKind.exercise);
}
