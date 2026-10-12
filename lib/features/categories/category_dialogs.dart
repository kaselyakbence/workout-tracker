import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/names.dart';
import '../../shared/domain_messages.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/confirm_dialog.dart';

/// Opens the "New category" dialog (not wireframed: SCREENS.md describes a
/// small dialog with a Name field and Cancel/Save; it reuses the wireframe
/// dialog frame). Resolves to the created category, or `null`.
Future<Category?> showNewCategoryDialog(BuildContext context) =>
    showDialog<Category>(
      context: context,
      builder: (_) => const _NewCategoryDialog(),
    );

class _NewCategoryDialog extends ConsumerStatefulWidget {
  const _NewCategoryDialog();

  @override
  ConsumerState<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends ConsumerState<_NewCategoryDialog> {
  final _name = TextEditingController();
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
      final created = await ref
          .read(categoryRepositoryProvider)
          .create(_name.text);
      if (mounted) Navigator.of(context).pop(created);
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
    return AppDialog(
      title: Strings.newCategory,
      body: Padding(
        padding: const EdgeInsets.only(top: AppSpace.lg),
        child: AppTextField(
          label: Strings.fieldName,
          controller: _name,
          sunken: true,
          autofocus: true,
          maxLength: NameRules.categoryMaxLength,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
        ),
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
