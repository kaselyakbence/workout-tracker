import 'dart:io';

import 'package:workoutlog/app/services/backup_files.dart';

/// In-memory stand-in for the system file chooser.
class FakeBackupFiles implements BackupFiles {
  FakeBackupFiles({
    this.toPick,
    this.saveResult = true,
    this.saveThrows = false,
    this.shareThrows = false,
    this.shareResult = true,
    this.tooLarge = false,
  });

  /// What "Choose file…" returns (`null` = cancelled).
  String? toPick;
  bool saveResult;
  bool saveThrows;
  bool shareThrows;
  bool shareResult;
  bool tooLarge;

  final saved = <({String name, String text})>[];
  final shared = <({String name, String text})>[];

  @override
  Future<bool> save(String fileName, String text) async {
    if (saveThrows) throw UnsupportedError('no save dialog');
    if (saveResult) saved.add((name: fileName, text: text));
    return saveResult;
  }

  @override
  Future<bool> share(String fileName, String text) async {
    if (shareThrows) throw const FileSystemException('No space left');
    shared.add((name: fileName, text: text));
    return shareResult;
  }

  @override
  Future<String?> pick() async {
    if (tooLarge) throw const BackupFileTooLargeException();
    return toPick;
  }
}
