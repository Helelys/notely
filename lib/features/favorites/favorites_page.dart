import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../notes/widgets/note_list.dart';

/// Aba Favoritos: lista apenas as notas marcadas com estrela.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncNotes = ref.watch(noteSummariesProvider);
    final favorites = ref
        .watch(sortedNoteSummariesProvider)
        .where((note) => note.isFavorite)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoritos'),
        actions: [
          IconButton(
            tooltip: 'Buscar',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: asyncNotes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível carregar as notas',
          description: 'Tente novamente em instantes.',
        ),
        data: (_) {
          if (favorites.isEmpty) {
            return const EmptyState(
              icon: Icons.star_outline_rounded,
              title: 'Nenhum favorito ainda',
              description:
                  'Toque na estrela de uma nota para encontrá-la rapidamente aqui.',
            );
          }
          return NoteList(notes: favorites);
        },
      ),
    );
  }
}
