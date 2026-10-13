import 'package:flutter/material.dart';

import 'import_export_dialog.dart';

/// Opens the Import / Export modal (IO-1): from Tools, Settings and the
/// Home first-run screen.
Future<void> showImportExport(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const ImportExportDialog(),
);
