import 'dart:convert';

/// Tipo usado pelo flutter_quill para imagens em bloco.
const String imageEmbedType = 'image';

/// Decodifica o delta armazenado no banco.
///
/// Retorna uma lista vazia quando o conteúdo está vazio ou inválido.
List<Map<String, dynamic>> decodeDeltaJson(String deltaJson) {
  if (deltaJson.trim().isEmpty) return [];
  try {
    final decoded = jsonDecode(deltaJson);
    if (decoded is! List) return [];
    return [
      for (final op in decoded)
        if (op is Map) Map<String, dynamic>.from(op),
    ];
  } on FormatException {
    return [];
  }
}

String encodeDeltaJson(List<Map<String, dynamic>> delta) => jsonEncode(delta);

/// Origens das imagens referenciadas no delta (`{"insert": {"image": "..."}}`).
List<String> referencedImageSources(List<Map<String, dynamic>> delta) {
  final sources = <String>[];
  for (final op in delta) {
    final insert = op['insert'];
    if (insert is Map && insert.containsKey(imageEmbedType)) {
      final value = insert[imageEmbedType];
      if (value is String && value.isNotEmpty) sources.add(value);
    }
  }
  return sources;
}

List<String> referencedImageSourcesFromJson(String deltaJson) {
  return referencedImageSources(decodeDeltaJson(deltaJson));
}

/// Verdadeiro quando a origem da imagem é um arquivo local da pasta de
/// anexos (nome simples), e não uma URL ou caminho absoluto.
bool isLocalAttachmentSource(String source) {
  final trimmed = source.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.contains('://')) return false;
  if (trimmed.startsWith('data:')) return false;
  if (trimmed.startsWith('file:')) return false;
  if (trimmed.contains('/') || trimmed.contains('\\')) return false;
  return true;
}

/// Reescreve as origens das imagens, mantendo os demais operadores intactos.
List<Map<String, dynamic>> rewriteImageSources(
  List<Map<String, dynamic>> delta,
  String Function(String source) transform,
) {
  return delta.map((op) {
    final insert = op['insert'];
    if (insert is Map && insert.containsKey(imageEmbedType)) {
      final rewrittenInsert = Map<String, dynamic>.from(insert);
      final source = '${rewrittenInsert[imageEmbedType]}';
      rewrittenInsert[imageEmbedType] = transform(source);
      return <String, dynamic>{...op, 'insert': rewrittenInsert};
    }
    return Map<String, dynamic>.from(op);
  }).toList();
}
