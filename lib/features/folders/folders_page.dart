import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/folder_tree.dart';
import '../../core/providers.dart';
import '../../shared/folder_appearance.dart';
import '../../shared/widgets/empty_state.dart';
import 'application/folder_actions.dart';
import 'application/folder_providers.dart';

enum _FolderAction { subfolder, edit, move, delete }

/// Aba Pastas: árvore hierárquica de pastas com ações de gerenciamento.
class FoldersPage extends ConsumerWidget {
  const FoldersPage({super.key});

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    FolderNode node,
    _FolderAction action,
  ) async {
    final folder = node.folder;
    switch (action) {
      case _FolderAction.subfolder:
        await createFolderFlow(context, ref, parentId: folder.id);
      case _FolderAction.edit:
        await editFolderFlow(context, ref, folder);
      case _FolderAction.move:
        await moveFolderFlow(context, ref, folder);
      case _FolderAction.delete:
        await deleteFolderFlow(context, ref, folder);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncFolders = ref.watch(foldersProvider);
    final nodes = ref.watch(flattenedFolderTreeProvider);
    final counts = ref.watch(folderNoteCountsProvider);
    final unsortedCount = ref.watch(unsortedNoteCountProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pastas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => createFolderFlow(context, ref),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Nova pasta'),
      ),
      body: asyncFolders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível carregar as pastas',
          description: 'Tente novamente em instantes.',
        ),
        data: (_) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          children: [
            _UnsortedTile(
              count: unsortedCount,
              onTap: () => context.go('/folders/unsorted'),
            ),
            const SizedBox(height: 12),
            if (nodes.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: EmptyState(
                  icon: Icons.folder_outlined,
                  title: 'Nenhuma pasta criada',
                  description:
                      'Crie pastas para organizar suas notas por assunto.',
                  actionLabel: 'Criar pasta',
                  actionIcon: Icons.create_new_folder_outlined,
                  onAction: () => createFolderFlow(context, ref),
                ),
              )
            else
              for (final node in nodes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _FolderTile(
                    node: node,
                    count: counts[node.folder.id] ?? 0,
                    onAction: (action) =>
                        _handleAction(context, ref, node, action),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.node,
    required this.count,
    required this.onAction,
  });

  final FolderNode node;
  final int count;
  final ValueChanged<_FolderAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final folder = node.folder;
    final iconColor = folderIconColor(folder.color, scheme);

    return Padding(
      padding: EdgeInsets.only(left: node.depth * 18.0),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/folders/${folder.id}'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    folderIconData(folder.icon),
                    size: 20,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folder.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        count == 1 ? '1 nota' : '$count notas',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<_FolderAction>(
                  tooltip: 'Opções da pasta',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  onSelected: onAction,
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: _FolderAction.subfolder,
                      child: _MenuRow(
                        icon: Icons.create_new_folder_outlined,
                        label: 'Nova subpasta',
                      ),
                    ),
                    PopupMenuItem(
                      value: _FolderAction.edit,
                      child: _MenuRow(
                        icon: Icons.edit_outlined,
                        label: 'Editar pasta',
                      ),
                    ),
                    PopupMenuItem(
                      value: _FolderAction.move,
                      child: _MenuRow(
                        icon: Icons.drive_file_move_outlined,
                        label: 'Mover pasta',
                      ),
                    ),
                    PopupMenuItem(
                      value: _FolderAction.delete,
                      child: _MenuRow(
                        icon: Icons.delete_outline_rounded,
                        label: 'Excluir pasta',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnsortedTile extends StatelessWidget {
  const _UnsortedTile({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.folder_off_outlined,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sem pasta',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      count == 1 ? '1 nota' : '$count notas',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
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

