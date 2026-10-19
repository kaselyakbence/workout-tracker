import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/confirm_dialog.dart';
import 'cardio_fields_group.dart';

final _activityProvider = FutureProvider.autoDispose
    .family<({Exercise? exercise, List<CardioField> fields}), String>((
      ref,
      id,
    ) async {
      final exercise = await ref.watch(exerciseRepositoryProvider).byId(id);
      final fields = await ref.watch(cardioFieldRepositoryProvider).fields(id);
      return (exercise: exercise, fields: fields);
    });

/// Edit cardio activity (wireframe 30, CARDIO-10, CARDIO-13): name, the
/// locked type, Fields to log, Save changes and Hide activity. No
/// category, unit or rest-time rows. Nothing is written until Save; the
/// field changes are applied with the name (fields are never deleted,
/// turning one off hides it).
class EditCardioScreen extends ConsumerWidget {
  const EditCardioScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(_activityProvider(exerciseId));
    return switch (loaded) {
      AsyncData(value: (exercise: final Exercise x, :final fields)) =>
        _EditCardioForm(exercise: x, fields: fields),
      _ => const AppScaffold(
        title: Strings.titleEditCardio,
        leading: AppBarLeading.close,
        detailTitle: true,
        body: SizedBox.shrink(),
      ),
    };
  }
}

class _EditCardioForm extends ConsumerStatefulWidget {
  const _EditCardioForm({required this.exercise, required this.fields});

  final Exercise exercise;
  final List<CardioField> fields;

  @override
  ConsumerState<_EditCardioForm> createState() => _EditCardioFormState();
}

class _EditCardioFormState extends ConsumerState<_EditCardioForm> {
  late final _name = TextEditingController(text: widget.exercise.name);
  late Set<CardioPreset> _presets = {
    for (final f in widget.fields)
      if (f.preset != null && !f.hidden) f.preset!,
  };
  late List<CustomFieldEdit> _customs = [
    for (final f in widget.fields)
      if (f.isCustom)
        CustomFieldEdit(
          id: f.id,
          name: f.name ?? '',
          unit: f.unit,
          step: f.step ?? 1,
          on: !f.hidden,
        ),
  ];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = widget.exercise.id;
      // Name first: a refused name saves nothing else.
      await ref
          .read(exerciseRepositoryProvider)
          .update(id, name: _name.text, categoryId: null);
      final fields = ref.read(cardioFieldRepositoryProvider);
      for (final op in CardioFieldEdits.changes(
        before: widget.fields,
        presetsOn: _presets,
        customs: _customs,
      )) {
        switch (op) {
          case SetPresetEnabled(:final preset, :final enabled):
            await fields.setPresetEnabled(id, preset, enabled: enabled);
          case AddCustomField(:final name, :final unit, :final step):
            await fields.addCustom(id, name: name, unit: unit, step: step);
          case UpdateCustomField(
            :final fieldId,
            :final name,
            :final unit,
            :final step,
          ):
            await fields.updateCustom(
              fieldId,
              name: name,
              unit: unit,
              step: step,
            );
          case SetFieldHidden(:final fieldId, :final hidden):
            await fields.setHidden(fieldId, hidden: hidden);
        }
      }
      if (mounted) context.pop();
    } catch (e) {
      final message = nameErrorMessage(
        e,
        maxLength: NameRules.exerciseMaxLength,
      );
      if (message == null) rethrow;
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _hide() async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: Strings.hideExerciseTitle(widget.exercise.name),
      message: Strings.hideActivityBody,
      cancelLabel: Strings.cancel,
      confirmLabel: Strings.hide,
    );
    if (!confirmed || !mounted) return;
    await ref
        .read(exerciseRepositoryProvider)
        .setHidden(widget.exercise.id, hidden: true);
    if (mounted) context.go(Routes.cardio);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return AppScaffold(
      title: Strings.titleEditCardio,
      leading: AppBarLeading.close,
      leadingSemanticLabel: Strings.closeWithoutSaving,
      detailTitle: true,
      bottomBar: BottomActionBar(
        children: [
          AppButton.primary(
            label: Strings.saveChanges,
            onPressed: _busy ? null : _save,
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton.secondary(
            label: Strings.hideActivity,
            compact: true,
            onPressed: _busy ? null : _hide,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxl,
        ),
        children: [
          AppTextField(
            label: Strings.fieldName,
            controller: _name,
            maxLength: NameRules.exerciseMaxLength,
            hint: Strings.renameHint,
            error: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          // Wireframe 30 keeps the locked Type row (DECISIONS T8).
          const SizedBox(height: 18),
          Text(Strings.fieldType, style: text.fieldLabel),
          const SizedBox(height: 6),
          Semantics(
            label: Strings.typeLocked,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSize.inputHeight),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: t.surfaceDeep,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: t.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      Strings.typeCardio,
                      style: text.input.copyWith(color: t.muted),
                    ),
                  ),
                  AppIcon(
                    AppIcons.lock,
                    size: AppSize.iconSmall,
                    color: t.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(Strings.typeLockedHint, style: text.hint),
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
          const SizedBox(height: 6),
          Text(Strings.editCardioFieldsHint, style: text.hint),
        ],
      ),
    );
  }
}
