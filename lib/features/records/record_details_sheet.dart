import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';
import 'record_providers.dart';
import 'record_widgets.dart';

/// Opens the details sheet of [exercise]'s records (PR-9, board 109) on the
/// navigator of [context]. It has no buttons: each row opens the History
/// tab at the session that set the record; the sheet closes by swiping
/// down, tapping outside or Back.
Future<void> showRecordDetails(BuildContext context, Exercise exercise) {
  return showAppBottomSheet<void>(
    context: context,
    title: null,
    semanticLabel: Strings.recordsSheetLabel(exercise.name),
    topGap: 10,
    handleGap: 14,
    bottomGap: 8,
    builder: (_) => RecordDetailsSheet(exercise: exercise),
  );
}

/// The sheet's content: the trophy disc, the name and "Personal records",
/// then one row per record type, read live (PR-2).
class RecordDetailsSheet extends ConsumerWidget {
  const RecordDetailsSheet({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final unit = exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final records =
        ref.watch(exerciseRecordsProvider(exercise.id)).value ??
        ExerciseRecords.empty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: AppSize.recordDetailsDisc,
                height: AppSize.recordDetailsDisc,
                decoration: BoxDecoration(
                  color: t.tint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const RecordTrophy(size: 24, strokeWidth: 2),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: text.dialogTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(Strings.personalRecords, style: text.secondary),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        for (final kind in records.kinds)
          _DetailRow(
            label: recordKindLabel(kind),
            value: recordValueText(numbers, kind, records[kind]!.best, unit),
            was: recordValueText(numbers, kind, records[kind]!.was, unit),
            date: dates.mediumDate(
              records[kind]!.best.set.performedAt.localDate,
            ),
            note: kind == RecordKind.oneRepMax ? Strings.oneRepMaxNote : null,
            onTap: () {
              final router = GoRouter.of(context);
              final holder = records[kind]!.best.set;
              Navigator.of(context).pop();
              router.push(
                Routes.exerciseRecord(
                  exercise.id,
                  holder.entryId,
                  holder.setId,
                ),
              );
            },
          ),
      ],
    );
  }
}

/// One record (board 109): the type (13, muted) and its date (12, muted)
/// on one line, the value (mono 18) and "was ..." (12, muted) on the next,
/// the one-rep max's note under them; a chevron; 11 dp above and below and
/// a divider on top. The whole row is the link.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.was,
    required this.date,
    required this.note,
    required this.onTap,
  });

  final String label;
  final String value;
  final String was;
  final String date;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final note = this.note;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: Strings.recordDetailLabel(label, value, date, was),
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(label, style: text.secondary)),
                          const SizedBox(width: AppSpace.xs),
                          Text(date, style: text.hint),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(child: Text(value, style: text.monoValue)),
                          const SizedBox(width: AppSpace.xs),
                          Text(Strings.recordWasValue(was), style: text.hint),
                        ],
                      ),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, right: 30),
                          child: Text(
                            note,
                            style: text.hint.copyWith(height: 1.4),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  strokeWidth: 2,
                  color: t.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
