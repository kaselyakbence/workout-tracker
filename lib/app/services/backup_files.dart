import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// A chosen file larger than [BackupFiles.maxBytes]: refused before it is
/// read, so a wrong pick can't exhaust memory.
final class BackupFileTooLargeException implements Exception {
  const BackupFileTooLargeException();
}

/// File access for backups (IO-2, IO-3). An interface so tests can use a
/// fake. Uses the system file chooser; no storage permissions.
abstract interface class BackupFiles {
  /// Far above any real backup (3,000 sessions are about 1.5 MB).
  static const maxBytes = 50 * 1024 * 1024;

  /// "Save as": `true` when saved, `false` when the user cancelled. Throws
  /// when no save dialog is available (the caller then shares instead).
  Future<bool> save(String fileName, String text);

  /// The share-sheet fallback: shares the file. `true` when the user
  /// picked a target (BKP-5 counts it as an export), `false` when the
  /// sheet was dismissed or the platform cannot tell.
  Future<bool> share(String fileName, String text);

  /// Lets the user choose a file; its text, or `null` when cancelled.
  /// Bytes that are not UTF-8 come back as an empty string (not a backup).
  /// Throws [BackupFileTooLargeException] above [maxBytes].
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
  Future<bool> share(String fileName, String text) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(text, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: _mime)]),
    );
    return result.status == ShareResultStatus.success;
  }

  @override
  Future<String?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    if ((await file.length() ?? 0) > BackupFiles.maxBytes) {
      throw const BackupFileTooLargeException();
    }
    try {
      return utf8.decode(await file.readAsBytes());
    } on FormatException {
      return '';
    }
  }
}

/// Runs CPU-heavy work (backup encode/decode/plan) off the UI thread.
/// Tests override it to run inline.
typedef BackgroundRunner = Future<T> Function<T>(T Function() work);

Future<T> _isolateRun<T>(T Function() work) => Isolate.run(work);

final backgroundRunnerProvider = Provider<BackgroundRunner>(
  (ref) => _isolateRun,
);

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const SystemBackupFiles(),
);
