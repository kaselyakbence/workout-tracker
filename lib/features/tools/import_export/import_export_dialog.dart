import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/services/backup_files.dart';
import '../../../app/services/backup_tasks.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/app_info.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../data/providers.dart';
import '../../../domain/backup/backup_codec.dart';
import '../../../domain/backup/import_plan.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/count_table.dart';
import '../../../shared/widgets/icon_square_button.dart';
import '../../hints/hint_providers.dart';

/// The backup file text for "Export backup" (IO-2): everything but drafts,
/// with the current settings.
Future<({String name, String text})> buildBackup(WidgetRef ref) async {
  final now = zonedNow(ref);
  final settings = await ref.read(settingsRepositoryProvider).load();
  final data = await ref
      .read(backupRepositoryProvider)
      .exportData(settings: settings, exportedAt: now);
  final offset = now.offsetMinutes;
  final text = await ref.read(backgroundRunnerProvider)(
    encodeBackupTask(
      data,
      createdAtOffsetMinutes: offset,
      appName: Strings.appName,
      appVersion: AppInfo.version,
    ),
  );
  return (name: BackupCodec.fileName(now), text: text);
}

/// The Import / Export modal (wireframe 24, IO-1..7): Export, or Import
/// via a preview that changes nothing until confirmed.
class ImportExportDialog extends ConsumerStatefulWidget {
  const ImportExportDialog({super.key, this.initialPlan});

  /// Opens straight on the preview (screenshots, tests).
  final ImportPlan? initialPlan;

  @override
  ConsumerState<ImportExportDialog> createState() => _ImportExportDialogState();
}

class _ImportExportDialogState extends ConsumerState<ImportExportDialog> {
  late ImportPlan? _plan = widget.initialPlan;
  String? _error;
  List<String> _problems = const [];
  bool _busy = false;

