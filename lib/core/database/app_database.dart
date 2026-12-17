import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/folders_dao.dart';
import 'daos/notes_dao.dart';
import 'daos/settings_dao.dart';

part 'app_database.g.dart';

/// Pastas hierárquicas. `parentId` nulo indica uma pasta na raiz.
/// A exclusão de uma pasta é propagada em cascata para subpastas, notas e anexos.
class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get parentId =>
      integer().nullable().references(Folders, #id, onDelete: KeyAction.cascade)();
  IntColumn get color => integer().nullable()();
  TextColumn get icon => text().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
}

/// Notas. `deltaJson` guarda o delta do flutter_quill serializado em JSON e
/// `plainText` um texto puro derivado, usado em buscas, resumos e ordenação.
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get deltaJson => text().withDefault(const Constant(''))();
  TextColumn get plainText => text().withDefault(const Constant(''))();
  IntColumn get folderId =>
      integer().nullable().references(Folders, #id, onDelete: KeyAction.cascade)();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  IntColumn get color => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
}

/// Imagens locais referenciadas pelos deltas das notas.
/// `fileName` é o nome do arquivo dentro da pasta de anexos do aplicativo.
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get noteId =>
      integer().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get fileName => text().withLength(min: 1, max: 200)();
  TextColumn get mimeType => text().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
}

/// Preferências do aplicativo no formato chave/valor.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [Folders, Notes, Attachments, Settings],
  daos: [FoldersDao, NotesDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Banco padrão do aplicativo, armazenado em `$documents/notely.sqlite`.
  AppDatabase.defaults() : super(driftDatabase(name: 'notely'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          // Necessário para que as chaves estrangeiras com ON DELETE CASCADE
          // sejam aplicadas em cada conexão.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
