import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/exercise_filter.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';

/// The category filter pill at the end of the Exercises search row
/// (wireframe 3, CAT-2, FIX-36b): a filter mark, "All" with a `lineStrong`
/// outline, or the chosen category's name, bold on an accent fill, and a
/// chevron. A long name is cut inside the pill (FIX-36c).
class CategoryFilterPill extends StatelessWidget {
  const CategoryFilterPill({
    super.key,
    required this.selectedName,
    required this.onPressed,
  });

  /// The chosen category's name, or `null` for All.
  final String? selectedName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = selectedName != null;
    final label = selectedName ?? Strings.categoryFilterAll;
    final fg = on ? t.onAccent : t.text;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      button: true,
      label: Strings.categoryFilterLabel(label),
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: on ? t.accent : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: on ? t.accent : t.lineStrong),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.chipHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                12 + AppSize.border,
                0,
                10 + AppSize.border,
                0,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.filter, size: 16, color: fg),
                  const SizedBox(width: AppSpace.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.chip.copyWith(
                        color: fg,
                        fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  AppIcon(AppIcons.chevronDown, size: 16, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the category filter sheet (wireframe 49, CAT-2): a radio list
/// with "All exercises" first, then each visible category with its count.
/// Tapping a row applies it and closes the sheet. Resolves to the chosen
/// category id (`id: null` for All), or `null` when dismissed.
Future<({String? id})?> showCategoryFilterSheet(
  BuildContext context, {
  required List<CategoryFilterOption> options,
  required String? selectedId,
}) => showAppBottomSheet<({String? id})>(
  context: context,
  title: Strings.categoryFilterTitle,
  handleGap: AppSpace.lg,
  titleGap: AppSpace.xs,
  bottomGap: AppSpace.xxl,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final o in options)
        _FilterRow(
          name: o.category?.name ?? Strings.allExercises,
          count: o.count,
          selected: o.category?.id == selectedId,
          onTap: () => Navigator.of(context).pop((id: o.category?.id)),
        ),
    ],
  ),
);

/// A 54-high row with a hairline under it: a 24 dp radio, the name
/// (16, bold when selected) and the count in mono at the right.
class _FilterRow extends ConsumerWidget {
  const _FilterRow({
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: Strings.categoryFilterRow(name, count),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            // 54 inside, the hairline below it (wireframe 49).
            minHeight: 54 + AppSize.border,
          ),
          padding: const EdgeInsets.only(right: AppSpace.xxs),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.hairline)),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? t.accentText : t.lineStrong,
                    width: 2,
                  ),
                ),
                child: selected
                    ? Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: t.accentText,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  style: text.input.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              // The row's flex gap (14) also sits before the count.
              const SizedBox(width: 14),
              Text(
                numbers.integer(count),
                style: text.mono.copyWith(color: t.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
