import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/text_formatters.dart';
import '../../../core/models/note_summary.dart';
import '../../../core/providers.dart';
import '../../../shared/feedback.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/note_card.dart';
import '../../../shared/widgets/note_color_picker.dart';
import '../../folders/widgets/folder_picker_dialog.dart';

/// Executa uma ação do menu de uma nota (fixar, favoritar, mover, cor,
/// duplicar ou excluir), cuidando de diálogos, persistência e feedback.
Future<void> handleNoteAction({
  required BuildContext context,
  required WidgetRef ref,
  required NoteSummary note,
  required NoteAction action,
}) async {
  final notesRepository = ref.read(notesRepositoryProvider);
  final foldersRepository = ref.read(foldersRepositoryProvider);

  switch (action) {
    case NoteAction.togglePin:
      await notesRepository.setPinned(note.id, !note.isPinned);
    case NoteAction.toggleFavorite:
      await notesRepository.setFavorite(note.id, !note.isFavorite);
    case NoteAction.move:
      final folders = await foldersRepository.getAll();
      if (!context.mounted) return;
      final result = await showFolderPickerDialog(
        context,
        folders: folders,
        rootLabel: 'Sem pasta',
        selectedFolderId: note.folderId,
        title: 'Mover nota',
      );
      if (result == null || result.folderId == note.folderId) return;
      await notesRepository.moveToFolder([note.id], result.folderId);
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        result.folderId == null
            ? 'Nota movida para "Sem pasta".'
            : 'Nota movida de pasta.',
      );
    case NoteAction.changeColor:
      await showNoteColorPicker(
        context,
        selectedColor: note.color,
        onSelected: (color) {
          unawaited(notesRepository.setColor(note.id, color));
        },
      );
    case NoteAction.duplicate:
      final newId = await notesRepository.duplicateNote(note.id);
      if (!context.mounted || newId == null) return;
      showAppSnackBar(context, 'Nota duplicada.');
    case NoteAction.delete:
      final confirmed = await showConfirmDialog(
        context,
        title: 'Excluir nota',
        message:
            'Excluir "${displayNoteTitle(note.title)}"? Esta ação não pode ser desfeita.',
      );
      if (!confirmed) return;
      await notesRepository.deleteNotes([note.id]);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Nota excluída.');
  }
}
