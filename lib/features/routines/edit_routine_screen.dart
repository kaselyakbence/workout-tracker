import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/discard_changes.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/dashed_button.dart';
import 'exercise_picker_sheet.dart';
import 'routine_providers.dart';
import 'routine_screen.dart' show HiddenTag;

/// New and Edit routine (wireframe 33, ROUT-1, ROUT-3): name, the ordered
/// exercises (drag to reorder, X to remove), "+ Add exercises" (the
/// multi-select picker), Save routine and Delete routine.
class EditRoutineScreen extends ConsumerWidget {
  const EditRoutineScreen({super.key, this.routineId});

  /// `null` for a new routine.
  final String? routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = routineId;
    if (id == null) return const _RoutineForm(routine: null);
    final routine = ref
        .watch(routinesProvider)
        .value
        ?.where((r) => r.id == id)
        .firstOrNull;
    if (routine == null) {
      return const AppScaffold(
        title: Strings.editRoutine,
        leading: AppBarLeading.close,
        detailTitle: true,
        body: SizedBox.shrink(),
      );
    }
    return _RoutineForm(key: ValueKey(id), routine: routine);
  }
}

class _RoutineForm extends ConsumerStatefulWidget {
  const _RoutineForm({super.key, required this.routine});

  final Routine? routine;

  @override
  ConsumerState<_RoutineForm> createState() => _RoutineFormState();
}

