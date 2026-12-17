import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/note_summary.dart';
import '../../../shared/widgets/note_card.dart';
import '../../folders/application/folder_providers.dart';
import '../application/note_action_handler.dart';

/// Item de lista que liga um [NoteCard] ao editor e ao menu de ações.
class NoteListItem extends ConsumerWidget {
  const NoteListItem({
    super.key,
    required this.note,
    this.showFolderLabel = true,
  });

  final NoteSummary note;
  final bool showFolderLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folderLabel = note.folderId == null
        ? ''
        : ref.watch(folderLabelProvider(note.folderId));
    return NoteCard(
      note: note,
      folderLabel: folderLabel,
      showFolderLabel: showFolderLabel,
      onTap: () => context.push('/notes/${note.id}'),
      onAction: (action) => handleNoteAction(
        context: context,
        ref: ref,
        note: note,
        action: action,
      ),
    );
  }
}

/// Lista vertical de notas com espaçamento padrão e cabeçalho opcional.
class NoteList extends StatelessWidget {
  const NoteList({
    super.key,
    required this.notes,
    this.header,
    this.showFolderLabel = true,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 112),
  });

  final List<NoteSummary> notes;
  final Widget? header;
  final bool showFolderLabel;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final hasHeader = header != null;
    return ListView.builder(
      padding: padding,
      itemCount: notes.length + (hasHeader ? 1 : 0),
      itemBuilder: (context, index) {
        if (hasHeader) {
          if (index == 0) return header!;
          final note = notes[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NoteListItem(
              note: note,
              showFolderLabel: showFolderLabel,
            ),
          );
        }
        final note = notes[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: NoteListItem(note: note, showFolderLabel: showFolderLabel),
        );
      },
    );
  }
}
