import 'package:drift/drift.dart';

import '../app_database.dart';

part 'folders_dao.g.dart';

@DriftAccessor(tables: [Folders])
class FoldersDao extends DatabaseAccessor<AppDatabase> with _$FoldersDaoMixin {
  FoldersDao(super.db);

  Stream<List<Folder>> watchAll() {
    return (select(folders)
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .watch();
  }

  Future<List<Folder>> getAll() {
    return (select(folders)
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .get();
  }

  Stream<Folder?> watchById(int id) {
    return (select(folders)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Folder?> getById(int id) {
    return (select(folders)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertFolder(FoldersCompanion companion) {
    return into(folders).insert(companion);
  }

  Future<bool> updateFolder(Folder folder) {
    return update(folders).replace(folder);
  }

  Future<void> writeFolder(int id, FoldersCompanion companion) {
    return (update(folders)..where((t) => t.id.equals(id))).write(companion);
  }

  Future<int> deleteFolder(int id) {
    return (delete(folders)..where((t) => t.id.equals(id))).go();
  }
}
