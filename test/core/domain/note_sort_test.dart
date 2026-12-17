import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/domain/note_sort.dart';
import 'package:notely/core/models/app_settings.dart';
import 'package:notely/core/models/note_summary.dart';

NoteSummary _note(
  int id, {
  String title = '',
  bool isPinned = false,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  return NoteSummary(
    id: id,
    title: title,
    excerpt: '',
    folderId: null,
    isFavorite: false,
    isPinned: isPinned,
    color: null,
    createdAt: createdAt ?? DateTime(2024, 1, id),
    updatedAt: updatedAt ?? DateTime(2024, 1, id),
  );
}

void main() {
  test('notas fixadas ficam sempre no topo', () {
    final notes = [
      _note(1, updatedAt: DateTime(2024, 12, 1)),
      _note(2, isPinned: true, updatedAt: DateTime(2024, 1, 1)),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.updatedDesc);

    expect(sorted.map((note) => note.id).toList(), [2, 1]);
  });

  test('updatedDesc ordena por edição mais recente', () {
    final notes = [
      _note(1, updatedAt: DateTime(2024, 1, 1)),
      _note(2, updatedAt: DateTime(2024, 3, 1)),
      _note(3, updatedAt: DateTime(2024, 2, 1)),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.updatedDesc);

    expect(sorted.map((note) => note.id).toList(), [2, 3, 1]);
  });

  test('updatedAsc ordena por edição mais antiga', () {
    final notes = [
      _note(1, updatedAt: DateTime(2024, 3, 1)),
      _note(2, updatedAt: DateTime(2024, 1, 1)),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.updatedAsc);

    expect(sorted.map((note) => note.id).toList(), [2, 1]);
  });

  test('createdDesc ordena por criação mais recente', () {
    final notes = [
      _note(1, createdAt: DateTime(2024, 1, 1)),
      _note(2, createdAt: DateTime(2024, 5, 1)),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.createdDesc);

    expect(sorted.map((note) => note.id).toList(), [2, 1]);
  });

  test('titleAsc ignora acentos e caixa', () {
    final notes = [
      _note(1, title: 'zebra'),
      _note(2, title: 'Árvore'),
      _note(3, title: 'banana'),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.titleAsc);

    expect(sorted.map((note) => note.title).toList(), ['Árvore', 'banana', 'zebra']);
  });

  test('desempata por edição mais recente e depois por id', () {
    final sameDate = DateTime(2024, 6, 1);
    final notes = [
      _note(1, title: 'Igual', updatedAt: sameDate),
      _note(2, title: 'Igual', updatedAt: sameDate),
      _note(3, title: 'Igual', updatedAt: DateTime(2024, 7, 1)),
    ];

    final sorted = sortNoteSummaries(notes, NoteSortOption.titleAsc);

    expect(sorted.map((note) => note.id).toList(), [3, 2, 1]);
  });
}
