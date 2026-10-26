import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/presets.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/count_table.dart';

/// The Load presets preview (wireframe 64, PRE-11). Resolves to `true` on
/// Load; Back (or a tap outside) returns to the picker.
Future<bool> showPresetPreview(BuildContext context, PresetPlan plan) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => PresetPreviewDialog(plan: plan),
    ) ??
    false;

class PresetPreviewDialog extends ConsumerWidget {
  const PresetPreviewDialog({super.key, required this.plan});

  final PresetPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final numbers = ref.watch(numberFormatterProvider);
    final rows = [
      (Strings.previewExercises, plan.exercises.length),
      (Strings.previewCardioActivities, plan.activities.length),
      (Strings.previewRoutines, plan.routines.length),
      (Strings.previewCategories, plan.categories.length),
      (Strings.previewSkipped, plan.skipped),
    ];
    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.xl + AppSize.border),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                Strings.loadPresets,
                style: text.detailTitle.copyWith(letterSpacing: 0),
              ),
            ),
            const SizedBox(height: 14),
            Text(Strings.presetPreviewIntro, style: text.secondary),
            const SizedBox(height: AppSpace.md),
            CountTable(
              rows: [for (final (l, n) in rows) (l, numbers.integer(n))],
            ),
            const SizedBox(height: AppSpace.md),
            Text(Strings.presetPreviewNote, style: text.footnote),
            const SizedBox(height: AppSpace.lg),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: Strings.back,
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: AppButton.primary(
                    label: Strings.load,
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
