import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/providers.dart';
import '../../domain/hints.dart';

/// The backup card due now (BKP-2, BKP-3, BKP-5), or null (also while
/// loading). "Now" is read again on each return from the background.
final backupReminderProvider = Provider.autoDispose<BackupReminder?>((ref) {
  final state = ref.watch(tutorialStateProvider).value;
  final finished = ref.watch(finishedInstantsProvider).value;
  if (state == null || finished == null) return null;
  ref.watch(resumeCountProvider);
  return BackupReminderRules.due(
    state,
    finishedCount: finished.length,
    nowMillis: ref.watch(clockProvider).now().millisecondsSinceEpoch,
  );
});

/// The last completed export and its age (BKP-6, BKP-7); `null` inside
/// the data when the user never exported.
final lastExportProvider =
    Provider.autoDispose<AsyncValue<({int millis, ExportAge age})?>>((ref) {
      ref.watch(resumeCountProvider);
      final now = ref.watch(clockProvider).now().millisecondsSinceEpoch;
      return ref.watch(tutorialStateProvider).whenData((s) {
        final at = s.lastExportAt;
        return at == null ? null : (millis: at, age: ExportAge.of(at, now));
      });
    });
