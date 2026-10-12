import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';

/// Opens the Edit category sheet (wireframe 27): rename, or hide (EX-11).
Future<void> showEditCategorySheet(
  BuildContext context,
  CategoryWithCount item,
) => showAppBottomSheet<void>(
  context: context,
  title: Strings.editCategory,
  titleGap: 18,
  builder: (_) => _EditCategoryBody(item: item),
);

class _EditCategoryBody extends ConsumerStatefulWidget {
  const _EditCategoryBody({required this.item});

  final CategoryWithCount item;

  @override
  ConsumerState<_EditCategoryBody> createState() => _EditCategoryBodyState();
}

class _EditCategoryBodyState extends ConsumerState<_EditCategoryBody> {
  late final _name = TextEditingController(text: widget.item.category.name);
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
      await ref
          .read(categoryRepositoryProvider)
          .rename(widget.item.category.id, _name.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      final message = nameErrorMessage(
        e,
        maxLength: NameRules.categoryMaxLength,
      );
      if (message == null) rethrow;
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _hide() async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref
        .read(categoryRepositoryProvider)
        .setHidden(widget.item.category.id, hidden: true);
    if (mounted) Navigator.of(context).pop();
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
          sunken: true,
          maxLength: NameRules.categoryMaxLength,
          hint: Strings.categoryUsage(widget.item.exerciseCount),
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 22),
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
                onPressed: _busy ? null : _save,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Divider(color: context.tokens.line, height: 1),
        const SizedBox(height: AppSpace.lg),
        AppButton.secondary(
          label: Strings.hideCategory,
          compact: true,
          onPressed: _busy ? null : _hide,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(Strings.hideCategoryNote, style: text.hint.copyWith(height: 1.45)),
      ],
    );
  }
}
