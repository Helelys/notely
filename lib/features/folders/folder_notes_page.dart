import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/domain/folder_tree.dart';
import '../../core/providers.dart';
import '../../shared/folder_appearance.dart';
import '../../shared/widgets/empty_state.dart';
import '../notes/widgets/note_list.dart';
import 'application/folder_actions.dart';
import 'application/folder_providers.dart';

enum _FolderDetailAction { edit, move, delete }

/// Lista as notas de uma pasta (incluindo subpastas) ou as notas sem pasta.
class FolderNotesPage extends ConsumerWidget {
  const FolderNotesPage({super.key, required this.folderId});

  final int? folderId;

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    Folder folder,
    _FolderDetailAction action,
  ) async {
    switch (action) {
      case _FolderDetailAction.edit:
        await editFolderFlow(context, ref, folder);
      case _FolderDetailAction.move:
        await moveFolderFlow(context, ref, folder);
      case _FolderDetailAction.delete:
        final deleted = await deleteFolderFlow(context, ref, folder);
        if (deleted && context.mounted) context.go('/folders');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncFolders = ref.watch(foldersProvider);
    final folder =
        folderId == null ? null : ref.watch(folderByIdProvider(folderId!));
    final notes = ref.watch(notesInFolderProvider(folderId));
    final title = folderId == null ? 'Sem pasta' : (folder?.name ?? 'Pasta');
    final newNoteRoute =
        folderId == null ? '/notes/new' : '/notes/new?folderId=$folderId';

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (folder != null)
            PopupMenuButton<_FolderDetailAction>(
              tooltip: 'Opções da pasta',
              onSelected: (action) =>
                  _handleAction(context, ref, folder, action),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _FolderDetailAction.edit,
                  child: _MenuRow(
                    icon: Icons.edit_outlined,
                    label: 'Editar pasta',
                  ),
                ),
                PopupMenuItem(
                  value: _FolderDetailAction.move,
                  child: _MenuRow(
                    icon: Icons.drive_file_move_outlined,
                    label: 'Mover pasta',
                  ),
                ),
                PopupMenuItem(
                  value: _FolderDetailAction.delete,
                  child: _MenuRow(
                    icon: Icons.delete_outline_rounded,
                    label: 'Excluir pasta',
                  ),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(newNoteRoute),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova nota'),
      ),
      body: asyncFolders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível carregar a pasta',
          description: 'Tente novamente em instantes.',
        ),
        data: (_) {
          if (folderId != null && folder == null) {
            return EmptyState(
              icon: Icons.folder_off_outlined,
              title: 'Pasta não encontrada',
              description: 'Ela pode ter sido excluída.',
              actionLabel: 'Ver pastas',
              actionIcon: Icons.folder_outlined,
              onAction: () => context.go('/folders'),
            );
          }
          final header = _FolderHeader(folder: folder, noteCount: notes.length);
          if (notes.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
              children: [
                header,
                const SizedBox(height: 48),
                EmptyState(
                  icon: folder == null
                      ? Icons.folder_off_outlined
                      : folderIconData(folder.icon),
                  title: 'Nenhuma nota aqui',
                  description: folderId == null
                      ? 'As notas sem pasta aparecem aqui.'
                      : 'Toque em "Nova nota" para adicionar uma nota nesta pasta.',
                ),
              ],
            );
          }
          return NoteList(
            notes: notes,
            header: header,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
          );
        },
      ),
    );
  }
}

class _FolderHeader extends ConsumerWidget {
  const _FolderHeader({required this.folder, required this.noteCount});

  final Folder? folder;
  final int noteCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final folder = this.folder;

    if (folder == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
        child: Row(
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                noteCount == 1
                    ? '1 nota sem pasta'
                    : '$noteCount notas sem pasta',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final iconColor = folderIconColor(folder.color, scheme);
    final folders = ref.watch(foldersProvider).value ?? const <Folder>[];
    final parentLabel = _parentPathLabel(folders, folder);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              folderIconData(folder.icon),
              color: iconColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (parentLabel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      parentLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Text(
                  folder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  noteCount == 1
                      ? '1 nota (incluindo subpastas)'
                      : '$noteCount notas (incluindo subpastas)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _parentPathLabel(List<Folder> folders, Folder folder) {
  final full = folderPathLabel(folders, folder.id);
  if (full.isEmpty) return '';
  final suffix = ' / ${folder.name}';
  if (full == folder.name) return '';
  return full.endsWith(suffix)
      ? full.substring(0, full.length - suffix.length)
      : full;
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}

