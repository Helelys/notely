import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'domain/note_sort.dart';
import 'models/app_settings.dart';
import 'models/note_summary.dart';
import 'repositories/attachment_cleaner.dart';
import 'repositories/folders_repository.dart';
import 'repositories/notes_repository.dart';
import 'repositories/settings_repository.dart';
import 'services/attachment_service.dart';

/// Banco SQLite do aplicativo. Sobrescrito nos testes por um banco em memória.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.defaults();
  ref.onDispose(database.close);
  return database;
});

/// Serviço de arquivos de anexos. Sobrescrito nos testes por uma pasta temporária.
final attachmentServiceProvider = Provider<AttachmentService>((ref) {
  return AttachmentService();
});

final attachmentCleanerProvider = Provider<AttachmentCleaner>((ref) {
  return AttachmentCleaner(
    ref.watch(appDatabaseProvider),
    ref.watch(attachmentServiceProvider),
  );
});

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(attachmentServiceProvider),
    ref.watch(attachmentCleanerProvider),
  );
});

final foldersRepositoryProvider = Provider<FoldersRepository>((ref) {
  return FoldersRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(attachmentCleanerProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider).settingsDao);
});

/// Preferências do usuário (tema, ordenação, barra de ferramentas).
final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watch();
});

/// Todas as pastas cadastradas (lista plana).
final foldersProvider = StreamProvider<List<Folder>>((ref) {
  return ref.watch(foldersRepositoryProvider).watchFolders();
});

/// Resumos de todas as notas, ordenados conforme a preferência do usuário.
final noteSummariesProvider = StreamProvider<List<NoteSummary>>((ref) {
  return ref.watch(notesRepositoryProvider).watchSummaries();
});

/// Documentos completos usados na busca.
final searchDocsProvider = StreamProvider<List<SearchDoc>>((ref) {
  return ref.watch(notesRepositoryProvider).watchSearchDocs();
});

/// Quantidade de imagens anexadas às notas.
final attachmentCountProvider = StreamProvider<int>((ref) {
  return ref.watch(appDatabaseProvider).notesDao.watchAttachmentCount();
});

/// Notas já ordenadas (notas fixadas primeiro, depois a ordenação escolhida).
final sortedNoteSummariesProvider = Provider<List<NoteSummary>>((ref) {
  final notes =
      ref.watch(noteSummariesProvider).value ?? const <NoteSummary>[];
  final sortOption = ref.watch(appSettingsProvider).value?.sortOption ??
      NoteSortOption.updatedDesc;
  return sortNoteSummaries(notes, sortOption);
});
