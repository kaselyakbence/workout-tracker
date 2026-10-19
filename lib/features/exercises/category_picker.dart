import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/pill_chip.dart';
import 'category_dialogs.dart';

final _visibleCategoriesProvider =
    StreamProvider.autoDispose<List<CategoryWithCount>>(
      (ref) => ref.watch(categoryRepositoryProvider).watchVisibleWithCounts(),
    );

/// The Category block of New and Edit exercise (wireframes 4 and 26,
/// CAT-3, CAT-4): the "Category (optional)" label with a **Rename** button
/// at the right, then single-select chips "None", the visible categories
/// (EX-11) and a dashed "+ New" that opens the New category dialog and
/// selects the result.
///
/// Rename mode ("Done" on the button): each category chip is dashed with
/// a pencil and opens the Rename category dialog; "None" stays plain;
/// "+ New" is hidden; a hint explains it.
class CategoryPicker extends ConsumerStatefulWidget {
  const CategoryPicker({
    super.key,
    required this.selectedId,
    required this.onChanged,
  });

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends ConsumerState<CategoryPicker> {
  bool _renaming = false;

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(_visibleCategoriesProvider).value ??
        const <CategoryWithCount>[];
    // Nothing to rename without categories (not wireframed).
    final renaming = _renaming && categories.isNotEmpty;
    final selectedId = widget.selectedId;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The label row is 44 high (the button's target) and overlaps the
        // chips by 2 (wireframe: margin-bottom -2).
        SizedBox(
          height: AppSize.minTouch - 2,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: AppSize.minTouch,
            maxHeight: AppSize.minTouch,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Strings.fieldCategoryOptional,
                    style: context.text.fieldLabel,
                  ),
                ),
                if (categories.isNotEmpty)
                  _RenameButton(
                    label: renaming ? Strings.done : Strings.rename,
                    onPressed: () => setState(() => _renaming = !renaming),
                  ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            PillChip(
              label: Strings.none,
              variant: PillChipVariant.picker,
              selected: selectedId == null,
              onPressed: () => widget.onChanged(null),
            ),
            for (final c in categories)
              if (renaming)
                _RenameChip(
                  label: c.category.name,
                  onPressed: () => showRenameCategoryDialog(context, c),
                )
              else
                PillChip(
                  label: c.category.name,
                  variant: PillChipVariant.picker,
                  selected: c.category.id == selectedId,
                  onPressed: () => widget.onChanged(c.category.id),
                ),
            if (!renaming)
              // The markup's "+ New" is content-box: min-height 44 plus its
              // 1 px dashed border on both sides (wireframes 4, 26).
              SizedBox(
                height: AppSize.chipHeight + 2 * AppSize.border,
                child: PillChip(
                  label: Strings.newChip,
                  variant: PillChipVariant.dashed,
                  onPressed: () async {
                    final created = await showNewCategoryDialog(context);
                    if (created != null) widget.onChanged(created.id);
                  },
                ),
              ),
          ],
        ),
        if (renaming) ...[
          const SizedBox(height: AppSpace.xs),
          Text(Strings.categoryRenameHint, style: context.text.hint),
        ],
      ],
    );
  }
}

/// "Rename" / "Done": accent text 13/w700 in a 44-high target, padded 8
/// and pulled 8 into the margin so the text ends at the content edge.
class _RenameButton extends StatelessWidget {
  const _RenameButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(AppSpace.xs, 0),
      child: Semantics(
        container: true,
        button: true,
        label: label,
        onTap: onPressed,
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSize.minTouch,
              minWidth: AppSize.minTouch,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: context.text.secondary.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.tokens.accentText,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A category chip in rename mode: dashed accent outline, the name and a
/// 14 dp accent pencil (padding 16 left, 14 right, gap 8).
class _RenameChip extends StatelessWidget {
  const _RenameChip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      button: true,
      label: Strings.renameCategoryLabel(label),
      excludeSemantics: true,
      onTap: onPressed,
      child: DashedBorder(
        radius: AppRadius.chip,
        strokeWidth: 1,
        color: t.accentText,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSize.chipHeight,
                minWidth: AppSize.minTouch,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16 + AppSize.border,
                  0,
                  14 + AppSize.border,
                  0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.chip.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    AppIcon(
                      AppIcons.pencil,
                      size: 14,
                      strokeWidth: 2,
                      color: t.accentText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