class _RoutineFormState extends ConsumerState<_RoutineForm> {
  late final _name = TextEditingController(text: widget.routine?.name);
  late final List<String> _ids = [...?widget.routine?.exerciseIds];
  String? _nameError;
  bool _listError = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final picked = await showExercisePicker(
      context: context,
      title: Strings.pickExercisesTitle,
      note: Strings.pickToRoutine(NameRules.normalize(_name.text)),
      confirmLabel: Strings.pickNothing,
      exclude: _ids.toSet(),
      multiple: true,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _ids.addAll(picked);
      _listError = false;
    });
  }

  /// DISC-1: whether closing Edit routine would lose something. New
  /// routine asks too once a name is typed or an exercise added (Q40).
  bool get _hasChanges {
    final routine = widget.routine;
    if (routine == null) {
      return NameRules.normalize(_name.text).isNotEmpty || _ids.isNotEmpty;
    }
    return NameRules.normalize(_name.text) != routine.name ||
        !listEquals(_ids, routine.exerciseIds);
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_ids.isEmpty) {
      setState(() => _listError = true);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(routineRepositoryProvider);
      final routine = widget.routine;
      if (routine == null) {
        await repo.create(name: _name.text, exerciseIds: _ids);
      } else {
        await repo.update(routine.id, name: _name.text, exerciseIds: _ids);
      }
      if (mounted) context.pop();
    } catch (e) {
      final message = nameErrorMessage(
        e,
        maxLength: NameRules.routineMaxLength,
      );
      if (message == null) rethrow;
      if (mounted) setState(() => _nameError = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final routine = widget.routine!;
    final confirmed = await showConfirmDialog(
      context: context,
      title: Strings.deleteRoutineTitle(routine.name),
      message: Strings.deleteRoutineMessage,
      cancelLabel: Strings.cancel,
      confirmLabel: Strings.delete,
      confirmKind: AppButtonKind.dangerConfirm,
    );
    if (!confirmed || !mounted) return;
    await ref.read(routineRepositoryProvider).delete(routine.id);
    if (mounted) context.go(Routes.routines);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final summaries = ref.watch(exerciseSummariesProvider) ?? const {};
    final editing = widget.routine != null;
    return DiscardChangesGuard(
      hasChanges: () => _hasChanges,
      message: Strings.discardRoutineChangesBody,
      child: AppScaffold(
        title: editing ? Strings.editRoutine : Strings.newRoutine,
        leading: AppBarLeading.close,
        leadingSemanticLabel: Strings.closeWithoutSaving,
        onLeadingPressed: () => DiscardChangesGuard.close(context),
        detailTitle: true,
        bottomBar: BottomActionBar(
          children: [
            AppButton.primary(
              label: Strings.saveRoutine,
              onPressed: _busy ? null : _save,
            ),
            if (editing) ...[
              const SizedBox(height: AppSpace.sm),
              AppButton(
                kind: AppButtonKind.danger,
                label: Strings.deleteRoutine,
                compact: true,
                onPressed: _busy ? null : _delete,
              ),
            ],
          ],
        ),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.xs,
                AppSpace.screen,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  AppTextField(
                    label: Strings.fieldName,
                    controller: _name,
                    placeholder: Strings.routineNamePlaceholder,
                    maxLength: NameRules.routineMaxLength,
                    error: _nameError,
                    onChanged: (_) {
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 6),
                    child: Semantics(
                      header: true,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              Strings.routineExercises.toUpperCase(),
                              style: text.sectionLabel,
                            ),
                          ),
                          Text(Strings.inOrder(_ids.length), style: text.hint),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
              sliver: SliverReorderableList(
                itemCount: _ids.length,
                onReorderItem: (from, to) => setState(() {
                  final id = _ids.removeAt(from);
                  _ids.insert(to, id);
                }),
                itemBuilder: (context, i) {
                  final id = _ids[i];
                  final summary = summaries[id];
                  return Padding(
                    key: ValueKey(id),
                    padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.xs),
                    child: _ItemCard(
                      index: i,
                      count: _ids.length,
                      name: summary?.exercise.name ?? '',
                      meta: summary?.category?.name,
                      hidden: summary?.exercise.hidden ?? false,
                      onRemove: () => setState(() => _ids.removeAt(i)),
                      onMove: (to) => setState(() {
                        final moved = _ids.removeAt(i);
                        _ids.insert(to, moved);
                      }),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.sm,
                AppSpace.screen,
                AppSpace.xxl,
              ),
              sliver: SliverList.list(
                children: [
                  DashedButton(
                    label: Strings.addExercises,
                    onPressed: () => unawaited(_add()),
                  ),
                  if (_listError) ...[
                    const SizedBox(height: 6),
                    Text(
                      Strings.routineNeedsExercise,
                      style: text.hint.copyWith(color: t.dangerText),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One exercise of the routine being edited (wireframe 33): drag handle,
/// name and category, remove. TalkBack can move it with custom actions.
class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.index,
    required this.count,
    required this.name,
    required this.meta,
    required this.hidden,
    required this.onRemove,
    required this.onMove,
  });

  final int index;
  final int count;
  final String name;
  final String? meta;
  final bool hidden;
  final VoidCallback onRemove;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      customSemanticsActions: {
        if (index > 0)
          const CustomSemanticsAction(label: Strings.moveUp): () =>
              onMove(index - 1),
        if (index < count - 1)
          const CustomSemanticsAction(label: Strings.moveDown): () =>
              onMove(index + 1),
      },
      // Material, not a decorated box: the dragged copy is drawn in an
      // overlay, and the ink of its buttons needs a Material ancestor.
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: t.border),
        ),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSize.editRowMinHeight,
          ),
          // + the 1 dp outline, painted over the padding (border-box).
          padding: const EdgeInsets.all(
            AppSize.border,
          ).add(const EdgeInsets.symmetric(horizontal: AppSpace.xxs)),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  container: true,
                  label: Strings.reorderNamed(name),
                  child: SizedBox.square(
                    dimension: AppSize.minTouch,
                    child: Center(
                      child: AppIcon(AppIcons.grip, size: 18, color: t.muted),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xxs),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(name, style: text.rowTitle)),
                          if (hidden) ...[
                            const SizedBox(width: AppSpace.xs),
                            const HiddenTag(),
                          ],
                        ],
                      ),
                      if (meta != null) ...[
                        const SizedBox(height: 2),
                        Text(meta!, style: text.secondary),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xxs),
              Semantics(
                container: true,
                button: true,
                label: Strings.removeNamed(name),
                onTap: onRemove,
                excludeSemantics: true,
                child: InkResponse(
                  onTap: onRemove,
                  radius: 22,
                  child: SizedBox.square(
                    dimension: AppSize.minTouch,
                    child: Center(
                      child: AppIcon(
                        AppIcons.close,
                        size: 16,
                        strokeWidth: 2.2,
                        color: t.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
