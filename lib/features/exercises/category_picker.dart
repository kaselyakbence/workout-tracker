import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/pill_chip.dart';
import '../categories/category_dialogs.dart';

final _visibleCategoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchVisible(),
);

/// Single-select category chips with a dashed "+ New" chip (wireframes 4
/// and 26). Only visible categories are offered (EX-5).
///
/// With [showNone] a leading "None" chip clears the selection (Edit
/// exercise); without it, tapping the selected chip clears it (New
/// exercise has no "None" chip in the wireframe).
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.selectedId,
    required this.onChanged,
    this.showNone = false,
  });

  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final bool showNone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(_visibleCategoriesProvider).value ?? const <Category>[];
    return Wrap(
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        if (showNone)
          PillChip(
            label: Strings.none,
            variant: PillChipVariant.picker,
            selected: selectedId == null,
            onPressed: () => onChanged(null),
          ),
        for (final c in categories)
          PillChip(
            label: c.name,
            variant: PillChipVariant.picker,
            selected: c.id == selectedId,
            onPressed: () =>
                onChanged(c.id == selectedId && !showNone ? null : c.id),
          ),
        PillChip(
          label: Strings.newChip,
          variant: PillChipVariant.dashed,
          onPressed: () async {
            final created = await showNewCategoryDialog(context);
            if (created != null) onChanged(created.id);
          },
        ),
      ],
    );
  }
}
