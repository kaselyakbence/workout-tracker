import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/home_summary.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/cardio_rows.dart';
import '../../shared/widgets/set_row.dart';

/// What the user chose in the Unfinished sheet (DRAFT-6).
enum UnfinishedAction { resume, saveAsFinished, discard }

/// Opens the Unfinished exercise sheet (wireframe 14) for [banner]'s draft.
Future<UnfinishedAction?> showUnfinishedSheet(
  BuildContext context,
  DraftBanner banner,
) => showAppBottomSheet<UnfinishedAction>(
  context: context,
  eyebrow: banner.draft.cardio == null
      ? Strings.unfinishedExercise
      : Strings.unfinishedCardio,
  largeTitle: true,
  // CARDIO-7: `{activity} · {duration}` for a cardio draft.
  title: switch (banner.draft.cardio) {
    null => banner.draft.exercise.name,
    final c => Strings.cardioDraftTitle(
      banner.draft.exercise.name,
      CardioDuration.format(c.durationSeconds),
    ),
  },
  titleGap: AppSpace.xxs,
  builder: (_) => _UnfinishedBody(banner: banner),
);

class _UnfinishedBody extends ConsumerWidget {
  const _UnfinishedBody({required this.banner});

  final DraftBanner banner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final numbers = ref.watch(numberFormatterProvider);
    final unit = banner.draft.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final days = ref.watch(currentSettingsProvider).draftRetentionDays;
    final at = banner.draft.entry.performedAt;
    final goesOn = LocalDate.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(banner.expiresAtMillis),
    );
    final sets = banner.draft.setData;
    void pop(UnfinishedAction a) => Navigator.of(context).pop(a);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Strings.startedAt(
            dates.weekdayDayMonth(at.localDate),
            dates.time(
              at,
              force24h: MediaQuery.alwaysUse24HourFormatOf(context),
            ),
          ),
          style: text.secondary,
        ),
        const SizedBox(height: 14),
        if (banner.draft.cardio case final cardio?)
          // The values as label/value rows; the duration is in the title.
          CardioSessionRows(
            data: cardio,
            fields: banner.draft.cardioFields,
            withEmpty: false,
            withDuration: false,
            minHeight: 40,
          )
        else
          for (var i = 0; i < sets.length; i++)
            StackedSetRow(
              number: i + 1,
              text: numbers.set(
                sets[i],
                unit,
                useWeight: banner.draft.exercise.useWeight,
              ),
              minHeight: 40,
            ),
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            color: t.bg,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: t.border),
          ),
          child: Text(
            Strings.draftNote(days, dates.weekdayDayMonth(goesOn)),
            style: text.smallNote,
          ),
        ),
        const SizedBox(height: 18),
        AppButton.primary(
          label: Strings.resume,
          onPressed: () => pop(UnfinishedAction.resume),
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: Strings.saveAsFinished,
                compact: true,
                onPressed: () => pop(UnfinishedAction.saveAsFinished),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppButton(
                kind: AppButtonKind.danger,
                label: Strings.discard,
                compact: true,
                onPressed: () => pop(UnfinishedAction.discard),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
