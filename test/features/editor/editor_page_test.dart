import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/providers.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:notely/core/utils/delta_json_utils.dart';
import 'package:notely/features/editor/editor_page.dart';

/// Executa um teste de widget e desmonta a árvore antes das verificações
/// finais do framework, drenando timers internos (ex.: streams do Drift).
void editorTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  });
}

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late AttachmentService attachments;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('notely_editor_test');
    attachments = AttachmentService(directoryProvider: () async => tempDir);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> pumpEditor(
    WidgetTester tester, {
    int? noteId,
    int? initialFolderId,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          attachmentServiceProvider.overrideWithValue(attachments),
        ],
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          home: EditorPage(
            noteId: noteId,
            initialFolderId: initialFolderId,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<int> seedNote({
    String title = 'Nota de teste',
    String text = 'Conteúdo inicial\n',
    int? folderId,
  }) {
    return db.notesDao.createNote(
      NotesCompanion.insert(
        title: Value(title),
        deltaJson: Value(
          encodeDeltaJson([
            {'insert': text},
          ]),
        ),
        plainText: Value(text.trim()),
        folderId: Value(folderId),
      ),
    );
  }

  editorTest('carrega nota existente no editor e na barra de título',
      (tester) async {
    final noteId = await seedNote(title: 'Minha nota');

    await pumpEditor(tester, noteId: noteId);

    expect(find.byType(QuillEditor), findsOneWidget);
    expect(find.text('Minha nota'), findsOneWidget);
    expect(find.byTooltip('Favoritar'), findsOneWidget);
    expect(find.byTooltip('Fixar'), findsOneWidget);
    expect(find.byTooltip('Negrito'), findsOneWidget);
  });

  editorTest('mostra estado vazio quando a nota não existe', (tester) async {
    await pumpEditor(tester, noteId: 999);

    expect(find.text('Nota não encontrada'), findsOneWidget);
    expect(find.byType(QuillEditor), findsNothing);
  });

  editorTest('autosave persiste o título após o debounce', (tester) async {
    final noteId = await seedNote(title: 'Antigo');

    await pumpEditor(tester, noteId: noteId);
    await tester.enterText(find.byType(TextField), 'Título atualizado');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final note = await db.notesDao.getNote(noteId);
    expect(note!.title, 'Título atualizado');
  });

  editorTest('cria uma nova nota ao digitar o título', (tester) async {
    final folderId = await db.foldersDao.insertFolder(
      FoldersCompanion.insert(name: 'Pessoal'),
    );

    await pumpEditor(tester, initialFolderId: folderId);
    expect(await db.notesDao.getNote(1), isNull);

    await tester.enterText(find.byType(TextField), 'Primeira nota');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final created = await db.notesDao.getNote(1);
    expect(created, isNotNull);
    expect(created!.title, 'Primeira nota');
    expect(created.folderId, folderId);
    expect(created.plainText, '');
    expect(decodeDeltaJson(created.deltaJson), [
      {'insert': '\n'},
    ]);
  });

  editorTest('não cria nota quando o editor permanece vazio', (tester) async {
    await pumpEditor(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(await db.notesDao.getNote(1), isNull);
  });

  editorTest('botão de favorito alterna e persiste a alteração', (tester) async {
    final noteId = await seedNote();

    await pumpEditor(tester, noteId: noteId);
    await tester.tap(find.byTooltip('Favoritar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect((await db.notesDao.getNote(noteId))!.isFavorite, isTrue);
    expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);

    await tester.tap(find.byTooltip('Remover dos favoritos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect((await db.notesDao.getNote(noteId))!.isFavorite, isFalse);
  });

  editorTest('botão de fixar alterna e persiste a alteração', (tester) async {
    final noteId = await seedNote();

    await pumpEditor(tester, noteId: noteId);
    await tester.tap(find.byTooltip('Fixar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect((await db.notesDao.getNote(noteId))!.isPinned, isTrue);
    expect(find.byTooltip('Desafixar'), findsOneWidget);
  });

  editorTest('exibe o caminho da pasta no chip do topo', (tester) async {
    final folderId = await db.foldersDao.insertFolder(
      FoldersCompanion.insert(name: 'Trabalho'),
    );
    final noteId = await seedNote(folderId: folderId);

    await pumpEditor(tester, noteId: noteId);

    expect(find.text('Trabalho'), findsOneWidget);
  });
}
