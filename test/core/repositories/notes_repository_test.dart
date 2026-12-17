import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/repositories/attachment_cleaner.dart';
import 'package:notely/core/repositories/folders_repository.dart';
import 'package:notely/core/repositories/notes_repository.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:notely/core/utils/delta_json_utils.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late AttachmentService attachments;
  late NotesRepository notes;
  late FoldersRepository folders;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('notely_repo_test');
    attachments = AttachmentService(directoryProvider: () async => tempDir);
    final cleaner = AttachmentCleaner(db, attachments);
    notes = NotesRepository(db, attachments, cleaner);
    folders = FoldersRepository(db, cleaner);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<String> importFakeImage(String name) async {
    final source = File(p.join(tempDir.path, name));
    await source.writeAsBytes([1, 2, 3]);
    final imported = await attachments.importImage(sourcePath: source.path);
    await source.delete();
    return imported;
  }

  test('createNote, updateContent e getNote persistem os dados', () async {
    final folderId = await folders.createFolder(name: 'Trabalho');
    final id = await notes.createNote(
      folderId: folderId,
      title: 'Original',
      deltaJson: encodeDeltaJson([
        {'insert': 'Olá\n'},
      ]),
      plainText: 'Olá',
    );

    await notes.updateContent(
      id,
      title: 'Atualizada',
      deltaJson: encodeDeltaJson([
        {'insert': 'Novo\n'},
      ]),
      plainText: 'Novo',
    );

    final note = await notes.getNote(id);
    expect(note, isNotNull);
    expect(note!.title, 'Atualizada');
    expect(note.plainText, 'Novo');
    expect(note.folderId, folderId);
    expect(decodeDeltaJson(note.deltaJson), [
      {'insert': 'Novo\n'},
    ]);
  });

  test('propriedades da nota podem ser alteradas', () async {
    final id = await notes.createNote(title: 'Nota');

    await notes.setFavorite(id, true);
    await notes.setPinned(id, true);
    await notes.setColor(id, 0xFFFDD835);
    await notes.setTitle(id, 'Novo título');

    final note = await notes.getNote(id);
    expect(note!.isFavorite, isTrue);
    expect(note.isPinned, isTrue);
    expect(note.color, 0xFFFDD835);
    expect(note.title, 'Novo título');
  });

  test('syncAttachments registra novos anexos e remove os obsoletos', () async {
    final id = await notes.createNote(title: 'Com imagens');
    final first = await importFakeImage('a.jpg');
    final second = await importFakeImage('b.png');

    await notes.syncAttachments(id, [first, second]);
    expect(
      (await db.notesDao.attachmentsForNote(id)).map((a) => a.fileName).toSet(),
      {first, second},
    );

    await notes.syncAttachments(id, [second]);
    expect(
      (await db.notesDao.attachmentsForNote(id)).map((a) => a.fileName).toSet(),
      {second},
    );
    expect(await attachments.exists(first), isFalse);
    expect(await attachments.exists(second), isTrue);
  });

  test('duplicateNote copia título, conteúdo e imagens locais', () async {
    final fileName = await importFakeImage('foto.jpg');
    final delta = [
      {'insert': 'Texto\n'},
      {
        'insert': {'image': fileName},
      },
    ];
    final sourceId = await notes.createNote(
      title: 'Viagem',
      deltaJson: encodeDeltaJson(delta),
      plainText: 'Texto',
    );
    await notes.syncAttachments(sourceId, [fileName]);

    final copyId = await notes.duplicateNote(sourceId);

    expect(copyId, isNotNull);
    final copy = (await notes.getNote(copyId!))!;
    expect(copy.title, 'Viagem (cópia)');
    expect(copy.plainText, 'Texto');

    final copiedSources = referencedImageSourcesFromJson(copy.deltaJson);
    expect(copiedSources, hasLength(1));
    expect(copiedSources.single, isNot(fileName));
    expect(await attachments.exists(copiedSources.single), isTrue);

    final copyAttachments = await db.notesDao.attachmentsForNote(copyId);
    expect(copyAttachments.map((a) => a.fileName).toList(), copiedSources);
  });

  test('duplicateNote retorna null para nota inexistente', () async {
    expect(await notes.duplicateNote(999), isNull);
  });

  test('deleteNotes remove notas em cascata e apaga arquivos órfãos', () async {
    final keptImage = await importFakeImage('mantida.jpg');
    final sharedImage = await importFakeImage('compartilhada.jpg');
    final exclusiveImage = await importFakeImage('exclusiva.jpg');

    final keptId = await notes.createNote(title: 'Mantida');
    await notes.syncAttachments(keptId, [keptImage, sharedImage]);

    final removedId = await notes.createNote(title: 'Removida');
    await notes.syncAttachments(removedId, [sharedImage, exclusiveImage]);

    final deleted = await notes.deleteNotes([removedId]);

    expect(deleted, 1);
    expect(await notes.getNote(removedId), isNull);
    expect(await attachments.exists(exclusiveImage), isFalse);
    expect(await attachments.exists(sharedImage), isTrue);
    expect(await attachments.exists(keptImage), isTrue);
  });

  test('cleanupOrphanFiles remove apenas arquivos sem referência', () async {
    final referenced = await importFakeImage('ref.jpg');
    final orphan = await importFakeImage('orfa.jpg');
    final id = await notes.createNote(title: 'Nota');
    await notes.syncAttachments(id, [referenced]);

    final removed = await notes.cleanupOrphanFiles();

    expect(removed, 1);
    expect(await attachments.exists(referenced), isTrue);
    expect(await attachments.exists(orphan), isFalse);
  });
}
