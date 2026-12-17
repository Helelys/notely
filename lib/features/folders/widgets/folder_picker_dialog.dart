import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/folder_tree.dart';
import '../../../shared/folder_appearance.dart';

/// Resultado da seleção de pasta: `folderId` nulo significa "sem pasta"/raiz.
class FolderPickerResult {
  const FolderPickerResult(this.folderId);

  final int? folderId;
}

/// Abre um diálogo para escolher uma pasta de destino.
///
/// Pastas em [excludedFolderIds] (a própria pasta e suas descendentes, ao
/// mover uma pasta) não aparecem na lista.
Future<FolderPickerResult?> showFolderPickerDialog(
  BuildContext context, {
  required List<Folder> folders,
  required String rootLabel,
  int? selectedFolderId,
  Set<int> excludedFolderIds = const {},
  String title = 'Mover para',
}) {
  final visible = folders
      .where((folder) => !excludedFolderIds.contains(folder.id))
      .toList(growable: false);
  final nodes = flattenFolderTree(buildFolderTree(visible));

  return showDialog<FolderPickerResult>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final scheme = theme.colorScheme;
      return AlertDialog(
        title: Text(title),
        contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: ListView(
              shrinkWrap: true,
              children: [
                _PickerRow(
                  icon: Icons.folder_off_outlined,
                  iconColor: scheme.onSurfaceVariant,
                  label: rootLabel,
                  depth: 0,
                  selected: selectedFolderId == null,
                  onTap: () => Navigator.of(dialogContext)
                      .pop(const FolderPickerResult(null)),
                ),
                for (final node in nodes)
                  _PickerRow(
                    icon: folderIconData(node.folder.icon),
                    iconColor: folderIconColor(node.folder.color, scheme),
                    label: node.folder.name,
                    depth: node.depth + 1,
                    selected: selectedFolderId == node.folder.id,
                    onTap: () => Navigator.of(dialogContext)
                        .pop(FolderPickerResult(node.folder.id)),
                  ),
                if (nodes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Text(
                      'Nenhuma pasta disponível.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      );
    },
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.depth,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final int depth;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16 + depth * 20.0, 12, 16, 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_rounded, size: 20, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}
