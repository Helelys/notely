import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../domain/folder_tree.dart';
import 'attachment_cleaner.dart';

/// Lançada ao tentar mover uma pasta para dentro de si mesma ou de uma subpasta.
class FolderCycleException implements Exception {
  const FolderCycleException();

  @override
  String toString() =>
      'Uma pasta não pode ser movida para dentro de si mesma ou de uma subpasta.';
}

/// Resumo do que será excluído junto com uma pasta.
class FolderDeletionImpact {
  const FolderDeletionImpact({
    required this.folderIds,
    required this.noteIds,
    required this.attachmentFileNames,
  });

  /// Inclui a própria pasta e todas as subpastas.
  final Set<int> folderIds;
  final List<int> noteIds;
  final List<String> attachmentFileNames;

  int get folderCount => folderIds.length;
  int get descendantFolderCount => folderIds.length - 1;
  int get noteCount => noteIds.length;
  int get imageCount => attachmentFileNames.length;
}

/// Operações de pastas: CRUD, hierarquia e exclusão em cascata.
class FoldersRepository {
  FoldersRepository(this._db, this._cleaner);

  final AppDatabase _db;
  final AttachmentCleaner _cleaner;

  Stream<List<Folder>> watchFolders() => _db.foldersDao.watchAll();

  Future<List<Folder>> getAll() => _db.foldersDao.getAll();

  Stream<Folder?> watchFolder(int id) => _db.foldersDao.watchById(id);

  Future<Folder?> getFolder(int id) => _db.foldersDao.getById(id);

  Future<int> createFolder({
    required String name,
    int? parentId,
    int? color,
    String? icon,
  }) {
    final now = DateTime.now();
    return _db.foldersDao.insertFolder(
      FoldersCompanion.insert(
        name: name.trim(),
        parentId: Value(parentId),
        color: Value(color),
        icon: Value(icon),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> renameFolder(int id, String name) {
    return _db.foldersDao.writeFolder(
      id,
      FoldersCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setFolderAppearance(int id, {int? color, String? icon}) {
    return _db.foldersDao.writeFolder(
      id,
      FoldersCompanion(
        color: Value(color),
        icon: Value(icon),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Move a pasta de lugar, impedindo ciclos na hierarquia.
  Future<void> moveFolder(int folderId, int? newParentId) async {
    final folders = await _db.foldersDao.getAll();
    if (!canMoveFolder(folders, folderId: folderId, newParentId: newParentId)) {
      throw const FolderCycleException();
    }
    await _db.foldersDao.writeFolder(
      folderId,
      FoldersCompanion(
        parentId: Value(newParentId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Calcula o que será removido ao excluir a pasta (sem excluir).
  Future<FolderDeletionImpact> deletionImpact(int folderId) async {
    final folders = await _db.foldersDao.getAll();
    final subtree = folderSubtreeIds(folders, folderId);
    final noteIds = await _db.notesDao.noteIdsInFolders(subtree);
    final attachments = await _db.notesDao.attachmentsForNotes(noteIds);
    return FolderDeletionImpact(
      folderIds: subtree,
      noteIds: noteIds,
      attachmentFileNames: attachments.map((a) => a.fileName).toList(),
    );
  }

  /// Exclui a pasta, suas subpastas e todas as notas contidas (cascata),
  /// apagando em seguida as imagens que ficaram órfãs.
  Future<FolderDeletionImpact> deleteFolder(int folderId) async {
    final impact = await deletionImpact(folderId);
    await _db.foldersDao.deleteFolder(folderId);
    await _cleaner.deleteUnreferenced(impact.attachmentFileNames);
    return impact;
  }
}
