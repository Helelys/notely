import '../models/note_summary.dart';

const String _accentsFrom = 'áàâãäéèêëíìîïóòôõöúùûüçñýÿ';
const String _accentsTo = 'aaaaaeeeeiiiiooooouuuucnyy';

/// Normaliza texto para comparação: minúsculas e sem acentos.
String normalizeForSearch(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final index = _accentsFrom.indexOf(char);
    buffer.write(index >= 0 ? _accentsTo[index] : char);
  }
  return buffer.toString();
}

List<String> _termsOf(String query) {
  return normalizeForSearch(query)
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList(growable: false);
}

/// Verdadeiro quando todos os termos da consulta aparecem no título ou no texto.
bool matchesQuery({
  required String query,
  required String title,
  required String plainText,
}) {
  final terms = _termsOf(query);
  if (terms.isEmpty) return true;
  final haystack = '${normalizeForSearch(title)}\n${normalizeForSearch(plainText)}';
  return terms.every(haystack.contains);
}

int _titleRank(SearchDoc doc, List<String> terms) {
  final title = normalizeForSearch(doc.title);
  final matchesTitle = terms.isNotEmpty && terms.every(title.contains);
  return matchesTitle ? 0 : 1;
}

/// Filtra e ordena documentos: primeiro os que casam no título, depois por edição.
List<SearchDoc> searchDocs(List<SearchDoc> docs, String query) {
  final terms = _termsOf(query);
  if (terms.isEmpty) return const [];
  final results = docs
      .where(
        (doc) => matchesQuery(
          query: query,
          title: doc.title,
          plainText: doc.plainText,
        ),
      )
      .toList();
  results.sort((a, b) {
    final rankCompare = _titleRank(a, terms).compareTo(_titleRank(b, terms));
    if (rankCompare != 0) return rankCompare;
    final updatedCompare = b.updatedAt.compareTo(a.updatedAt);
    if (updatedCompare != 0) return updatedCompare;
    return b.id.compareTo(a.id);
  });
  return results;
}
