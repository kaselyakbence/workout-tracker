import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/motion.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';
import 'record_details_sheet.dart';
import 'record_providers.dart';
import 'record_widgets.dart';

/// Opens the new-record sheet (PR-5, board 104) on the navigator of
/// [context]. It has no buttons: it closes by swiping down, tapping outside
/// or Back. It slides up in 300 ms; with reduced motion it fades in
/// instead (ANIM-11).
Future<void> showNewRecordSheet(BuildContext context, NewRecords records) {
  final reduced = reducedMotion(context);
  return showAppBottomSheet<void>(
    context: context,
    title: null,
    semanticLabel: Strings.newRecord,
    topGap: 10,
    handleGap: 16,
    bottomGap: 12,
    animationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : AppMotion.recordSheet,
      curve: AppMotion.enter.curve,
    ),
    builder: (_) => NewRecordSheet(records: records, reduced: reduced),
  );
}

/// The sheet's content: the trophy in its ring, "New record", the exercise
/// and date, and one row per new record with the value it beat.
class NewRecordSheet extends ConsumerWidget {
  const NewRecordSheet({
    super.key,
    required this.records,
    required this.reduced,
  });

  final NewRecords records;
  final bool reduced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final settings = ref.watch(currentSettingsProvider);
    // SSET-7: a superset's records in one sheet, each exercise under its
    // name (not wireframed).
    final parts = <NewRecordsPart>[
      (exercise: records.exercise, records: records.records),
      ...records.more,
    ];
    final several = parts.length > 1;
    Widget rowOf(Exercise exercise, PersonalRecord r) {
      final unit = exercise.effectiveWeightUnit(settings);
      return _RecordRow(
        label: recordKindLabel(r.kind),
        value: recordValueText(numbers, r.kind, r.best, unit),
        was: recordValueText(numbers, r.kind, r.was, unit),
        // PR-5: a row opens the details sheet (PR-9) in this sheet's
        // place, on the same navigator (above the banner).
        onTap: () {
          final navigator = Navigator.of(context);
          navigator.pop();
          showRecordDetails(navigator.context, exercise);
        },
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: _PoppingTrophy(reduced: reduced)),
        const SizedBox(height: 18),
        Text(
          Strings.newRecord,
          style: text.sheetTitleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.xxs),
        Text(
          Strings.recordSubtitle(
            several ? Strings.supersetLabel : records.exercise.name,
            dates.entryDate(records.performedAt.localDate),
          ),
          style: text.inlineMuted,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        for (final part in parts) ...[
          if (several)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpace.sm,
                bottom: AppSpace.xs,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  part.exercise.name.toUpperCase(),
                  style: text.sectionLabel,
                ),
              ),
            ),
          for (final r in part.records) rowOf(part.exercise, r),
        ],
      ],
    );
    if (!reduced) return content;
    // ANIM-11: reduced motion is a simple fade.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.recordSheet,
      builder: (_, v, child) => Opacity(opacity: v, child: child),
      child: content,
    );
  }
}

/// The 68 dp trophy disc in `primary` with a 4 dp gap and a 2 dp ring in
/// the mark colour; it pops from 1.15 to 1 (ANIM-11), not with reduced
/// motion.
class _PoppingTrophy extends StatelessWidget {
  const _PoppingTrophy({required this.reduced});

  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final disc = Container(
      width: AppSize.recordDisc,
      height: AppSize.recordDisc,
      decoration: BoxDecoration(
        color: t.primary,
        shape: BoxShape.circle,
        // Painted in order: the ring first, the gap on top of it.
        boxShadow: [
          BoxShadow(
            color: t.primaryText,
            spreadRadius: AppSize.perfectRingGap + AppSize.perfectRing,
          ),
          BoxShadow(color: t.surface, spreadRadius: AppSize.perfectRingGap),
        ],
      ),
      alignment: Alignment.center,
      child: AppIcon(
        AppIcons.trophy,
        size: AppSize.recordGlyph,
        color: t.onPrimary,
      ),
    );
    final semantic = ExcludeSemantics(child: disc);
    if (reduced) return semantic;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('recordTrophyPop'),
      tween: Tween(begin: AppMotion.recordPopScale, end: 1),
      duration: AppMotion.recordPop,
      curve: AppMotion.enter.curve,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: semantic,
    );
  }
}

/// One new record (board 104): the type (13, muted) over the value (mono
/// 17), "was" and the old value right-aligned (12, muted), a chevron;
/// 64 dp tall with a divider above. The whole row is the link.
class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.label,
    required this.value,
    required this.was,
    required this.onTap,
  });

  final String label;
  final String value;
  final String was;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: Strings.recordRowLabel(label, value, was),
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSize.recordRow + AppSize.border,
            ),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: text.secondary),
                      const SizedBox(height: 2),
                      Text(value, style: text.monoInput),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(
                  '${Strings.recordWas}\n$was',
                  style: text.hint,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(width: AppSpace.md),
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
