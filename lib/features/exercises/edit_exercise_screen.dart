import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/typed_time.dart';
import '../../domain/validation/names.dart';
import '../../shared/discard_changes.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/inline_stepper.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../cardio/edit_cardio_screen.dart';
import 'category_picker.dart';
import 'use_weight_row.dart';
import 'weight_unit_picker.dart';

final _exerciseProvider = FutureProvider.autoDispose.family<Exercise?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).byId(id),
);

/// Edit exercise (wireframe 26, PRODUCT_SPEC EX-3..EX-5): rename,
/// re-categorise, hide with confirmation. Since sprint 8 (boards 147 to
/// 150) the Count is shown locked and Use weight can be switched (TIME-1,
/// TIME-3).
class EditExerciseScreen extends ConsumerWidget {
  const EditExerciseScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(_exerciseProvider(exerciseId));
    return switch (exercise) {
      // A cardio activity has its own edit screen (CARDIO-10).
      AsyncData(value: Exercise(type: ExerciseType.cardio)) => EditCardioScreen(
        exerciseId: exerciseId,
      ),
      AsyncData(value: final Exercise x) => _EditExerciseForm(exercise: x),
      _ => const AppScaffold(
        title: Strings.titleEditExercise,
        leading: AppBarLeading.close,
        detailTitle: true,
        body: SizedBox.shrink(),
      ),
    };
  }
}

class _EditExerciseForm extends ConsumerStatefulWidget {
  const _EditExerciseForm({required this.exercise});

  final Exercise exercise;

  @override
  ConsumerState<_EditExerciseForm> createState() => _EditExerciseFormState();
}

class _EditExerciseFormState extends ConsumerState<_EditExerciseForm> {
  late final _name = TextEditingController(text: widget.exercise.name);
  late String? _categoryId = widget.exercise.categoryId;

  /// Own weight unit and rest time (UNIT-10, EX-14), saved with the rest
  /// of the form; `null` follows Settings.
  late WeightUnit? _unit = widget.exercise.weightUnit;
  late int? _rest = widget.exercise.restSeconds;

