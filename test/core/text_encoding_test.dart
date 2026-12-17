import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/domain/search_matcher.dart';
import 'package:notely/core/repositories/attachment_cleaner.dart';
import 'package:notely/core/repositories/folders_repository.dart';
import 'package:notely/core/repositories/notes_repository.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:notely/core/utils/delta_json_utils.dart';

/// Palavras de validação da acentuação em português.
const String sampleWords =
    'Anotações Configurações Organização Coração Informações Edição '
    'Português Você';

/// Emojis e símbolos usados na validação.
const String sampleEmojis = '😀 📚 ✅ ❤️ 🇧🇷';

/// Verdadeiro quando [text] tem o padrão de UTF-8 lido como Latin-1/CP1252:
/// um byte inicial (C3, C2, E2 ou F0) seguido de caractere de continuação
/// (ou dos símbolos que o Windows-1252 mapeia nessa faixa).
bool hasMojibake(String text) {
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

void main() {
  group('arquivos-fonte', () {
    test('lib e test são UTF-8 sem BOM e sem dupla codificação', () {
      final files = <File>[
        ...Directory('lib').listSync(recursive: true).whereType<File>(),
        ...Directory('test').listSync(recursive: true).whereType<File>(),
      ].where((file) => file.path.endsWith('.dart')).toList();

      expect(files, isNotEmpty);
      final problems = <String>[];
      for (final file in files) {
        final bytes = file.readAsBytesSync();
        if (bytes.length >= 3 &&
            bytes[0] == 0xEF &&
            bytes[1] == 0xBB &&
            bytes[2] == 0xBF) {
          problems.add('${file.path}: começa com BOM UTF-8');
          continue;
        }
        final String text;
        try {
          text = utf8.decode(bytes);
        } on FormatException {
          problems.add('${file.path}: contém bytes fora do UTF-8');
          continue;
        }
        if (hasMojibake(text)) {
          problems.add('${file.path}: contém dupla codificação');
        }
        if (text.contains('\uFFFD')) {
          problems.add('${file.path}: contém caractere de substituição');
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  });

  group('persistência de texto', () {
    late AppDatabase db;
    late Directory tempDir;
    late AttachmentService attachments;
    late NotesRepository notes;
    late FoldersRepository folders;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('notely_encoding_test');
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

    test(
      'pasta, título e conteúdo com acentos e emojis sobrevivem ao ciclo '
      'salvar, ler e editar',
      () async {
        final folderId = await folders.createFolder(name: 'Organização');
        final delta = <Map<String, dynamic>>[
          {'insert': '$sampleWords\n'},
          {'insert': '$sampleEmojis\n'},
        ];
        final id = await notes.createNote(
          folderId: folderId,
          title: 'Anotações',
          deltaJson: encodeDeltaJson(delta),
          plainText: '$sampleWords\n$sampleEmojis',
        );

        final folder = await db.foldersDao.getById(folderId);
        expect(folder!.name, 'Organização');

        final saved = await notes.getNote(id);
        expect(saved!.title, 'Anotações');
        expect(saved.plainText, '$sampleWords\n$sampleEmojis');
        expect(decodeDeltaJson(saved.deltaJson), delta);
        expect(hasMojibake(saved.title), isFalse);
        expect(hasMojibake(saved.plainText), isFalse);
        expect(hasMojibake(saved.deltaJson), isFalse);

        final summaries = await db.notesDao.watchSummaries().first;
        expect(summaries.single.title, 'Anotações');
        expect(summaries.single.excerpt, contains('Anotações'));
        expect(summaries.single.excerpt, contains('Configurações'));

        await notes.updateContent(
          id,
          title: 'Edição — Português',
          deltaJson: encodeDeltaJson([
            {
              'insert': 'Você editou: Informações, Coração e Configurações.\n',
            },
            {'insert': '$sampleEmojis\n'},
          ]),
          plainText:
              'Você editou: Informações, Coração e Configurações.\n$sampleEmojis',
        );

        final edited = await notes.getNote(id);
        expect(edited!.title, 'Edição — Português');
        expect(edited.plainText, contains('Você editou: Informações'));
        expect(edited.plainText, contains('Coração'));
        expect(edited.plainText, contains('Configurações'));
        expect(edited.plainText, contains('😀'));
        expect(hasMojibake(edited.title), isFalse);
        expect(hasMojibake(edited.plainText), isFalse);

        // A busca continua ignorando os acentos do conteúdo digitado.
        expect(
          matchesQuery(
            query: 'informacoes coracao',
            title: edited.title,
            plainText: edited.plainText,
          ),
          isTrue,
        );
      },
    );
  });
}
