import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/confirm_dialog.dart';

/// Opens the New category dialog (wireframe 50, CAT-3): Name, Cancel and
/// Save, name rules EX-10. Resolves to the created category, or `null`.
Future<Category?> showNewCategoryDialog(BuildContext context) =>
    showDialog<Category>(
      context: context,
      builder: (_) => _CategoryNameDialog(
        title: Strings.newCategory,
        placeholder: Strings.categoryNamePlaceholder,
        save: (ref, name) => ref.read(categoryRepositoryProvider).create(name),
      ),
    );

/// Opens the Rename category dialog (wireframe 51, CAT-4) for [item]: the
/// usage line, the Name field filled in, Cancel and Save. The new name
/// applies everywhere, because exercises reference the category by id.
/// Resolves to `true` when renamed.
Future<bool> showRenameCategoryDialog(
  BuildContext context,
  CategoryWithCount item,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryNameDialog(
        title: Strings.renameCategory,
        message: Strings.categoryUsage(item.exerciseCount),
        initialName: item.category.name,
        save: (ref, name) async {
          await ref
              .read(categoryRepositoryProvider)
              .rename(item.category.id, name);
          return true;
        },
      ),
    ) ??
    false;

class _CategoryNameDialog<T> extends ConsumerStatefulWidget {
  const _CategoryNameDialog({
    required this.title,
    required this.save,
    this.message,
    this.placeholder,
    this.initialName = '',
  });

  final String title;

  /// The muted line under the title (Rename: "5 exercises use ...").
  final String? message;
  final String? placeholder;
  final String initialName;

  /// Saves the trimmed-or-not raw name; the repository validates it and
  /// throws a name error for an inline message.
  final Future<T> Function(WidgetRef ref, String name) save;

  @override
  ConsumerState<_CategoryNameDialog<T>> createState() =>
      _CategoryNameDialogState<T>();
}

class _CategoryNameDialogState<T>
    extends ConsumerState<_CategoryNameDialog<T>> {
  late final _name = TextEditingController(text: widget.initialName);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final result = await widget.save(ref, _name.text);
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      final message = nameErrorMessage(
        e,
        maxLength: NameRules.categoryMaxLength,
      );
      if (message == null) rethrow;
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return AppDialog(
      title: widget.title,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wireframe 51: 4 under the title, the line, 16 to the label;
          // wireframe 50: 16 under the title.
          if (message != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(message, style: context.text.secondary),
          ],
          const SizedBox(height: AppSpace.lg),
          AppTextField(
            label: Strings.fieldName,
            controller: _name,
            placeholder: widget.placeholder,
            sunken: true,
            autofocus: true,
            maxLength: NameRules.categoryMaxLength,
            error: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        AppButton.secondary(
          label: Strings.cancel,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton.primary(
          label: Strings.save,
          compact: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
