import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/folder_tree.dart';
import '../../../core/providers.dart';
import '../../../core/repositories/folders_repository.dart';
import '../../../shared/feedback.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../widgets/folder_editor_sheet.dart';
import '../widgets/folder_picker_dialog.dart';

String _joinPt(List<String> items) {
  if (items.length <= 1) return items.join();
  return '${items.sublist(0, items.length - 1).join(', ')} e ${items.last}';
}

/// Fluxo de criação de pasta: folha de edição + persistência.
Future<void> createFolderFlow(
  BuildContext context,
  WidgetRef ref, {
  int? parentId,
}) async {
  final repository = ref.read(foldersRepositoryProvider);
  final folders = await repository.getAll();
  if (!context.mounted) return;
  final result = await showFolderEditorSheet(
    context,
    folders: folders,
    initialParentId: parentId,
  );
  if (result == null) return;
  await repository.createFolder(
    name: result.name,
    parentId: result.parentId,
    color: result.color,
    icon: result.icon,
  );
  if (!context.mounted) return;
  showAppSnackBar(context, 'Pasta "${result.name}" criada.');
}

/// Fluxo de edição de pasta (nome, ícone e cor).
Future<void> editFolderFlow(
  BuildContext context,
  WidgetRef ref,
  Folder folder,
) async {
  final repository = ref.read(foldersRepositoryProvider);
  final folders = await repository.getAll();
  if (!context.mounted) return;
  final result = await showFolderEditorSheet(
    context,
    folders: folders,
    folder: folder,
  );
  if (result == null) return;
  await repository.renameFolder(folder.id, result.name);
  await repository.setFolderAppearance(
    folder.id,
    color: result.color,
    icon: result.icon,
  );
  if (!context.mounted) return;
  showAppSnackBar(context, 'Pasta atualizada.');
}

/// Fluxo de movimentação de pasta, impedindo ciclos na hierarquia.
Future<void> moveFolderFlow(
  BuildContext context,
  WidgetRef ref,
  Folder folder,
) async {
  final repository = ref.read(foldersRepositoryProvider);
  final folders = await repository.getAll();
  if (!context.mounted) return;
  final excluded = folderSubtreeIds(folders, folder.id);
  final result = await showFolderPickerDialog(
    context,
    folders: folders,
    rootLabel: 'Nenhuma (raiz)',
    selectedFolderId: folder.parentId,
    excludedFolderIds: excluded,
    title: 'Mover pasta',
  );
  if (result == null || result.folderId == folder.parentId) return;
  try {
    await repository.moveFolder(folder.id, result.folderId);
  } on FolderCycleException {
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      'Não é possível mover uma pasta para dentro de si mesma ou de uma subpasta.',
    );
    return;
  }
  if (!context.mounted) return;
  showAppSnackBar(context, 'Pasta movida.');
}

/// Exclui a pasta (com subpastas e notas) após confirmação detalhada.
///
/// Retorna `true` quando a exclusão foi concluída.
Future<bool> deleteFolderFlow(
  BuildContext context,
  WidgetRef ref,
  Folder folder,
) async {
  final repository = ref.read(foldersRepositoryProvider);
  final impact = await repository.deletionImpact(folder.id);
  if (!context.mounted) return false;
  final details = <String>[];
  if (impact.descendantFolderCount > 0) {
    final count = impact.descendantFolderCount;
    details.add('$count ${count == 1 ? 'subpasta' : 'subpastas'}');
  }
  if (impact.noteCount > 0) {
    final count = impact.noteCount;
    details.add('$count ${count == 1 ? 'nota' : 'notas'}');
  }
  final message = details.isEmpty
      ? 'Excluir a pasta "${folder.name}"? Esta ação não pode ser desfeita.'
      : 'Excluir a pasta "${folder.name}"? Também '
          '${details.length == 1 ? 'será excluída' : 'serão excluídas'} '
          '${_joinPt(details)}. Esta ação não pode ser desfeita.';
  final confirmed = await showConfirmDialog(
    context,
    title: 'Excluir pasta',
    message: message,
  );
  if (!confirmed) return false;
  await repository.deleteFolder(folder.id);
  if (!context.mounted) return true;
  showAppSnackBar(context, 'Pasta "${folder.name}" excluída.');
  return true;
}
