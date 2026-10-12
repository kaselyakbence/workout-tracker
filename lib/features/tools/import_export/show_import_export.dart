import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';

/// Opens Import / Export (SET-6, HOME-7). Until Phase 7 builds the modal,
/// a short "arrives in a later build" dialog.
Future<void> showImportExport(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AppDialog(
    title: Strings.importExport,
    body: const Padding(
      padding: EdgeInsets.only(top: AppSpace.xs),
      child: DialogMessage(Strings.importExportPending),
    ),
    actions: [
      AppButton.secondary(
        label: Strings.ok,
        compact: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);
