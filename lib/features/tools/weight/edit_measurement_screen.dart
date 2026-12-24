import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_scaffold.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../data/providers.dart';
import '../../../domain/models/models.dart';
import '../../../domain/unusual_values.dart';
import '../../../shared/discard_changes.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/bottom_action_bar.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import 'measurement_form.dart';
import 'measurements_provider.dart';

final _measurementProvider = FutureProvider.autoDispose
    .family<BodyMeasurement?, String>(
      (ref, id) => ref.watch(bodyMeasurementRepositoryProvider).byId(id),
    );

/// A Weight entry in edit mode (BODY-6, not wireframed): the Log form with
/// Save changes and Delete entry (after a confirmation dialog), in the
/// Edit session layout.
class EditMeasurementScreen extends ConsumerStatefulWidget {
  const EditMeasurementScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<EditMeasurementScreen> createState() =>
      _EditMeasurementScreenState();
}

class _EditMeasurementScreenState extends ConsumerState<EditMeasurementScreen> {
  final _form = GlobalKey<MeasurementFormState>();
  bool _busy = false;

  /// The form's body weight warning: Save anyway (WARN-2, WARN-6).
  final _warning = ValueNotifier<UnusualWarning?>(null);

  @override
  void dispose() {
    _warning.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final saved = await _form.currentState?.save() ?? false;
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.of(context).pop();
  }

  Future<void> _delete(BodyMeasurement entry) async {
    final date = ref
        .read(dateFormatterProvider)
        .entryDate(entry.measuredAt.localDate);
    final ok = await showConfirmDialog(
      context: context,
      title: Strings.deleteEntryTitle,
      message: Strings.deleteEntryBody(date),
      cancelLabel: Strings.cancel,
      confirmLabel: Strings.delete,
      confirmKind: AppButtonKind.dangerConfirm,
    );
    if (!ok || !mounted) return;
    await ref.read(bodyMeasurementRepositoryProvider).delete(entry.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // The form needs both: the entry, and the ones before it for "Last".
    final entries = ref.watch(measurementsProvider).value;
    final entry = entries == null
        ? null
        : ref.watch(_measurementProvider(widget.id)).value;
    return DiscardChangesGuard(
      hasChanges: () => _form.currentState?.hasChanges ?? false,
      message: Strings.discardEntryChangesBody,
      child: AppScaffold(
        title: Strings.titleEditEntry,
        leading: AppBarLeading.close,
        leadingSemanticLabel: Strings.closeWithoutSaving,
        onLeadingPressed: () => DiscardChangesGuard.close(context),
        detailTitle: true,
        bottomBar: entry == null
            ? null
            : BottomActionBar(
                children: [
                  ValueListenableBuilder(
                    valueListenable: _warning,
                    builder: (context, warning, _) => AppButton(
                      kind: warning == null
                          ? AppButtonKind.primary
                          : AppButtonKind.warning,
                      label: warning == null
                          ? Strings.saveChanges
                          : Strings.saveAnyway,
                      onPressed: _busy ? null : _save,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AppButton(
                    kind: AppButtonKind.danger,
                    label: Strings.deleteEntry,
                    compact: true,
                    onPressed: _busy ? null : () => _delete(entry),
                  ),
                ],
              ),
        body: entry == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  0,
                  AppSpace.screen,
                  AppSpace.screen,
                ),
                children: [
                  MeasurementForm(
                    key: _form,
                    entries: entries!,
                    existing: entry,
                    warning: _warning,
                  ),
                ],
              ),
      ),
    );
  }
}
