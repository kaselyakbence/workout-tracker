import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/models/models.dart';
import '../../features/records/record_providers.dart';
import '../../features/records/record_widgets.dart';
import 'cardio_rows.dart';
import 'set_row.dart';

/// One finished entry with its sets stacked, name and time above (wireframe
/// 1): Home, the rating page (RATE-2) and the Finished Routine page, where
/// [onTap] opens the exercise's History (RATE-11).
class FinishedEntryCard extends ConsumerWidget {
  const FinishedEntryCard({super.key, required this.entry, this.onTap});

  final EntryDetail entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    // UNIT-11: each card in its exercise's unit (the tiles use Settings).
    final unit = entry.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final sets = entry.setData;
    final records = entry.cardio != null
        ? const <String>{}
        : ref
                  .watch(exerciseRecordsProvider(entry.exercise.id))
                  .value
                  ?.holderSetIds ??
              const <String>{};
    const padding = EdgeInsets.fromLTRB(16, 14, 16, 8);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(entry.exercise.name, style: text.entryTitle)),
            const SizedBox(width: AppSpace.xs),
            Text(
              dates.time(
                entry.entry.performedAt,
                force24h: MediaQuery.alwaysUse24HourFormatOf(context),
              ),
              style: text.monoSmall,
            ),
          ],
        ),
        const SizedBox(height: 6),
        // CARDIO-11: a cardio session shows its label/value rows.
        if (entry.cardio case final cardio?)
          CardioSessionRows(
            data: cardio,
            fields: entry.cardioFields,
            withEmpty: false,
            minHeight: 32,
          )
        else
          for (var i = 0; i < sets.length; i++)
            StackedSetRow(
              number: i + 1,
              text: numbers.set(
                sets[i],
                unit,
                useWeight: entry.exercise.useWeight,
              ),
              // PR-7: the same RECORD mark as History.
              trailing: records.contains(entry.sets[i].id)
                  ? const RecordMark()
                  : null,
            ),
      ],
    );
    return MergeSemantics(
      child: Container(
        padding: onTap == null ? padding : null,
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: t.border),
        ),
        child: onTap == null
            ? content
            : Material(
                type: MaterialType.transparency,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: Padding(padding: padding, child: content),
                  ),
                ),
              ),
      ),
    );
  }
}