  void _fail(String message, [List<String> problems = const []]) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _plan = null;
      _error = message;
      _problems = problems;
    });
  }

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final files = ref.read(backupFilesProvider);
    final install = ref.read(installStateRepositoryProvider);
    try {
      final backup = await buildBackup(ref);
      // BKP-5: only a completed export resets the reminder.
      final exportedAt = zonedNow(ref).utcMillis;
      bool saved;
      try {
        saved = await files.save(backup.name, backup.text);
      } on Object {
        // No "save as" available: fall back to the share sheet (IO-2).
        if (await files.share(backup.name, backup.text)) {
          await install.setLastExportAt(exportedAt);
        }
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (saved) await install.setLastExportAt(exportedAt);
      if (!mounted) return;
      setState(() => _busy = false);
      if (saved) {
        navigator.pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(Strings.backupSaved)));
      }
    } on Object {
      _fail(Strings.exportFailed);
    }
  }

  Future<void> _choose() async {
    setState(() {
      _error = null;
      _problems = const [];
    });
    final String? text;
    try {
      text = await ref.read(backupFilesProvider).pick();
    } on BackupFileTooLargeException {
      _fail(Strings.backupTooLarge);
      return;
    }
    if (text == null || !mounted) return;
    final source = text;
    setState(() => _busy = true);
    final run = ref.read(backgroundRunnerProvider);
    try {
      final existing = await ref.read(backupRepositoryProvider).existing();
      // Large files: parse, validate and plan off the UI thread.
      final plan = await run(planImportTask(source, existing));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _plan = plan;
      });
    } on NotABackupException {
      _fail(Strings.notABackup);
    } on NewerBackupException {
      _fail(Strings.newerBackup);
    } on InvalidBackupException catch (e) {
      _fail(Strings.invalidBackup, e.problems.take(3).toList());
    } on Object {
      // Never leave the dialog stuck in its busy state.
      _fail(Strings.importFailed);
    }
  }

  Future<void> _import() async {
    final plan = _plan!;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(backupRepositoryProvider).apply(plan);
    } on Object {
      _fail(Strings.importFailed);
      return;
    }
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(Strings.importDone(plan.newItems, plan.skippedItems)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final text = context.text;
    return Dialog(
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.xl + AppSize.border),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  // Room for the close button (44 − its −8 margin).
                  padding: const EdgeInsets.only(right: AppSize.iconButton - 8),
                  child: Semantics(
                    header: true,
                    child: Text(
                      plan == null
                          ? Strings.importExport
                          : Strings.importBackupTitle,
                      style: text.detailTitle.copyWith(letterSpacing: 0),
                    ),
                  ),
                ),
                if (plan == null)
                  ..._idle(context)
                else
                  ..._preview(context, plan),
              ],
            ),
          ),
          Positioned(
            // Centred on the 30 dp title line, 8 dp into the padding.
            top: AppSize.border + AppSpace.xl + 15 - AppSize.iconButton / 2,
            right: AppSize.border + AppSpace.xl - 8,
            child: IconSquareButton(
              icon: AppIcons.close,
              iconSize: 20,
              semanticLabel: Strings.a11yClose,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _idle(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return [
      const SizedBox(height: AppSpace.lg),
      Text(Strings.exportLabel, style: text.sectionLabel),
      const SizedBox(height: 6),
      Text(Strings.exportBody, style: text.paragraph),
      const SizedBox(height: AppSpace.md),
      const _LastExportedRow(),
      const SizedBox(height: AppSpace.sm),
      AppButton.primary(
        label: Strings.exportBackup,
        compact: true,
        onPressed: _busy ? null : _export,
      ),
      const SizedBox(height: 22),
      Divider(
        height: AppSize.border,
        thickness: AppSize.border,
        color: t.border,
      ),
      const SizedBox(height: AppSpace.xl),
      Text(Strings.importLabel, style: text.sectionLabel),
      const SizedBox(height: 6),
      Text(Strings.importBody, style: text.paragraph),
      const SizedBox(height: AppSpace.md),
      AppButton.secondary(
        label: Strings.chooseFile,
        compact: true,
        onPressed: _busy ? null : _choose,
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSpace.md),
        Semantics(
          liveRegion: true,
          child: Text(
            [_error!, ..._problems].join('\n'),
            style: text.fieldNote.copyWith(color: t.dangerText),
          ),
        ),
      ],
    ];
  }

  List<Widget> _preview(BuildContext context, ImportPlan plan) {
    final text = context.text;
    final numbers = ref.watch(numberFormatterProvider);
    String value(ImportCount c) => Strings.previewCount(
      numbers.integer(c.fresh),
      numbers.integer(c.total),
      all: c.fresh == c.total,
    );
    final rows = [
      (Strings.previewExercises, plan.exerciseCount),
      (Strings.previewCategories, plan.categoryCount),
      (Strings.previewEntries, plan.entryCount),
      (Strings.previewSets, plan.setCount),
      // Newer collections (EXPORT_FORMAT v3 step 4) show only when the file
      // has any, so a sprint 1 backup previews exactly as wireframe 24.
      if (plan.cardioCount.total > 0)
        (Strings.previewCardioSessions, plan.cardioCount),
      (Strings.previewMeasurements, plan.measurementCount),
      if (plan.routineCount.total > 0)
        (Strings.previewRoutines, plan.routineCount),
      if (plan.completionCount.total > 0)
        (Strings.previewCompletions, plan.completionCount),
    ];
    return [
      const SizedBox(height: 14),
      Text(Strings.previewIntro, style: text.secondary),
      const SizedBox(height: AppSpace.md),
      CountTable(rows: [for (final (l, c) in rows) (l, value(c))]),
      const SizedBox(height: AppSpace.md),
      Text(Strings.previewNote, style: text.footnote),
      if (plan.renamed.isNotEmpty) ...[
        const SizedBox(height: AppSpace.xs),
        Text(
          Strings.previewRenamed([for (final r in plan.renamed) r.to]),
          style: text.footnote,
        ),
      ],
      const SizedBox(height: AppSpace.lg),
      Row(
        children: [
          Expanded(
            child: AppButton.secondary(
              label: Strings.back,
              compact: true,
              onPressed: _busy ? null : () => setState(() => _plan = null),
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: AppButton.primary(
              label: Strings.import,
              compact: true,
              onPressed: _busy ? null : _import,
            ),
          ),
        ],
      ),
    ];
  }
}

/// "Last exported" under the Export text (BKP-7): the date in the app's
/// format and the age, or "Never". The date is read in the phone's current
/// offset (only the instant is stored).
class _LastExportedRow extends ConsumerWidget {
  const _LastExportedRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final last = ref.watch(lastExportProvider);
    final dates = ref.watch(dateFormatterProvider);
    final offset = zonedNow(ref).offsetMinutes;
    final value = switch (last) {
      AsyncData(value: final l?) => Strings.lastExportedValue(
        dates.mediumDate(ZonedInstant(l.millis, offset).localDate),
        l.age,
      ),
      AsyncData() => Strings.neverExportedValue,
      _ => '',
    };
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: t.bg,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Text(Strings.lastExported, style: text.secondary),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: text.secondary.copyWith(color: t.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
