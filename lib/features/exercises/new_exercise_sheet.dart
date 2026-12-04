import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/segmented_tabs.dart';
import 'category_picker.dart';
import 'use_weight_row.dart';
import 'weight_unit_picker.dart';

/// Opens the New exercise sheet (wireframe 4, PRODUCT_SPEC EX-1/EX-2).
/// Resolves to the created exercise, or `null` when cancelled.
///
/// [categoryId] starts selected: the Exercises filter's category (FIX-25,
/// wireframe 58). Callers pass a visible category only, otherwise `null`.
Future<Exercise?> showNewExerciseSheet(
  BuildContext context, {
  String? categoryId,
}) => showAppBottomSheet<Exercise>(
  context: context,
  title: Strings.newExercise,
  // Sprint 2 (wireframe 4): 16 under the handle and the title.
  handleGap: AppSpace.lg,
  titleGap: AppSpace.lg,
  builder: (_) => _NewExerciseBody(categoryId: categoryId),
);

class _NewExerciseBody extends ConsumerStatefulWidget {
  const _NewExerciseBody({this.categoryId});

  final String? categoryId;

  @override
  ConsumerState<_NewExerciseBody> createState() => _NewExerciseBodyState();
}

class _NewExerciseBodyState extends ConsumerState<_NewExerciseBody> {
  final _name = TextEditingController();

  /// Count (TIME-1 (sprint 8)): Reps or Time, fixed once saved. Defaults:
  /// Reps, Use weight on.
  bool _timed = false;
  bool _useWeight = true;

  /// The exercise's own unit, or null to follow Settings (UNIT-10).
  WeightUnit? _unit;
  late String? _categoryId = widget.categoryId;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final created = await ref
          .read(exerciseRepositoryProvider)
          .create(
            name: _name.text,
            // The type is the Count; for reps it also records whether the
            // exercise started with a weight (TIME-2).
            type: _timed
                ? ExerciseType.timed
                : _useWeight
                ? ExerciseType.repsWeight
                : ExerciseType.repsOnly,
            useWeight: _useWeight,
            categoryId: _categoryId,
            // Hidden with the weight: no own unit without one (TIME-3).
            weightUnit: _useWeight ? _unit : null,
          );
      if (mounted) Navigator.of(context).pop(created);
    } catch (e) {
      final message = nameErrorMessage(
        e,
        maxLength: NameRules.exerciseMaxLength,
      );
      if (message == null) rethrow;
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: Strings.fieldName,
          controller: _name,
          placeholder: _timed
              ? Strings.timedNamePlaceholder
              : Strings.exerciseNamePlaceholder,
          sunken: true,
          maxLength: NameRules.exerciseMaxLength,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
        ),
        // TIME-1 (sprint 8), boards 145 and 146: Count, then Use weight.
        const SizedBox(height: AppSpace.lg),
        Text(Strings.fieldCount, style: text.fieldLabel),
        const SizedBox(height: 6),
        SegmentedTabs<bool>(
          track: SegmentedTrack.sunken,
          segments: const [
            (value: false, label: Strings.countReps),
            (value: true, label: Strings.countTime),
          ],
          selected: _timed,
          onChanged: (v) => setState(() => _timed = v),
        ),
        if (_timed) ...[
          const SizedBox(height: 6),
          Text(Strings.countTimeHint, style: text.hint),
        ],
        const SizedBox(height: AppSpace.lg),
        Text(Strings.fieldWeightPlain, style: text.fieldLabel),
        const SizedBox(height: 6),
        UseWeightRow(
          value: _useWeight,
          sunken: true,
          onChanged: (v) => setState(() => _useWeight = v),
        ),
        // Sprint 2 (wireframe 4, UNIT-10); shown with the weight (TIME-3).
        if (_useWeight) ...[
          const SizedBox(height: AppSpace.lg),
          Text(Strings.fieldWeightUnit, style: text.fieldLabel),
          const SizedBox(height: 6),
          WeightUnitPicker(
            track: SegmentedTrack.sunken,
            settingsUnit: ref.watch(currentSettingsProvider).weightUnit,
            selected: _unit,
            onChanged: (u) => setState(() => _unit = u),
          ),
          const SizedBox(height: 6),
          Text(Strings.newExerciseUnitHint, style: text.hint),
        ],
        // Wireframe 4 (sprint 3): the label row starts 4 under the hint.
        const SizedBox(height: AppSpace.xxs),
        CategoryPicker(
          selectedId: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
        ),
        const SizedBox(height: AppSpace.xxl),
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: Strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppButton.primary(
                label: Strings.save,
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
