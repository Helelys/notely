import 'package:drift/drift.dart';

import '../../models/note_summary.dart';
import '../app_database.dart';

part 'notes_dao.g.dart';

@DriftAccessor(tables: [Notes, Attachments])
class NotesDao extends DatabaseAccessor<AppDatabase> with _$NotesDaoMixin {
  NotesDao(super.db);

  static const String _summaryColumns =
      'id, title, substr(plain_text, 1, 400) AS excerpt, folder_id, '
      'is_favorite, is_pinned, color, created_at, updated_at';

  static const String _summaryOrder =
      'is_pinned DESC, updated_at DESC, id DESC';

  Stream<List<NoteSummary>> watchSummaries() {
    return customSelect(
      'SELECT $_summaryColumns FROM notes ORDER BY $_summaryOrder',
      readsFrom: {notes},
    ).watch().map(
          (rows) => rows.map(NoteSummary.fromRow).toList(growable: false),
        );
  }

  Stream<List<SearchDoc>> watchSearchDocs() {
    return customSelect(
      'SELECT id, title, plain_text, folder_id, is_favorite, is_pinned, color, '
      'created_at, updated_at FROM notes ORDER BY $_summaryOrder',
      readsFrom: {notes},
    ).watch().map(
          (rows) => rows.map(SearchDoc.fromRow).toList(growable: false),
        );
  }

  Future<Note?> getNote(int id) {
    return (select(notes)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> createNote(NotesCompanion companion) {
    return into(notes).insert(companion);
  }

  Future<int> insertNoteWithId(NotesCompanion companion) {
    return into(notes).insert(companion);
  }

  Future<void> updateContent(
    int id, {
    required String title,
    required String deltaJson,
    required String plainText,
    DateTime? updatedAt,
  }) {
    return (update(notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        deltaJson: Value(deltaJson),
        plainText: Value(plainText),
        updatedAt: Value(updatedAt ?? DateTime.now()),
      ),
    );
  }

  Future<void> setFavorite(int id, bool value) {
    return (update(notes)..where((t) => t.id.equals(id)))
        .write(NotesCompanion(isFavorite: Value(value)));
  }

  Future<void> setPinned(int id, bool value) {
    return (update(notes)..where((t) => t.id.equals(id)))
        .write(NotesCompanion(isPinned: Value(value)));
  }

  Future<void> setColor(int id, int? color) {
    return (update(notes)..where((t) => t.id.equals(id)))
        .write(NotesCompanion(color: Value(color)));
  }

  Future<void> setTitle(int id, String title, {DateTime? updatedAt}) {
    return (update(notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        updatedAt: Value(updatedAt ?? DateTime.now()),
      ),
    );
  }

  Future<void> moveNotes(Iterable<int> ids, int? folderId) {
    final idList = ids.toList();
    if (idList.isEmpty) return Future.value();
    return (update(notes)..where((t) => t.id.isIn(idList)))
        .write(NotesCompanion(folderId: Value(folderId)));
  }

  Future<int> deleteNotes(Iterable<int> ids) {
    final idList = ids.toList();
    if (idList.isEmpty) return Future.value(0);
    return (delete(notes)..where((t) => t.id.isIn(idList))).go();
  }

  Future<List<int>> noteIdsInFolders(Iterable<int> folderIds) async {
    final idList = folderIds.toList();
    if (idList.isEmpty) return const [];
    final query = selectOnly(notes)
      ..addColumns([notes.id])
      ..where(notes.folderId.isIn(idList));
    final rows = await query.get();
    return rows.map((row) => row.read(notes.id)!).toList();
  }

  Future<List<Attachment>> attachmentsForNote(int noteId) {
    return (select(attachments)..where((t) => t.noteId.equals(noteId))).get();
  }

  Future<List<Attachment>> attachmentsForNotes(Iterable<int> noteIds) async {
    final idList = noteIds.toList();
    if (idList.isEmpty) return const [];
    return (select(attachments)..where((t) => t.noteId.isIn(idList))).get();
  }

  Future<int> insertAttachment(AttachmentsCompanion companion) {
    return into(attachments).insert(companion);
  }

  Future<int> deleteAttachments(Iterable<int> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) return 0;
    return (delete(attachments)..where((t) => t.id.isIn(idList))).go();
  }

  /// Retorna o subconjunto de [names] que ainda está referenciado por algum anexo.
  Future<Set<String>> referencedFileNames(Iterable<String> names) async {
    final nameList = names.toSet().toList();
    if (nameList.isEmpty) return const {};
    final query = selectOnly(attachments, distinct: true)
      ..addColumns([attachments.fileName])
      ..where(attachments.fileName.isIn(nameList));
    final rows = await query.get();
    return rows.map((row) => row.read(attachments.fileName)!).toSet();
  }

  /// Nomes de todos os anexos registrados no banco.
  Future<Set<String>> allAttachmentFileNames() async {
    final query = selectOnly(attachments, distinct: true)
      ..addColumns([attachments.fileName]);
    final rows = await query.get();
    return rows.map((row) => row.read(attachments.fileName)!).toSet();
  }

  Future<List<Attachment>> allAttachments() => select(attachments).get();

  /// Quantidade total de anexos registrados (usada na tela de configurações).
  Stream<int> watchAttachmentCount() {
    return customSelect(
      'SELECT COUNT(*) AS total FROM attachments',
      readsFrom: {attachments},
    ).watchSingle().map((row) => row.read<int>('total'));
  }
}
