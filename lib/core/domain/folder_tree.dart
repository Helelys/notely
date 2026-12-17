import '../database/app_database.dart';
import 'search_matcher.dart';

/// Nó da árvore de pastas, já ordenado e com profundidade calculada.
class FolderNode {
  const FolderNode({
    required this.folder,
    required this.children,
    required this.depth,
  });

  final Folder folder;
  final List<FolderNode> children;
  final int depth;

  bool get hasChildren => children.isNotEmpty;
}

int _compareFolders(Folder a, Folder b) {
  final byName = normalizeForSearch(a.name).compareTo(normalizeForSearch(b.name));
  if (byName != 0) return byName;
  return a.id.compareTo(b.id);
}

/// Retorna o pai efetivo da pasta, descartando referências inválidas ou ciclos.
int? _effectiveParentId(Folder folder, Map<int, Folder> byId) {
  final parentId = folder.parentId;
  if (parentId == null || parentId == folder.id || !byId.containsKey(parentId)) {
    return null;
  }
  final visited = <int>{folder.id};
  int? current = parentId;
  while (current != null) {
    if (visited.contains(current) || !byId.containsKey(current)) return null;
    visited.add(current);
    current = byId[current]!.parentId;
  }
  return parentId;
}

/// Monta a árvore hierárquica de pastas a partir da lista plana do banco.
List<FolderNode> buildFolderTree(List<Folder> folders) {
  final byId = {for (final folder in folders) folder.id: folder};
  final childrenByParent = <int?, List<Folder>>{};
  for (final folder in folders) {
    final parentId = _effectiveParentId(folder, byId);
    childrenByParent.putIfAbsent(parentId, () => []).add(folder);
  }

  List<FolderNode> build(int? parentId, int depth) {
    final children = [...?childrenByParent[parentId]]..sort(_compareFolders);
    return [
      for (final folder in children)
        FolderNode(
          folder: folder,
          depth: depth,
          children: build(folder.id, depth + 1),
        ),
    ];
  }

  return build(null, 0);
}

/// IDs de todas as subpastas (descendentes) de [folderId], sem incluir a própria.
Set<int> descendantFolderIds(List<Folder> folders, int folderId) {
  final childrenByParent = <int, List<int>>{};
  for (final folder in folders) {
    final parentId = folder.parentId;
    if (parentId != null && parentId != folder.id) {
      childrenByParent.putIfAbsent(parentId, () => []).add(folder.id);
    }
  }
  final result = <int>{};
  final stack = <int>[...?childrenByParent[folderId]];
  while (stack.isNotEmpty) {
    final id = stack.removeLast();
    if (id == folderId || !result.add(id)) continue;
    stack.addAll(childrenByParent[id] ?? const []);
  }
  return result;
}

/// A própria pasta seguida de todas as suas descendentes.
Set<int> folderSubtreeIds(List<Folder> folders, int folderId) {
  return {folderId, ...descendantFolderIds(folders, folderId)};
}

/// Impede mover uma pasta para dentro de si mesma ou de uma subpasta.
bool canMoveFolder(
  List<Folder> folders, {
  required int folderId,
  required int? newParentId,
}) {
  if (newParentId == null) return true;
  if (newParentId == folderId) return false;
  if (!folders.any((folder) => folder.id == newParentId)) return false;
  return !descendantFolderIds(folders, folderId).contains(newParentId);
}

/// Caminho da raiz até a pasta informada (vazio se a pasta não existir).
List<Folder> folderPath(List<Folder> folders, int folderId) {
  final byId = {for (final folder in folders) folder.id: folder};
  final path = <Folder>[];
  final visited = <int>{};
  Folder? current = byId[folderId];
  while (current != null && visited.add(current.id)) {
    path.insert(0, current);
    final parentId = current.parentId;
    current = parentId == null ? null : byId[parentId];
  }
  return path;
}

/// Rótulo do caminho, por exemplo `Trabalho / Projetos`.
String folderPathLabel(List<Folder> folders, int? folderId) {
  if (folderId == null) return '';
  return folderPath(folders, folderId).map((folder) => folder.name).join(' / ');
}

/// Conta as notas de cada pasta incluindo as notas das subpastas.
Map<int, int> countNotesByFolderSubtree(
  List<Folder> folders,
  Iterable<int?> noteFolderIds,
) {
  final direct = <int, int>{for (final folder in folders) folder.id: 0};
  for (final folderId in noteFolderIds) {
    if (folderId != null && direct.containsKey(folderId)) {
      direct[folderId] = direct[folderId]! + 1;
    }
  }
  final result = <int, int>{};
  for (final folder in folders) {
    var total = 0;
    for (final id in folderSubtreeIds(folders, folder.id)) {
      total += direct[id] ?? 0;
    }
    result[folder.id] = total;
  }
  return result;
}

/// Percorre a árvore em pré-ordem, produzindo uma lista plana com a
/// profundidade (`depth`) de cada pasta — útil para listas identadas na UI.
List<FolderNode> flattenFolderTree(List<FolderNode> nodes) {
  final result = <FolderNode>[];
  void visit(List<FolderNode> level) {
    for (final node in level) {
      result.add(node);
      visit(node.children);
    }
  }

  visit(nodes);
  return result;
}
