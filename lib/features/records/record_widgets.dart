import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/records.dart';
import '../../shared/widgets/app_icon.dart';

/// A record type's full name: the new-record sheet and the details.
String recordKindLabel(RecordKind kind) => switch (kind) {
  RecordKind.heaviest => Strings.recordHeaviestWeight,
  RecordKind.volume => Strings.recordBestVolume,
  RecordKind.oneRepMax => Strings.recordOneRepMax,
  RecordKind.mostReps => Strings.recordMostReps,
  RecordKind.longestHold => Strings.recordLongestHold,
};

/// A record type's short name in the History strip (PR-6).
String recordStripLabel(RecordKind kind) => switch (kind) {
  RecordKind.heaviest => Strings.recordStripHeaviest,
  _ => recordKindLabel(kind),
};

/// A record value in the exercise's unit (PR-11): `62.5 kg × 8`, `500 kg`,
/// `79 kg` (the one-rep max, whole units), `12` (most reps); a timed
/// exercise's `1:05` (longest hold, PR-15) and `10 kg × 0:45` (heaviest).
String recordValueText(
  NumberFormatter numbers,
  RecordKind kind,
  RecordValue v,
  WeightUnit unit,
) => switch (kind) {
  RecordKind.heaviest => switch (v.set.durationSeconds) {
    final d? => numbers.recordWeightHeld(v.value, d, unit),
    null => numbers.recordWeight(v.value, v.set.reps, unit),
  },
  RecordKind.volume => numbers.setVolume(v.set.reps, v.set.weightKg!, unit),
  // An estimate: whole units, as board 109 draws it ("78 kg").
  RecordKind.oneRepMax =>
    '${numbers.integer(UnitConverter.kgToDisplay(v.value, unit).round())} '
        '${Strings.unitLabel(unit)}',
  RecordKind.mostReps => numbers.integer(v.value.round()),
  RecordKind.longestHold => formatHold(v.value.round()),
};

/// The record trophy in the mark colour (PR-14: `primary` in dark palettes,
/// `primaryText` in light ones, which is `primaryText` everywhere since the
/// two are equal in dark).
class RecordTrophy extends StatelessWidget {
  const RecordTrophy({
    super.key,
    this.size = AppSize.recordMarkIcon,
    this.strokeWidth,
  });

  final double size;

  /// The stroke as drawn, when it is not the glyph's own 2.2 (boards 106
  /// and 109 draw it at 2).
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) => AppIcon(
    AppIcons.trophy,
    size: size,
    strokeWidth: strokeWidth,
    color: context.tokens.primaryText,
  );
}

/// The RECORD mark at the end of a set row (PR-6, PR-7, boards 105, 107):
/// a 14 dp trophy and RECORD (11/w700), 4 dp apart, in `primaryText`.
class RecordMark extends StatelessWidget {
  const RecordMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: Strings.recordMarkLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RecordTrophy(),
          const SizedBox(width: AppSpace.xxs),
          Text(
            Strings.recordMark,
            style: context.text.drawerSection.copyWith(
              letterSpacing: 0,
              color: context.tokens.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// The compact Records strip above the History sessions (PR-6, board 105):
/// one column per record type, side by side, split by a divider; each with
/// a trophy and its label (12/w700, muted), the value (mono 16) and the
/// date (11, muted).
class RecordsStrip extends StatelessWidget {
  const RecordsStrip({super.key, required this.columns});

  /// Label, value and date per record type, in order.
  final List<({String label, String value, String date})> columns;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final children = <Widget>[];
    for (final c in columns) {
      if (children.isNotEmpty) {
        children
          ..add(const SizedBox(width: 14))
          ..add(Container(width: AppSize.border, color: t.divider))
          ..add(const SizedBox(width: 14));
      }
      children.add(
        Expanded(
          child: Semantics(
            label: Strings.recordStripLabel(c.label, c.value, c.date),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const RecordTrophy(),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        c.label,
                        style: text.badge.copyWith(color: t.muted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(c.value, style: text.monoBody),
                const SizedBox(height: 2),
                Text(c.date, style: text.caption),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
