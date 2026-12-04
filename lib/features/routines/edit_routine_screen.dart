import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals, setEquals;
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
import '../../domain/supersets.dart';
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
import 'superset_widgets.dart';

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

  /// SSET-1: "linked with the next one", parallel to [_ids].
  late List<bool> _links = SupersetLinks.flags(
    _ids,
    widget.routine?.linkedNext ?? const {},
  );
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
      _links = [..._links, for (final _ in picked) false];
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
        !listEquals(_ids, routine.exerciseIds) ||
        !setEquals(_linkedIds, routine.linkedNext);
  }

  /// Which exercises may be linked: not cardio (SSET-1). An exercise not
  /// loaded yet counts as linkable, so its link is not lost.
  List<bool> _linkable(Map<String, ExerciseSummary> summaries) => [
    for (final id in _ids) summaries[id]?.exercise.type != ExerciseType.cardio,
  ];

  Set<String> get _linkedIds => SupersetLinks.linkedIds(
    _ids,
    SupersetLinks.normalize(
      _links,
      _linkable(ref.read(exerciseSummariesProvider) ?? const {}),
    ),
  );

  void _toggleLink(int i, List<bool> linkable) =>
      setState(() => _links = SupersetLinks.toggle(i, _links, linkable));

  void _move(int from, int to, List<bool> linkable) => setState(() {
    _links = SupersetLinks.move(from, to, _links, linkable);
    final id = _ids.removeAt(from);
    _ids.insert(to, id);
  });

  void _remove(int i) => setState(() {
    _links = SupersetLinks.remove(i, _links);
    _ids.removeAt(i);
  });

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
      final links = _linkedIds;
      if (routine == null) {
        await repo.create(
          name: _name.text,
          exerciseIds: _ids,
          linkedNext: links,
        );
      } else {
        await repo.update(
          routine.id,
          name: _name.text,
          exerciseIds: _ids,
          linkedNext: links,
        );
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
    final linkable = _linkable(summaries);
    final links = SupersetLinks.normalize(_links, linkable);
    final groups = SupersetLinks.groups(links, linkable);
    SupersetPiece pieceOf(int i) {
      for (final (start, end) in groups) {
        if (i == start) return SupersetPiece.first;
        if (i == end) return SupersetPiece.last;
        if (i > start && i < end) return SupersetPiece.middle;
      }
      return SupersetPiece.single;
    }

    String nameOf(int i) => summaries[_ids[i]]?.exercise.name ?? '';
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
                onReorderItem: (from, to) => _move(from, to, linkable),
                itemBuilder: (context, i) {
                  final id = _ids[i];
                  final summary = summaries[id];
                  // SSET-2: the link between this item and the one above,
                  // drawn at the top of this item (it paints over the one
                  // above); none next to cardio.
                  final linkedAbove = i > 0 && links[i - 1];
                  final showLink =
                      i > 0 &&
                      (linkedAbove || (linkable[i - 1] && linkable[i]));
                  return KeyedSubtree(
                    key: ValueKey(id),
                    child: _ItemCard(
                      index: i,
                      count: _ids.length,
                      name: summary?.exercise.name ?? '',
                      meta: summary?.category?.name,
                      hidden: summary?.exercise.hidden ?? false,
                      piece: pieceOf(i),
                      gapAbove: i > 0 && !linkedAbove,
                      link: !showLink
                          ? null
                          : SupersetLinkButton(
                              linked: linkedAbove,
                              enabled: SupersetLinks.canToggle(
                                i - 1,
                                links,
                                linkable,
                              ),
                              semanticLabel: Strings.linkBetween(
                                nameOf(i - 1),
                                nameOf(i),
                                linked: linkedAbove,
                              ),
                              onPressed: () => _toggleLink(i - 1, linkable),
                            ),
                      // The upper half of the filled link below this item
                      // lies in this item's bounds (SSET-2, a 44 dp area).
                      onLinkBelow: i + 1 < _ids.length && links[i]
                          ? () => _toggleLink(i, linkable)
                          : null,
                      onRemove: () => _remove(i),
                      onMove: (to) => _move(i, to, linkable),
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
                  // SSET-2 (boards 164, 169): the note under the list.
                  // 12 below the list (10 of padding + 2), 12 above the
                  // button.
                  if (_ids.length > 1) ...[
                    const SizedBox(height: 2),
                    Text(Strings.supersetNote, style: text.fieldNote),
                    const SizedBox(height: AppSpace.md),
                  ],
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
///
/// Sprint 8 (SSET-2, boards 164, 169): [link] is the link to the item
/// above, drawn at this item's top: in the 30 dp gap when unlinked, on
/// the divider of a group when linked (it paints over the item above,
/// whose bottom half-target [onLinkBelow] catches taps on its upper half).
/// A grouped item draws its slice of the group's outline ([piece]); the
/// first carries the SUPERSET label.
class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.index,
    required this.count,
    required this.name,
    required this.meta,
    required this.hidden,
    required this.onRemove,
    required this.onMove,
    this.piece = SupersetPiece.single,
    this.gapAbove = false,
    this.link,
    this.onLinkBelow,
  });

  final int index;
  final int count;
  final String name;
  final String? meta;
  final bool hidden;
  final VoidCallback onRemove;
  final ValueChanged<int> onMove;
  final SupersetPiece piece;
  final bool gapAbove;
  final SupersetLinkButton? link;
  final VoidCallback? onLinkBelow;

  Widget _row(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Row(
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
    );
  }

  /// A lone exercise: its own card, as before.
  Widget _single(BuildContext context) {
    final t = context.tokens;
    // Material, not a decorated box: the dragged copy is drawn in an
    // overlay, and the ink of its buttons needs a Material ancestor.
    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: t.border),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.editRowMinHeight),
        // + the 1 dp outline, painted over the padding (border-box).
        padding: const EdgeInsets.all(
          AppSize.border,
        ).add(const EdgeInsets.symmetric(horizontal: AppSpace.xxs)),
        child: _row(context),
      ),
    );
  }

  /// A member of a group (board 164): no card of its own; the group's
  /// outline in the mark colour, 1.5 dp; a 1 dp divider (14 dp in) above
  /// every member but the first; "SUPERSET" 8 dp under the first's top,
  /// the row 2 dp under the label (margin -2).
  Widget _member(BuildContext context) {
    final t = context.tokens;
    const edge = AppSize.accentOutline;
    final first = piece == SupersetPiece.first;
    return CustomPaint(
      painter: SupersetFramePainter(
        piece: piece,
        fill: t.surface,
        outline: t.mark,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.only(
            left: edge,
            right: edge,
            top: first ? edge : 0,
            bottom: piece == SupersetPiece.last ? edge : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (first) ...[
                const SizedBox(height: AppSpace.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: SizedBox(
                    // The label's line less the row's -2 margin.
                    height: 13,
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      maxHeight: double.infinity,
                      child: Text(
                        Strings.supersetLabel.toUpperCase(),
                        style: context.text.drawerSection.copyWith(
                          color: t.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Container(height: AppSize.border, color: t.divider),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSize.editRowMinHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxs),
                  child: _row(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final link = this.link;
    final below = onLinkBelow;
    final card = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (gapAbove) const SizedBox(height: AppSize.linkGap),
        if (piece.grouped) _member(context) else _single(context),
      ],
    );
    return Semantics(
      customSemanticsActions: {
        if (index > 0)
          const CustomSemanticsAction(label: Strings.moveUp): () =>
              onMove(index - 1),
        if (index < count - 1)
          const CustomSemanticsAction(label: Strings.moveDown): () =>
              onMove(index + 1),
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          card,
          if (link != null) ...[
            // The disc: centred in the gap, or on the group's divider.
            Positioned(
              left: 0,
              right: 0,
              top: link.linked
                  ? (AppSize.border - AppSize.linkFilled) / 2
                  : (AppSize.linkGap - AppSize.linkQuiet) / 2,
              child: Center(child: ExcludeSemantics(child: link)),
            ),
            // Its 44 dp target, inside this item (from its top).
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Center(child: SupersetLinkTarget(button: link)),
            ),
          ],
          if (below != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: ExcludeSemantics(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: below,
                    child: const SizedBox(
                      width: AppSize.minTouch,
                      height: AppSize.minTouch / 2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
