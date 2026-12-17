import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/folder_tree.dart';
import '../../../core/models/note_summary.dart';
import '../../../core/providers.dart';

/// Árvore hierárquica de pastas, já ordenada por nome.
final folderTreeProvider = Provider<List<FolderNode>>((ref) {
  final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
  return buildFolderTree(folders);
});

/// Árvore de pastas "achatada" em pré-ordem (útil para listas identadas).
final flattenedFolderTreeProvider = Provider<List<FolderNode>>((ref) {
  return flattenFolderTree(ref.watch(folderTreeProvider));
});

/// Busca uma pasta pelo id dentro de uma lista plana.
Folder? findFolderById(List<Folder> folders, int? id) {
  if (id == null) return null;
  for (final folder in folders) {
    if (folder.id == id) return folder;
  }
  return null;
}

/// Pasta correspondente ao id informado (ou `null` se não existir).
final folderByIdProvider = Provider.family<Folder?, int>((ref, id) {
  final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
  return findFolderById(folders, id);
});

/// Caminho legível da pasta (ex.: `Trabalho / Projetos`); vazio para `null`.
final folderLabelProvider = Provider.family<String, int?>((ref, folderId) {
  if (folderId == null) return '';
  final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
  return folderPathLabel(folders, folderId);
});

/// Quantidade de notas em cada pasta, incluindo as notas das subpastas.
final folderNoteCountsProvider = Provider<Map<int, int>>((ref) {
  final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
  final notes = ref.watch(sortedNoteSummariesProvider);
  return countNotesByFolderSubtree(
    folders,
    notes.map((note) => note.folderId),
  );
});

/// Quantidade de notas sem pasta.
final unsortedNoteCountProvider = Provider<int>((ref) {
  final notes = ref.watch(sortedNoteSummariesProvider);
  return notes.where((note) => note.folderId == null).length;
});

/// Notas de uma pasta (incluindo subpastas) ou sem pasta, quando `null`.
final notesInFolderProvider =
    Provider.family<List<NoteSummary>, int?>((ref, folderId) {
  final notes = ref.watch(sortedNoteSummariesProvider);
  if (folderId == null) {
    return notes
        .where((note) => note.folderId == null)
        .toList(growable: false);
  }
  final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
  final subtree = folderSubtreeIds(folders, folderId);
  return notes
      .where((note) => note.folderId != null && subtree.contains(note.folderId))
      .toList(growable: false);
});
