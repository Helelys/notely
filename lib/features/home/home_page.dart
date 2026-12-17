import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../notes/widgets/note_list.dart';

/// Aba Início: mostra as notas fixadas e as demais notas recentes.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncNotes = ref.watch(noteSummariesProvider);
    final notes = ref.watch(sortedNoteSummariesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.edit_note_rounded,
                size: 20,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Notely'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Buscar',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/notes/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova nota'),
      ),
      body: asyncNotes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível carregar as notas',
          description: 'Tente novamente em instantes.',
        ),
        data: (_) {
          if (notes.isEmpty) {
            return EmptyState(
              icon: Icons.edit_note_rounded,
              title: 'Nenhuma nota ainda',
              description:
                  'Toque em "Nova nota" para registrar sua primeira ideia.',
              actionLabel: 'Criar nota',
              onAction: () => context.push('/notes/new'),
            );
          }
          final pinned =
              notes.where((note) => note.isPinned).toList(growable: false);
          final others =
              notes.where((note) => !note.isPinned).toList(growable: false);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
            children: [
              if (pinned.isNotEmpty) ...[
                const _SectionTitle(
                  icon: Icons.push_pin_rounded,
                  label: 'Fixadas',
                ),
                const SizedBox(height: 8),
                for (final note in pinned)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NoteListItem(note: note),
                  ),
                const SizedBox(height: 8),
              ],
              if (others.isNotEmpty) ...[
                _SectionTitle(
                  icon: Icons.notes_rounded,
                  label: pinned.isEmpty ? 'Notas recentes' : 'Outras notas',
                ),
                const SizedBox(height: 8),
                for (final note in others)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NoteListItem(note: note),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
