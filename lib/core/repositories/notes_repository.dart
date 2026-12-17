import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/note_summary.dart';
import '../services/attachment_service.dart';
import '../utils/delta_json_utils.dart';
import 'attachment_cleaner.dart';

/// Operações de notas: CRUD, organização, duplicação e sincronização de anexos.
class NotesRepository {
  NotesRepository(this._db, this._attachments, this._cleaner);

  final AppDatabase _db;
  final AttachmentService _attachments;
  final AttachmentCleaner _cleaner;

  Stream<List<NoteSummary>> watchSummaries() => _db.notesDao.watchSummaries();

  Stream<List<SearchDoc>> watchSearchDocs() => _db.notesDao.watchSearchDocs();

  Future<Note?> getNote(int id) => _db.notesDao.getNote(id);

  Future<int> createNote({
    int? folderId,
    String title = '',
    String deltaJson = '',
    String plainText = '',
    int? color,
  }) {
    return _db.notesDao.createNote(
      NotesCompanion.insert(
        title: Value(title),
        deltaJson: Value(deltaJson),
        plainText: Value(plainText),
        folderId: Value(folderId),
        color: Value(color),
      ),
    );
  }

  Future<void> updateContent(
    int id, {
    required String title,
    required String deltaJson,
    required String plainText,
  }) {
    return _db.notesDao.updateContent(
      id,
      title: title,
      deltaJson: deltaJson,
      plainText: plainText,
    );
  }

  Future<void> setFavorite(int id, bool value) {
    return _db.notesDao.setFavorite(id, value);
  }

  Future<void> setPinned(int id, bool value) {
    return _db.notesDao.setPinned(id, value);
  }

  Future<void> setColor(int id, int? color) {
    return _db.notesDao.setColor(id, color);
  }

  Future<void> setTitle(int id, String title) {
    return _db.notesDao.setTitle(id, title);
  }

  Future<void> moveToFolder(Iterable<int> noteIds, int? folderId) {
    return _db.notesDao.moveNotes(noteIds, folderId);
  }

  /// Exclui notas (anexos são removidos em cascata) e apaga arquivos órfãos.
  Future<int> deleteNotes(Iterable<int> ids) async {
    final idList = ids.toSet().toList();
    if (idList.isEmpty) return 0;
    final attachments = await _db.notesDao.attachmentsForNotes(idList);
    final deleted = await _db.notesDao.deleteNotes(idList);
    await _cleaner.deleteUnreferenced(attachments.map((a) => a.fileName));
    return deleted;
  }

  /// Duplica uma nota, inclusive as imagens locais usadas no conteúdo.
  Future<int?> duplicateNote(int id) async {
    final source = await _db.notesDao.getNote(id);
    if (source == null) return null;

    final sourceAttachments = await _db.notesDao.attachmentsForNote(id);
    final attachmentByName = {
      for (final attachment in sourceAttachments)
        attachment.fileName: attachment,
    };
    final delta = decodeDeltaJson(source.deltaJson);
    final copiedNames = <String, String>{};
    for (final name in referencedImageSources(delta)) {
      if (copiedNames.containsKey(name)) continue;
      if (!attachmentByName.containsKey(name)) continue;
      copiedNames[name] = await _attachments.duplicate(name);
    }
    final newDelta = copiedNames.isEmpty
        ? delta
        : rewriteImageSources(delta, (src) => copiedNames[src] ?? src);

    final newId = await _db.notesDao.createNote(
      NotesCompanion.insert(
        title: Value(_copyTitle(source.title)),
        deltaJson: Value(encodeDeltaJson(newDelta)),
        plainText: Value(source.plainText),
        folderId: Value(source.folderId),
        color: Value(source.color),
      ),
    );
    for (final entry in copiedNames.entries) {
      final original = attachmentByName[entry.key]!;
      await _db.notesDao.insertAttachment(
        AttachmentsCompanion.insert(
          noteId: newId,
          fileName: entry.value,
          mimeType: Value(original.mimeType),
        ),
      );
    }
    return newId;
  }

  String _copyTitle(String title) {
    final trimmed = title.trim();
    return trimmed.isEmpty ? 'Sem título (cópia)' : '$trimmed (cópia)';
  }

  /// Registra anexos novos referenciados no delta e remove os que deixaram de existir.
  Future<void> syncAttachments(
    int noteId,
    Iterable<String> referencedFileNames,
  ) async {
    final existing = await _db.notesDao.attachmentsForNote(noteId);
    final referenced = referencedFileNames
        .where((name) => name.isNotEmpty)
        .toSet();
    final existingNames = {for (final attachment in existing) attachment.fileName};

    final missing = referenced.difference(existingNames);
    for (final fileName in missing) {
      await _db.notesDao.insertAttachment(
        AttachmentsCompanion.insert(noteId: noteId, fileName: fileName),
      );
    }

    final obsolete = existing
        .where((attachment) => !referenced.contains(attachment.fileName))
        .toList();
    if (obsolete.isEmpty) return;
    await _db.notesDao.deleteAttachments(obsolete.map((a) => a.id));
    await _cleaner.deleteUnreferenced(obsolete.map((a) => a.fileName));
  }

  /// Remove arquivos de anexos que não pertencem a nenhuma nota.
  Future<int> cleanupOrphanFiles() => _cleaner.cleanupOrphanFiles();
}
