import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/search_matcher.dart';
import '../../core/models/note_summary.dart';
import '../../core/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../notes/widgets/note_list.dart';

/// Busca offline em títulos e textos das notas.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    setState(() => _query = '');
  }

  String _resultsLabel(int count) {
    return count == 1 ? '1 nota encontrada' : '$count notas encontradas';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final asyncDocs = ref.watch(searchDocsProvider);
    final docs = asyncDocs.value ?? const <SearchDoc>[];
    final trimmed = _query.trim();
    final results =
        trimmed.isEmpty ? const <SearchDoc>[] : searchDocs(docs, trimmed);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Buscar em títulos e textos…',
            border: InputBorder.none,
            filled: false,
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clear,
                  ),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
      ),
      body: asyncDocs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível carregar as notas',
          description: 'Tente novamente em instantes.',
        ),
        data: (_) {
          if (trimmed.isEmpty) {
            return const EmptyState(
              icon: Icons.search_rounded,
              title: 'Busque suas notas',
              description:
                  'Digite palavras do título ou do texto para encontrar notas rapidamente.',
            );
          }
          if (results.isEmpty) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nada encontrado',
              description: 'Nenhuma nota corresponde a "$trimmed".',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _resultsLabel(results.length),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: NoteList(
                  notes: results
                      .map((doc) => doc.toSummary())
                      .toList(growable: false),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
