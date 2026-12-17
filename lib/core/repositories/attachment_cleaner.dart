import 'dart:io';

import '../database/app_database.dart';
import '../services/attachment_service.dart';

/// Remove arquivos de anexos que não são mais referenciados no banco.
class AttachmentCleaner {
  AttachmentCleaner(this._db, this._attachments);

  final AppDatabase _db;
  final AttachmentService _attachments;

  /// Apaga os arquivos de [candidates] que não estão mais referenciados.
  Future<void> deleteUnreferenced(Iterable<String> candidates) async {
    final names = candidates.toSet();
    if (names.isEmpty) return;
    final referenced = await _db.notesDao.referencedFileNames(names);
    for (final name in names.difference(referenced)) {
      await _deleteSafely(name);
    }
  }

  /// Remove arquivos órfãos da pasta de anexos (sobras de exclusões antigas).
  Future<int> cleanupOrphanFiles() async {
    final onDisk = await _attachments.listFileNames();
    if (onDisk.isEmpty) return 0;
    final referenced = await _db.notesDao.referencedFileNames(onDisk);
    var removed = 0;
    for (final name in onDisk.difference(referenced)) {
      if (await _deleteSafely(name)) removed++;
    }
    return removed;
  }

  Future<bool> _deleteSafely(String fileName) async {
    try {
      await _attachments.delete(fileName);
      return true;
    } on FileSystemException {
      return false;
    }
  }
}
