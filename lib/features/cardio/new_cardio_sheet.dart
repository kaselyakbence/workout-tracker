import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import 'cardio_fields_group.dart';

/// Opens New cardio activity (wireframe 47, CARDIO-2, CARDIO-10): a name
/// and the fields to log; no category (CARDIO-1). Resolves to the created
/// activity, or `null` when cancelled.
Future<Exercise?> showNewCardioSheet(BuildContext context) =>
    showAppBottomSheet<Exercise>(
      context: context,
      title: Strings.newCardioActivity,
      handleGap: AppSpace.lg,
      titleGap: AppSpace.lg,
      builder: (_) => const _NewCardioBody(),
    );

class _NewCardioBody extends ConsumerStatefulWidget {
  const _NewCardioBody();

  @override
  ConsumerState<_NewCardioBody> createState() => _NewCardioBodyState();
}

class _NewCardioBodyState extends ConsumerState<_NewCardioBody> {
  final _name = TextEditingController();
  Set<CardioPreset> _presets = const {};
  List<CustomFieldEdit> _customs = const [];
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
            type: ExerciseType.cardio,
            cardioFields: CardioFieldEdits.specs(
              presetsOn: _presets,
              customs: _customs,
            ),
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
          placeholder: Strings.cardioNamePlaceholder,
          sunken: true,
          maxLength: NameRules.exerciseMaxLength,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 18),
        Text(Strings.fieldsToLog, style: text.fieldLabel),
        const SizedBox(height: 6),
        CardioFieldsGroup(
          presetsOn: _presets,
          customs: _customs,
          onChanged: (change) => setState(() {
            final (presets, customs) = change(_presets, _customs);
            _presets = presets;
            _customs = customs;
          }),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(Strings.newCardioFieldsHint, style: text.fieldNote),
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
