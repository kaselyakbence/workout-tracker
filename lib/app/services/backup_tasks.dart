import '../../domain/backup/backup_codec.dart';
import '../../domain/backup/import_plan.dart';

// Work for `backgroundRunnerProvider` (another isolate). Each task is built
// in a top-level, synchronous function, so its closure captures only these
// arguments. A closure written inside a widget method or next to a `ref`
// also captures `this` or `ref`, which can't be sent to another isolate
// ("object is unsendable"): that froze Import and broke Export in release
// builds. Pass plain data only.

/// Encodes a backup file (Export).
String Function() encodeBackupTask(
  BackupData data, {
  required int createdAtOffsetMinutes,
  required String appName,
  required String appVersion,
}) =>
    () => BackupCodec.encode(
      data,
      createdAtOffsetMinutes: createdAtOffsetMinutes,
      appName: appName,
      appVersion: appVersion,
    );

/// Parses, validates and plans an import (the preview step).
ImportPlan Function() planImportTask(String source, ExistingData existing) =>
    () => ImportPlanner.plan(BackupCodec.decode(source), existing);
