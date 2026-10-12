import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/icon_square_button.dart';
import 'category_dialogs.dart';
import 'edit_category_sheet.dart';

final _categoriesProvider = StreamProvider.autoDispose<List<CategoryWithCount>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchVisibleWithCounts(),
);

/// Categories (wireframes 5 and 17, PRODUCT_SPEC EX-13).
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(_categoriesProvider);
    return AppScaffold(
      title: Strings.navCategories,
      body: switch (categories) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: AppIcons.grid,
          title: Strings.categoriesEmptyTitle,
          message: Strings.categoriesEmptyBody,
          actionLabel: Strings.newCategory,
          onAction: () => showNewCategoryDialog(context),
        ),
        AsyncData(:final value) => _CategoryGrid(categories: value),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});

  final List<CategoryWithCount> categories;

  @override
  Widget build(BuildContext context) {
    // Tiles: categories, then the dashed "New category" tile.
    final tileCount = categories.length + 1;
    final rowCount = (tileCount + 1) ~/ 2;
    Widget tile(int i) => i < categories.length
        ? _CategoryTile(item: categories[i])
        : _NewCategoryTile(onTap: () => showNewCategoryDialog(context));

    // Lazy rows of two that grow with text scale (no fixed-extent grid);
    // the footnote is the last item.
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.xs,
        AppSpace.screen,
        AppSpace.xxl,
      ),
      itemCount: rowCount + 1,
      itemBuilder: (context, row) {
        if (row == rowCount) {
          return const _Footnote();
        }
        final first = row * 2;
        return Padding(
          padding: EdgeInsets.only(top: row == 0 ? 0 : AppSpace.md),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(first)),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: first + 1 < tileCount
                      ? tile(first + 1)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Its own widget so it reads the theme from its own context: the list
/// builder's context belongs to the list, and an item built with it would
/// keep stale theme colours after a theme switch.
class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.xl),
    child: Text(Strings.categoriesFootnote, style: context.text.footnote),
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.item});

  final CategoryWithCount item;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.tileHeight),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.line),
      ),
      child: Stack(
        children: [
          Padding(
            // Leave room on the right for the edit button's hit area.
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.tileTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  Strings.exerciseCount(item.exerciseCount),
                  style: text.secondary,
                ),
              ],
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: IconSquareButton(
              icon: AppIcons.dotsHorizontal,
              iconSize: 20,
              color: t.muted,
              semanticLabel: Strings.editCategoryLabel(item.category.name),
              onPressed: () => showEditCategorySheet(context, item),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewCategoryTile extends StatelessWidget {
  const _NewCategoryTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.tile);
    return DashedBorder(
      radius: AppRadius.tile,
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.tileHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(
                    AppIcons.plus,
                    size: 24,
                    strokeWidth: 2.2,
                    color: t.accentText,
                  ),
                  const SizedBox(height: 6),
                  Text(Strings.newCategory, style: context.text.bodyStrong),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
