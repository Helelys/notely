import 'package:flutter/material.dart';

import '../../core/formatting/date_formatters.dart';
import '../../core/formatting/text_formatters.dart';
import '../../core/models/note_summary.dart';
import '../note_colors.dart';

/// Ações disponíveis no menu de uma nota.
enum NoteAction {
  togglePin,
  toggleFavorite,
  move,
  changeColor,
  duplicate,
  delete,
}

/// Cartão de nota usado em todas as listagens (Início, Pastas, Favoritos, Busca).
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onAction,
    this.folderLabel,
    this.showFolderLabel = true,
  });

  final NoteSummary note;
  final VoidCallback onTap;
  final ValueChanged<NoteAction> onAction;
  final String? folderLabel;
  final bool showFolderLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = noteCardBackground(
      color: note.color,
      brightness: theme.brightness,
    );
    final title = displayNoteTitle(note.title);
    final label = folderLabel?.trim() ?? '';
    final hasFolder = showFolderLabel && label.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (note.isPinned) ...[
                            Icon(
                              Icons.push_pin_rounded,
                              size: 15,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (note.isFavorite) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: Color(0xFFF9A825),
                            ),
                          ],
                        ],
                      ),
                      if (note.excerpt.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          note.excerpt.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (hasFolder) ...[
                            Icon(
                              Icons.folder_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            formatNoteDate(note.updatedAt),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _NoteMenuButton(note: note, onAction: onAction),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteMenuButton extends StatelessWidget {
  const _NoteMenuButton({required this.note, required this.onAction});

  final NoteSummary note;
  final ValueChanged<NoteAction> onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<NoteAction>(
      tooltip: 'Mais opções',
      padding: EdgeInsets.zero,
      icon: Icon(Icons.more_vert_rounded, color: scheme.onSurfaceVariant),
      onSelected: onAction,
      itemBuilder: (context) => [
        _item(
          context,
          value: NoteAction.togglePin,
          icon: note.isPinned
              ? Icons.push_pin_outlined
              : Icons.push_pin_rounded,
          label: note.isPinned ? 'Desafixar' : 'Fixar no topo',
        ),
        _item(
          context,
          value: NoteAction.toggleFavorite,
          icon: note.isFavorite
              ? Icons.star_outline_rounded
              : Icons.star_rounded,
          label: note.isFavorite
              ? 'Remover dos favoritos'
              : 'Adicionar aos favoritos',
        ),
        _item(
          context,
          value: NoteAction.move,
          icon: Icons.drive_file_move_outline,
          label: 'Mover para pasta',
        ),
        _item(
          context,
          value: NoteAction.changeColor,
          icon: Icons.palette_outlined,
          label: 'Cor da nota',
        ),
        _item(
          context,
          value: NoteAction.duplicate,
          icon: Icons.copy_outlined,
          label: 'Duplicar',
        ),
        const PopupMenuDivider(),
        _item(
          context,
          value: NoteAction.delete,
          icon: Icons.delete_outline_rounded,
          label: 'Excluir',
          color: Theme.of(context).colorScheme.error,
        ),
      ],
    );
  }

  PopupMenuItem<NoteAction> _item(
    BuildContext context, {
    required NoteAction value,
    required IconData icon,
    required String label,
    Color? color,
  }) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    return PopupMenuItem<NoteAction>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: effectiveColor),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: effectiveColor)),
        ],
      ),
    );
  }
}
