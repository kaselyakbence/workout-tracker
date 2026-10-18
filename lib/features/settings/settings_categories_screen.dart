import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_switch.dart';

final _allCategoriesProvider =
    StreamProvider.autoDispose<List<CategoryWithCount>>(
      (ref) => ref.watch(categoryRepositoryProvider).watchAllWithCounts(),
    );

/// Settings > Categories (wireframe 52, CAT-5): every category with its
/// exercise count and a switch (on = shown). A hidden category leaves the
/// filter sheet and the pickers; its exercises keep the link (EX-11).
///
/// The rows are one card, built eagerly: categories are a short list
/// (no deletion, typically under 20).
class SettingsCategoriesScreen extends ConsumerWidget {
  const SettingsCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final categories = ref.watch(_allCategoriesProvider).value;
    return AppScaffold(
      title: Strings.titleCategories,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToSettings,
      detailTitle: true,
      body: categories == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                0,
                AppSpace.screen,
                AppSpace.xxl,
              ),
              children: [
                Text(Strings.categoriesIntro, style: text.paragraph),
                const SizedBox(height: 14),
                if (categories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpace.xxs),
                    child: Text(Strings.categoriesNone, style: text.secondary),
                  )
                else
                  AppCard(
                    radius: AppRadius.settingsCard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < categories.length; i++)
                          _CategoryRow(
                            item: categories[i],
                            first: i == 0,
                            onChanged: (shown) => ref
                                .read(categoryRepositoryProvider)
                                .setHidden(
                                  categories[i].category.id,
                                  hidden: !shown,
                                ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// A 64-high row: name (muted when hidden), "{n} exercises" (" · hidden"
/// when off) and the switch; a hairline above every row but the first.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.item,
    required this.first,
    required this.onChanged,
  });

  final CategoryWithCount item;
  final bool first;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final c = item.category;
    return Container(
      constraints: BoxConstraints(minHeight: 64 + (first ? 0 : AppSize.border)),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: t.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: text.rowTitle.copyWith(
                    color: c.hidden ? t.muted : t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Strings.categoryMeta(item.exerciseCount, hidden: c.hidden),
                  style: text.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          AppSwitch(
            value: !c.hidden,
            onChanged: onChanged,
            semanticLabel: Strings.showCategory(c.name),
          ),
        ],
      ),
    );
  }
}
