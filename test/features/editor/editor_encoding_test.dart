import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/providers.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:notely/features/editor/editor_page.dart';

const String _sampleWords =
    'Anotações Configurações Organização Coração Informações Edição '
    'Português Você';
const String _sampleEmojis = '😀 📚 ✅ ❤️ 🇧🇷';

/// Verdadeiro quando [text] tem o padrão de UTF-8 lido como Latin-1/CP1252:
/// um byte inicial (C3, C2, E2 ou F0) seguido de caractere de continuação
/// (ou dos símbolos que o Windows-1252 mapeia nessa faixa).
bool _hasMojibake(String text) {
  final units = text.codeUnits;
  for (var i = 0; i < units.length - 1; i++) {
    final current = units[i];
    final next = units[i + 1];
    final isContinuation = next >= 0x0080 && next <= 0x00BF;
    if ((current == 0x00C3 || current == 0x00C2) && isContinuation) {
      return true;
    }
    if (current == 0x00E2 && next == 0x20AC) return true;
    if (current == 0x00F0 && (next == 0x0178 || isContinuation)) return true;
  }
  return false;
}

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
    tempDir = await Directory.systemTemp.createTemp('notely_encoding_editor');
    attachments = AttachmentService(directoryProvider: () async => tempDir);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> pumpEditor(WidgetTester tester, {int? noteId}) async {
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
          home: EditorPage(noteId: noteId),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> flushAutosave(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  editorTest(
    'digita acentos e emojis, salva, fecha, reabre e edita sem corromper',
    (tester) async {
      await pumpEditor(tester);
      expect(await db.notesDao.getNote(1), isNull);

      // Cria a nota digitando título e conteúdo, como no fluxo real.
      await tester.enterText(find.byType(TextField), 'Anotações');
      final controller = tester
          .widget<QuillEditor>(find.byType(QuillEditor))
          .controller;
      controller.replaceText(
        0,
        0,
        '$_sampleWords\n$_sampleEmojis\n',
        null,
      );
      await flushAutosave(tester);

      final created = await db.notesDao.getNote(1);
      expect(created, isNotNull);
      expect(created!.title, 'Anotações');
      expect(created.plainText, '$_sampleWords\n$_sampleEmojis');
      expect(_hasMojibake(created.title), isFalse);
      expect(_hasMojibake(created.plainText), isFalse);
      expect(_hasMojibake(created.deltaJson), isFalse);

      // Fecha o editor e reabre a nota a partir do banco.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await pumpEditor(tester, noteId: 1);

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Anotações',
      );
      var reopened = tester
          .widget<QuillEditor>(find.byType(QuillEditor))
          .controller;
      expect(
        reopened.document.toPlainText().trim(),
        '$_sampleWords\n$_sampleEmojis',
      );

      // Edita a nota existente e confirma que nada foi corrompido.
      await tester.enterText(find.byType(TextField), 'Edição — Português');
      reopened = tester
          .widget<QuillEditor>(find.byType(QuillEditor))
          .controller;
      final textLength = reopened.plainTextEditingValue.text.length;
      reopened.replaceText(
        textLength - 1,
        0,
        '\nVocê editou: Informações ✅',
        null,
      );
      await flushAutosave(tester);

      final edited = await db.notesDao.getNote(1);
      expect(edited!.title, 'Edição — Português');
      expect(edited.plainText, contains('Anotações'));
      expect(edited.plainText, contains('Coração'));
      expect(edited.plainText, contains('Você editou: Informações ✅'));
      expect(_hasMojibake(edited.title), isFalse);
      expect(_hasMojibake(edited.plainText), isFalse);
      expect(_hasMojibake(edited.deltaJson), isFalse);
    },
  );
}