  /// Use weight (TIME-1, TIME-3 (sprint 8)), saved with the form.
  late bool _useWeight = widget.exercise.useWeight;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// DISC-1: whether closing would lose something.
  bool get _hasChanges {
    final x = widget.exercise;
    return NameRules.normalize(_name.text) != x.name ||
        _categoryId != x.categoryId ||
        (x.type.isStrength &&
            (_unit != x.weightUnit ||
                _rest != x.restSeconds ||
                _useWeight != x.useWeight));
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(exerciseRepositoryProvider);
      final id = widget.exercise.id;
      // Name first: a refused name saves nothing else.
      await repo.update(id, name: _name.text, categoryId: _categoryId);
      if (widget.exercise.type.isStrength) {
        await repo.setWeightUnit(id, _unit);
        await repo.setRestSeconds(id, _rest);
        if (_useWeight != widget.exercise.useWeight) {
          await repo.setUseWeight(id, useWeight: _useWeight);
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
      message: Strings.hideExerciseBody,
      cancelLabel: Strings.cancel,
      confirmLabel: Strings.hide,
    );
    if (!confirmed || !mounted) return;
    await ref
        .read(exerciseRepositoryProvider)
        .setHidden(widget.exercise.id, hidden: true);
    if (mounted) context.go(Routes.exercises);
  }

  /// The Use weight hint (boards 147 to 149): on as saved; just turned on
  /// (earlier sets count as 0); off.
  String _useWeightHint(WeightUnit unit) {
    if (!_useWeight) return Strings.useWeightOffHint(unit);
    return widget.exercise.useWeight
        ? Strings.useWeightOnHint
        : Strings.useWeightJustOnHint(unit);
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    // The unit the 0 of the hints reads in: the one the form shows.
    final unitShown = _unit ?? ref.watch(currentSettingsProvider).weightUnit;
    return DiscardChangesGuard(
      hasChanges: () => _hasChanges,
      message: Strings.discardExerciseChangesBody,
      child: AppScaffold(
        title: Strings.titleEditExercise,
        leading: AppBarLeading.close,
        leadingSemanticLabel: Strings.closeWithoutSaving,
        onLeadingPressed: () => DiscardChangesGuard.close(context),
        detailTitle: true,
        bottomBar: BottomActionBar(
          children: [
            AppButton.primary(
              label: Strings.saveChanges,
              onPressed: _busy ? null : _save,
            ),
            const SizedBox(height: AppSpace.sm),
            AppButton.secondary(
              label: Strings.hideExercise,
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
            // TIME-1 (sprint 8), boards 147 to 150: the Count, locked.
            const SizedBox(height: 18),
            Text(Strings.fieldCount, style: text.fieldLabel),
            const SizedBox(height: 6),
            LockedCountField(
              label: widget.exercise.isTimed
                  ? Strings.countTime
                  : Strings.countReps,
            ),
            const SizedBox(height: 6),
            Text(Strings.countLockedHint, style: text.hint),
            if (widget.exercise.type.isStrength) ...[
              // TIME-3: Use weight, with the hint for its state.
              const SizedBox(height: 18),
              Text(Strings.fieldWeightPlain, style: text.fieldLabel),
              const SizedBox(height: 6),
              UseWeightRow(
                value: _useWeight,
                onChanged: (v) => setState(() => _useWeight = v),
              ),
              const SizedBox(height: 6),
              Text(_useWeightHint(unitShown), style: text.hint),
              // Sprint 2 (wireframe 26): UNIT-10 and EX-14; the unit only
              // with the weight (TIME-3).
              if (_useWeight) ...[
                const SizedBox(height: 18),
                Text(Strings.fieldWeightUnit, style: text.fieldLabel),
                const SizedBox(height: 6),
                WeightUnitPicker(
                  track: SegmentedTrack.field,
                  settingsUnit: ref.watch(currentSettingsProvider).weightUnit,
                  selected: _unit,
                  onChanged: (u) => setState(() => _unit = u),
                ),
                const SizedBox(height: 6),
                Text(Strings.editExerciseUnitHint, style: text.hint),
              ],
              const SizedBox(height: 18),
              Text(Strings.fieldRestTime, style: text.fieldLabel),
              const SizedBox(height: 6),
              _RestTimeCard(
                own: _rest,
                settingsSeconds: ref.watch(currentSettingsProvider).restSeconds,
                onChanged: (s) => setState(() => _rest = s),
              ),
            ],
            // Wireframe 26 (sprint 3): the label row starts 14 below.
            const SizedBox(height: 14),
            CategoryPicker(
              selectedId: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Rest time block (wireframe 26, EX-14): "Default" or "This
/// exercise", minus/plus in 15 s steps from the shown value, and "Use
/// default rest time" while the exercise has its own value.
class _RestTimeCard extends StatelessWidget {
  const _RestTimeCard({
    required this.own,
    required this.settingsSeconds,
    required this.onChanged,
  });

  /// The exercise's own rest time, or `null` for the Settings default.
  final int? own;
  final int settingsSeconds;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final shown = own ?? settingsSeconds;
    return Container(
      // A decorated Container insets its border itself (border-box).
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  own == null ? Strings.restDefault : Strings.restThisExercise,
                  style: text.inlineMuted,
                ),
              ),
              InlineStepper(
                value: formatMinutesSeconds(shown),
                valueWidth: 64,
                valueStyle: text.monoValue,
                decreaseLabel: Strings.decreaseRestTime,
                increaseLabel: Strings.increaseRestTime,
                onDecrease: shown <= RestTimerLimits.minSeconds
                    ? null
                    : () => onChanged(RestTimerLimits.adjust(shown, -1)),
                onIncrease: shown >= RestTimerLimits.maxSeconds
                    ? null
                    : () => onChanged(RestTimerLimits.adjust(shown, 1)),
                // POP-4 (board 154): the value opens the typed-time pop-up.
                valueTapLabel: Strings.restTimeTap(formatMinutesSeconds(shown)),
                onValueTap: () async {
                  final seconds = await showTypedTimeDialog(
                    context: context,
                    title: Strings.fieldRestTime,
                    note: Strings.restTimeEditNote,
                    initialSeconds: shown,
                    kind: TypedTimeKind.rest,
                  );
                  if (seconds != null) onChanged(seconds);
                },
              ),
            ],
          ),
          if (own != null) ...[
            const SizedBox(height: AppSpace.sm),
            AppButton.secondary(
              label: Strings.useDefaultRestTime,
              small: true,
              radius: AppRadius.iconButton,
              onPressed: () => onChanged(null),
            ),
          ],
        ],
      ),
    );
  }
}
