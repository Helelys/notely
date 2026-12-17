/// Título exibido em cartões e cabeçalhos (fallback para notas sem título).
String displayNoteTitle(String title) {
  final trimmed = title.trim();
  return trimmed.isEmpty ? 'Sem título' : trimmed;
}

/// Gera um resumo de uma linha a partir do texto puro da nota.
String excerptFromPlainText(String plainText, {int maxLength = 220}) {
  final collapsed = plainText
      .replaceAll('\uFFFC', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (collapsed.isEmpty) return '';
  if (collapsed.length <= maxLength) return collapsed;

  var cut = collapsed.substring(0, maxLength);
  final lastSpace = cut.lastIndexOf(' ');
  if (lastSpace > maxLength * 0.6) {
    cut = cut.substring(0, lastSpace);
  }
  return '${cut.trimRight()}…';
}
