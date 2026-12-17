import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/database/app_database.dart';
import 'package:notely/core/domain/folder_tree.dart';

Folder _folder(int id, String name, {int? parentId}) {
  final now = DateTime(2024, 1, id);
  return Folder(
    id: id,
    name: name,
    parentId: parentId,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('buildFolderTree', () {
    test('monta a hierarquia ordenada por nome sem acentos', () {
      final folders = [
        _folder(1, 'Trabalho'),
        _folder(2, 'Álbuns'),
        _folder(3, 'Projetos', parentId: 1),
        _folder(4, 'Notas', parentId: 1),
        _folder(5, '2024', parentId: 3),
      ];

      final tree = buildFolderTree(folders);

      expect(tree.map((node) => node.folder.name), ['Álbuns', 'Trabalho']);
      expect(tree.first.depth, 0);
      final trabalho = tree.last;
      expect(trabalho.depth, 0);
      expect(trabalho.children.map((node) => node.folder.name), ['Notas', 'Projetos']);
      expect(trabalho.children.last.depth, 1);
      expect(trabalho.children.last.children.single.folder.name, '2024');
      expect(trabalho.children.last.children.single.depth, 2);
    });

    test('trata pai inexistente e ciclo como pasta raiz', () {
      final folders = [
        _folder(1, 'A', parentId: 99),
        _folder(2, 'B', parentId: 3),
        _folder(3, 'C', parentId: 2),
      ];

      final flat = flattenFolderTree(buildFolderTree(folders));

      expect(flat.every((node) => node.depth == 0), isTrue);
      expect(flat.map((node) => node.folder.id).toSet(), {1, 2, 3});
    });
  });

  group('descendantFolderIds / folderSubtreeIds', () {
    final folders = [
      _folder(1, 'Raiz'),
      _folder(2, 'Filha', parentId: 1),
      _folder(3, 'Neta', parentId: 2),
      _folder(4, 'Outra'),
    ];

    test('retorna descendentes transitivos sem incluir a própria pasta', () {
      expect(descendantFolderIds(folders, 1), {2, 3});
      expect(descendantFolderIds(folders, 3), isEmpty);
    });

    test('subtree inclui a própria pasta', () {
      expect(folderSubtreeIds(folders, 1), {1, 2, 3});
      expect(folderSubtreeIds(folders, 4), {4});
    });
  });

  group('canMoveFolder', () {
    final folders = [
      _folder(1, 'Raiz'),
      _folder(2, 'Filha', parentId: 1),
      _folder(3, 'Neta', parentId: 2),
      _folder(4, 'Outra'),
    ];

    test('permite mover para a raiz e para pasta sem relação', () {
      expect(canMoveFolder(folders, folderId: 2, newParentId: null), isTrue);
      expect(canMoveFolder(folders, folderId: 2, newParentId: 4), isTrue);
    });

    test('impede mover para si mesma, para descendente ou para pasta inexistente', () {
      expect(canMoveFolder(folders, folderId: 2, newParentId: 2), isFalse);
      expect(canMoveFolder(folders, folderId: 1, newParentId: 3), isFalse);
      expect(canMoveFolder(folders, folderId: 2, newParentId: 42), isFalse);
    });
  });

  group('folderPathLabel', () {
    final folders = [
      _folder(1, 'Trabalho'),
      _folder(2, 'Projetos', parentId: 1),
      _folder(3, 'App', parentId: 2),
    ];

    test('junta o caminho da raiz até a pasta', () {
      expect(folderPathLabel(folders, 3), 'Trabalho / Projetos / App');
      expect(folderPathLabel(folders, 1), 'Trabalho');
    });

    test('retorna vazio para pasta nula ou inexistente', () {
      expect(folderPathLabel(folders, null), '');
      expect(folderPathLabel(folders, 99), '');
    });
  });

  test('countNotesByFolderSubtree soma notas das subpastas', () {
    final folders = [
      _folder(1, 'Raiz'),
      _folder(2, 'Filha', parentId: 1),
      _folder(3, 'Outra'),
    ];

    final counts = countNotesByFolderSubtree(
      folders,
      [1, 2, 2, 3, null, 99],
    );

    expect(counts, {1: 3, 2: 2, 3: 1});
  });
}
