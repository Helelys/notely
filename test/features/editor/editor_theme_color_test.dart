import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notely/app/theme.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/models/note_summary.dart';
import 'package:notely/core/providers.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:notely/core/utils/delta_json_utils.dart';
import 'package:notely/features/editor/editor_page.dart';
import 'package:notely/features/editor/editor_styles.dart';
import 'package:notely/shared/note_colors.dart';
import 'package:notely/shared/widgets/note_card.dart';

/// Cor do fallback de erro do `WidgetsApp` (o antigo texto vermelho).
const Color errorRed = Color(0xD0FF0000);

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

Color? _scaffoldBackground(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;

Set<Color> _editorTextColors(WidgetTester tester) {
  final colors = <Color>{};
  void visit(InlineSpan span) {
    final color = span.style?.color;
    if (color != null) colors.add(color);
    if (span is TextSpan && span.children != null) {
      for (final child in span.children!) {
        visit(child);
      }
    }
  }

  for (final richText in tester.widgetList<RichText>(
    find.descendant(
      of: find.byType(QuillEditor),
      matching: find.byType(RichText),
    ),
  )) {
    visit(richText.text);
  }
  return colors;
}

Future<void> _pickNoteColor(WidgetTester tester, String label) async {
  await tester.tap(
    find.byWidgetPredicate((widget) => widget is PopupMenuButton),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.tap(find.text('Cor da nota'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

int _colorValue(String name) =>
    noteColorOptions.firstWhere((option) => option.name == name).value;

NoteSummary _summary({int? color}) {
  final now = DateTime(2026, 1, 1);
  return NoteSummary(
    id: 1,
    title: 'Nota colorida',
    excerpt: 'Resumo',
    folderId: null,
    isFavorite: false,
    isPinned: false,
    color: color,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late AttachmentService attachments;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('notely_theme_test');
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
    Brightness brightness = Brightness.light,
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
          theme: buildAppTheme(brightness),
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
    String text = 'Conteudo inicial\n',
    int? color,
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
        color: Value(color),
      ),
    );
  }

  group('estilos do editor', () {
    test('tema define cursor e selecao coerentes com a paleta', () {
      for (final brightness in Brightness.values) {
        final theme = buildAppTheme(brightness);
        expect(theme.textSelectionTheme.cursorColor, theme.colorScheme.primary);
        expect(theme.textSelectionTheme.selectionHandleColor,
            theme.colorScheme.primary);
        expect(theme.textSelectionTheme.selectionColor, isNotNull);
      }
    });

    testWidgets('paleta do editor segue o tema claro e escuro', (tester) async {
      Future<DefaultStyles> stylesFor(Brightness brightness) async {
        late DefaultStyles styles;
        await tester.pumpWidget(
          MaterialApp(
            themeAnimationDuration: Duration.zero,
            theme: buildAppTheme(brightness),
            home: Builder(
              builder: (context) {
                styles = buildEditorDefaultStyles(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();
        return styles;
      }

      final light = await stylesFor(Brightness.light);
      final dark = await stylesFor(Brightness.dark);

      expect(light.paragraph!.style.color, const Color(0xFF252525));
      expect(dark.paragraph!.style.color, const Color(0xFFE6E6E6));
      expect(light.color, const Color(0xFF252525));
      expect(dark.color, const Color(0xFFE6E6E6));

      for (final styles in [light, dark]) {
        final colors = <Color?>[
          styles.h1!.style.color,
          styles.h2!.style.color,
          styles.h3!.style.color,
          styles.lists!.style.color,
          styles.quote!.style.color,
          styles.placeHolder!.style.color,
          styles.code!.style.color,
        ];
        expect(colors.every((color) => color != null), isTrue);
        expect(colors, isNot(contains(errorRed)));
      }

      final lightScheme = buildAppTheme(Brightness.light).colorScheme;
      expect(light.link!.color, lightScheme.primary);
      expect(
        (light.quote!.decoration!.border! as Border).left.color,
        lightScheme.outlineVariant,
      );
    });
  });

  group('texto do editor', () {
    editorTest('tema claro renderiza o texto em #252525 (sem vermelho)',
        (tester) async {
      final noteId = await seedNote();

      await pumpEditor(tester, noteId: noteId);

      final colors = _editorTextColors(tester);
      expect(colors, contains(editorTextColorLight));
      expect(colors, isNot(contains(errorRed)));
    });

    editorTest('tema escuro renderiza o texto em #E6E6E6 (sem vermelho)',
        (tester) async {
      final noteId = await seedNote();

      await pumpEditor(tester, noteId: noteId, brightness: Brightness.dark);

      final colors = _editorTextColors(tester);
      expect(colors, contains(editorTextColorDark));
      expect(colors, isNot(contains(errorRed)));
    });

    editorTest('nota existente mantém cores aplicadas manualmente no delta',
        (tester) async {
      final noteId = await db.notesDao.createNote(
        NotesCompanion.insert(
          title: const Value('Formatada'),
          deltaJson: Value(
            encodeDeltaJson([
              {
                'insert': 'Destaque',
                'attributes': {'color': '#1E88E5'},
              },
              {'insert': '\n'},
            ]),
          ),
          plainText: const Value('Destaque'),
        ),
      );

      await pumpEditor(tester, noteId: noteId);

      final colors = _editorTextColors(tester);
      expect(colors, contains(const Color(0xFF1E88E5)));
      expect(colors, contains(editorTextColorLight));
    });
  });

  group('persistência da cor da nota', () {
    test('createNote grava a cor e setColor limpa e restaura', () async {
      final id = await db.notesDao.createNote(
        NotesCompanion.insert(
          title: const Value('Colorida'),
          color: const Value(0xFFE1EEFF),
        ),
      );

      expect((await db.notesDao.getNote(id))!.color, 0xFFE1EEFF);

      await db.notesDao.setColor(id, null);
      expect((await db.notesDao.getNote(id))!.color, isNull);

      await db.notesDao.setColor(id, 0xFFEDE4FF);
      expect((await db.notesDao.getNote(id))!.color, 0xFFEDE4FF);

      final summaries = await db.notesDao.watchSummaries().first;
      expect(summaries.single.color, 0xFFEDE4FF);
    });
  });

  group('cor da nota no editor', () {
    editorTest('selecionar cor aplica na hora, persiste e mantem ao reabrir',
        (tester) async {
      final noteId = await seedNote();

      await pumpEditor(tester, noteId: noteId);
      expect(_scaffoldBackground(tester), isNull);

      final azul = _colorValue('Azul');
      await _pickNoteColor(tester, 'Azul');
      await tester.pump(const Duration(milliseconds: 50));

      expect((await db.notesDao.getNote(noteId))!.color, azul);
      expect(
        _scaffoldBackground(tester),
        noteCardBackground(color: azul, brightness: Brightness.light),
      );

      // Reabre a nota do zero.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await pumpEditor(tester, noteId: noteId);

      expect(
        _scaffoldBackground(tester),
        noteCardBackground(color: azul, brightness: Brightness.light),
      );
    });

    editorTest('nota nova guarda a cor e a grava junto com o conteudo',
        (tester) async {
      await pumpEditor(tester);
      expect(await db.notesDao.getNote(1), isNull);

      final verde = _colorValue('Verde');
      await _pickNoteColor(tester, 'Verde');
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        _scaffoldBackground(tester),
        noteCardBackground(color: verde, brightness: Brightness.light),
      );
      expect(await db.notesDao.getNote(1), isNull);

      await tester.enterText(find.byType(TextField), 'Nota verde');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final created = await db.notesDao.getNote(1);
      expect(created, isNotNull);
      expect(created!.color, verde);
    });

    editorTest('cor salva aparece no tema escuro e volta ao padrao',
        (tester) async {
      final roxo = _colorValue('Roxo');
      final noteId = await seedNote(color: roxo);

      await pumpEditor(tester, noteId: noteId, brightness: Brightness.dark);
      expect(
        _scaffoldBackground(tester),
        noteCardBackground(color: roxo, brightness: Brightness.dark),
      );

      await _pickNoteColor(tester, 'Padrão');
      await tester.pump(const Duration(milliseconds: 50));

      expect((await db.notesDao.getNote(noteId))!.color, isNull);
      expect(_scaffoldBackground(tester), isNull);
    });
  });

  group('listagem de notas', () {
    testWidgets('cartao usa a cor salva e a aparencia padrao sem cor',
        (tester) async {
      for (final brightness in Brightness.values) {
        Future<Set<Color?>> pumpCard(NoteSummary note) async {
          await tester.pumpWidget(
            MaterialApp(
              themeAnimationDuration: Duration.zero,
              theme: buildAppTheme(brightness),
              home: Scaffold(
                body: NoteCard(
                  note: note,
                  onTap: () {},
                  onAction: (_) {},
                ),
              ),
            ),
          );
          await tester.pump();
          return tester
              .widgetList<Material>(find.byType(Material))
              .map((material) => material.color)
              .toSet();
        }

        final colored = await pumpCard(_summary(color: 0xFFE1EEFF));
        expect(
          colored,
          contains(
            noteCardBackground(color: 0xFFE1EEFF, brightness: brightness),
          ),
        );

        final plain = await pumpCard(_summary());
        expect(
          plain,
          contains(noteCardBackground(color: null, brightness: brightness)),
        );
      }
    });
  });
}

