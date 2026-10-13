import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// File access for backups (IO-2, IO-3). An interface so tests can use a
/// fake. Uses the system file chooser; no storage permissions.
abstract interface class BackupFiles {
  /// "Save as": `true` when saved, `false` when the user cancelled. Throws
  /// when no save dialog is available (the caller then shares instead).
  Future<bool> save(String fileName, String text);

  /// The share-sheet fallback: shares the file.
  Future<void> share(String fileName, String text);

  /// Lets the user choose a file; its text, or `null` when cancelled.
  /// Bytes that are not UTF-8 come back as an empty string (not a backup).
  Future<String?> pick();
}

final class SystemBackupFiles implements BackupFiles {
  const SystemBackupFiles();

  static const _mime = 'application/json';

  @override
  Future<bool> save(String fileName, String text) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(text)),
      mimeType: _mime,
    );
    return uri != null;
  }

  @override
  Future<void> share(String fileName, String text) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(text, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: _mime)]),
    );
  }

  @override
  Future<String?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    try {
      return utf8.decode(await file.readAsBytes());
    } on FormatException {
      return '';
    }
  }
}

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const SystemBackupFiles(),
);
