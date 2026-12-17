import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/domain/search_matcher.dart';
import 'package:notely/core/models/note_summary.dart';

SearchDoc _doc({
  required int id,
  required String title,
  String plainText = '',
  DateTime? updatedAt,
}) {
  final stamp = updatedAt ?? DateTime(2024, 1, id);
  return SearchDoc(
    id: id,
    title: title,
    plainText: plainText,
    folderId: null,
    isFavorite: false,
    isPinned: false,
    color: null,
    createdAt: stamp,
    updatedAt: stamp,
  );
}

void main() {
  test('normalizeForSearch remove acentos e converte para minúsculas', () {
    expect(normalizeForSearch('Álbum de FOTOS — Ação'), 'album de fotos — acao');
  });

  test('matchesQuery ignora acentos, caixa e exige todos os termos', () {
    expect(
      matchesQuery(
        query: 'reuniao equipe',
        title: 'Reunião',
        plainText: 'Pauta da EQUIPE semanal',
      ),
      isTrue,
    );
    expect(
      matchesQuery(query: 'reuniao cliente', title: 'Reunião', plainText: 'equipe'),
      isFalse,
    );
  });

  test('matchesQuery com consulta vazia casa com tudo', () {
    expect(matchesQuery(query: '   ', title: 'Qualquer', plainText: ''), isTrue);
  });

  test('searchDocs retorna vazio para consulta vazia', () {
    expect(searchDocs([_doc(id: 1, title: 'Nota')], '  '), isEmpty);
  });

  test('searchDocs prioriza títulos e depois notas editadas recentemente', () {
    final docs = [
      _doc(
        id: 1,
        title: 'Compras',
        plainText: 'lista de mercado',
        updatedAt: DateTime(2024, 3, 1),
      ),
      _doc(
        id: 2,
        title: 'Mercado',
        plainText: 'ir ao mercado',
        updatedAt: DateTime(2024, 1, 1),
      ),
      _doc(
        id: 3,
        title: 'Mercado semanal',
        plainText: '',
        updatedAt: DateTime(2024, 2, 1),
      ),
    ];

    final results = searchDocs(docs, 'mercado');

    expect(results.map((doc) => doc.id).toList(), [3, 2, 1]);
  });

  test('searchDocs desempata por id decrescente', () {
    final sameDate = DateTime(2024, 5, 1);
    final docs = [
      _doc(id: 1, title: 'Alvo', updatedAt: sameDate),
      _doc(id: 2, title: 'Alvo', updatedAt: sameDate),
    ];

    expect(searchDocs(docs, 'alvo').map((doc) => doc.id).toList(), [2, 1]);
  });
}
