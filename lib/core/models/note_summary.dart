import 'package:drift/drift.dart';

import '../formatting/text_formatters.dart';

/// Resumo leve de uma nota, usado em listagens (não carrega o delta completo).
class NoteSummary {
  const NoteSummary({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.folderId,
    required this.isFavorite,
    required this.isPinned,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String excerpt;
  final int? folderId;
  final bool isFavorite;
  final bool isPinned;
  final int? color;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteSummary copyWith({
    int? id,
    String? title,
    String? excerpt,
    int? folderId,
    bool clearFolder = false,
    bool? isFavorite,
    bool? isPinned,
    int? color,
    bool clearColor = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteSummary(
      id: id ?? this.id,
      title: title ?? this.title,
      excerpt: excerpt ?? this.excerpt,
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      isFavorite: isFavorite ?? this.isFavorite,
      isPinned: isPinned ?? this.isPinned,
      color: clearColor ? null : (color ?? this.color),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Constrói o resumo a partir de uma linha de consulta personalizada.
  ///
  /// O Drift armazena `DateTime` como timestamp Unix em segundos (int) e
  /// booleanos como int (0/1), por isso a leitura explícita de int.
  factory NoteSummary.fromRow(QueryRow row) {
    return NoteSummary(
      id: row.read<int>('id'),
      title: row.read<String>('title'),
      excerpt: row.read<String?>('excerpt') ?? '',
      folderId: row.read<int?>('folder_id'),
      isFavorite: row.read<int>('is_favorite') != 0,
      isPinned: row.read<int>('is_pinned') != 0,
      color: row.read<int?>('color'),
      createdAt: _dateFromSeconds(row.read<int>('created_at')),
      updatedAt: _dateFromSeconds(row.read<int>('updated_at')),
    );
  }

  static DateTime _dateFromSeconds(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}

/// Documento completo (com texto puro integral) usado na busca.
class SearchDoc {
  const SearchDoc({
    required this.id,
    required this.title,
    required this.plainText,
    required this.folderId,
    required this.isFavorite,
    required this.isPinned,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String plainText;
  final int? folderId;
  final bool isFavorite;
  final bool isPinned;
  final int? color;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SearchDoc.fromRow(QueryRow row) {
    return SearchDoc(
      id: row.read<int>('id'),
      title: row.read<String>('title'),
      plainText: row.read<String?>('plain_text') ?? '',
      folderId: row.read<int?>('folder_id'),
      isFavorite: row.read<int>('is_favorite') != 0,
      isPinned: row.read<int>('is_pinned') != 0,
      color: row.read<int?>('color'),
      createdAt: NoteSummary._dateFromSeconds(row.read<int>('created_at')),
      updatedAt: NoteSummary._dateFromSeconds(row.read<int>('updated_at')),
    );
  }

  /// Converte o documento em resumo para reutilizar cartões e ações de lista.
  NoteSummary toSummary() {
    return NoteSummary(
      id: id,
      title: title,
      excerpt: excerptFromPlainText(plainText),
      folderId: folderId,
      isFavorite: isFavorite,
      isPinned: isPinned,
      color: color,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
