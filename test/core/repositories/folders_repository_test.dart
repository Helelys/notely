import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/repositories/attachment_cleaner.dart';
import 'package:notely/core/repositories/folders_repository.dart';
import 'package:notely/core/repositories/notes_repository.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late AttachmentService attachments;
  late NotesRepository notes;
  late FoldersRepository folders;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('notely_folders_test');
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

  test('createFolder, renameFolder e setFolderAppearance', () async {
    final parentId = await folders.createFolder(name: '  Pessoal  ');
    final childId = await folders.createFolder(
      name: 'Receitas',
      parentId: parentId,
      color: 0xFF90CAF9,
      icon: 'restaurant',
    );

    await folders.renameFolder(childId, '  Doces  ');
    await folders.setFolderAppearance(childId, color: 0xFFA5D6A7, icon: 'cake');

    final child = await folders.getFolder(childId);
    expect(child, isNotNull);
    expect(child!.name, 'Doces');
    expect(child.parentId, parentId);
    expect(child.color, 0xFFA5D6A7);
    expect(child.icon, 'cake');
    expect((await folders.getFolder(parentId))!.name, 'Pessoal');
  });

  test('moveFolder altera o pai e bloqueia ciclos', () async {
    final rootId = await folders.createFolder(name: 'Raiz');
    final childId = await folders.createFolder(name: 'Filha', parentId: rootId);
    final otherId = await folders.createFolder(name: 'Outra');

    await folders.moveFolder(childId, otherId);
    expect((await folders.getFolder(childId))!.parentId, otherId);

    await expectLater(
      folders.moveFolder(otherId, childId),
      throwsA(isA<FolderCycleException>()),
    );
    await expectLater(
      folders.moveFolder(childId, childId),
      throwsA(isA<FolderCycleException>()),
    );

    await folders.moveFolder(childId, null);
    expect((await folders.getFolder(childId))!.parentId, isNull);
  });

  test('deletionImpact contabiliza subpastas, notas e imagens', () async {
    final rootId = await folders.createFolder(name: 'Projeto');
    final childId = await folders.createFolder(name: 'Anexos', parentId: rootId);
    final noteInRoot = await notes.createNote(folderId: rootId, title: 'Raiz');
    final noteInChild = await notes.createNote(folderId: childId, title: 'Filha');
    await notes.createNote(title: 'Sem pasta');

    final source = File(p.join(tempDir.path, 'img.jpg'));
    await source.writeAsBytes([1]);
    final image = await attachments.importImage(sourcePath: source.path);
    await source.delete();
    await notes.syncAttachments(noteInRoot, [image]);

    final impact = await folders.deletionImpact(rootId);

    expect(impact.folderIds, {rootId, childId});
    expect(impact.folderCount, 2);
    expect(impact.descendantFolderCount, 1);
    expect(impact.noteIds.toSet(), {noteInRoot, noteInChild});
    expect(impact.noteCount, 2);
    expect(impact.attachmentFileNames, [image]);
    expect(impact.imageCount, 1);
    expect(await notes.getNote(noteInRoot), isNotNull);
  });

  test('deleteFolder remove subpastas, notas em cascata e arquivos órfãos', () async {
    final rootId = await folders.createFolder(name: 'Projeto');
    final childId = await folders.createFolder(name: 'Anexos', parentId: rootId);
    final noteId = await notes.createNote(folderId: childId, title: 'Nota');
    final survivorId = await notes.createNote(title: 'Sobrevive');

    final source = File(p.join(tempDir.path, 'img.jpg'));
    await source.writeAsBytes([1]);
    final image = await attachments.importImage(sourcePath: source.path);
    await source.delete();
    await notes.syncAttachments(noteId, [image]);

    final impact = await folders.deleteFolder(rootId);

    expect(impact.folderIds, {rootId, childId});
    expect(await folders.getFolder(rootId), isNull);
    expect(await folders.getFolder(childId), isNull);
    expect(await notes.getNote(noteId), isNull);
    expect(await notes.getNote(survivorId), isNotNull);
    expect(await db.notesDao.attachmentsForNote(noteId), isEmpty);
    expect(await attachments.exists(image), isFalse);
  });
}
