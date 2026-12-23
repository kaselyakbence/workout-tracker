import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/metrics.dart';

/// The four stat tiles of a workout (HOME-3): exercises, sets, reps and
/// lifted in the Settings unit. Home and the Finished Routine page (RATE-8).
class WorkoutTiles extends ConsumerWidget {
  const WorkoutTiles({super.key, required this.totals});

  final WorkoutTotals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatTile(
          value: numbers.integer(totals.exercises),
          label: Strings.tileExercises(totals.exercises),
        ),
        _StatTile(
          value: numbers.integer(totals.sets),
          label: Strings.tileSets(totals.sets),
        ),
        _StatTile(
          value: numbers.integer(totals.reps),
          label: Strings.tileReps(totals.reps),
        ),
        _StatTile(
          value: numbers.total(totals.volumeKg, unit),
          label: Strings.lifted(unit),
          flex: 13,
          last: true,
        ),
      ],
    );
  }
}

/// A stat tile of Home (wireframe 1): mono 20 accent value over an 11 muted
/// label; `surface`, radius 16, padding 12/10. Tiles are 8 apart; the
/// "lifted" tile is 1.3× as wide.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    this.flex = 10,
    this.last = false,
  });

  final String value;
  final String label;
  final int flex;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Expanded(
      flex: flex,
      child: Padding(
        padding: EdgeInsets.only(right: last ? 0 : AppSpace.xs),
        child: MergeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(AppRadius.statTile),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, maxLines: 1, style: text.statValue),
                ),
                const SizedBox(height: AppSpace.xxs),
                // One line: at 1.3x "exercises" would break mid-word.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(label, maxLines: 1, style: text.caption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
