import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/app_settings.dart';
import '../../core/providers.dart';
import '../../shared/feedback.dart';

/// Aba Configurações: tema, ordenação, barra de ferramentas e manutenção.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _cleaning = false;

  Future<void> _pickSortOption(NoteSortOption current) async {
    final scheme = Theme.of(context).colorScheme;
    final selected = await showDialog<NoteSortOption>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Ordenar notas por'),
        children: [
          for (final option in NoteSortOption.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(option),
              child: Row(
                children: [
                  Icon(
                    option == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: option == current
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(option.label)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == current) return;
    await ref.read(settingsRepositoryProvider).setSortOption(selected);
    if (!mounted) return;
    showAppSnackBar(context, 'Ordenação: ${selected.label}');
  }

  Future<void> _cleanupOrphans() async {
    if (_cleaning) return;
    setState(() => _cleaning = true);
    var removed = 0;
    try {
      removed = await ref.read(attachmentCleanerProvider).cleanupOrphanFiles();
    } finally {
      if (mounted) setState(() => _cleaning = false);
    }
    if (!mounted) return;
    final suffix = removed == 1 ? 'arquivo removido' : 'arquivos removidos';
    showAppSnackBar(
      context,
      removed == 0
          ? 'Nenhum arquivo órfão encontrado.'
          : '$removed $suffix.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final attachmentCount =
        ref.watch(attachmentCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _SectionLabel('Aparência'),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Siga o sistema ou fixe o tema claro/escuro.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<AppThemeMode>(
                        showSelectedIcon: false,
                        expandedInsets: EdgeInsets.zero,
                        segments: [
                          for (final mode in AppThemeMode.values)
                            ButtonSegment(
                              value: mode,
                              label: Text(mode.label),
                            ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) {
                          ref
                              .read(settingsRepositoryProvider)
                              .setThemeMode(selection.first);
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 20),
                SwitchListTile(
                  title: const Text('Barra de formatação sempre visível'),
                  subtitle: const Text(
                    'Mantenha os botões de formatação fixos ao editar.',
                  ),
                  value: settings.toolbarAlwaysVisible,
                  onChanged: (value) {
                    ref
                        .read(settingsRepositoryProvider)
                        .setToolbarAlwaysVisible(value);
                  },
                ),
              ],
            ),
          ),
          const _SectionLabel('Notas'),
          _SectionCard(
            child: ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: const Text('Ordenação das notas'),
              subtitle: Text(settings.sortOption.label),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _pickSortOption(settings.sortOption),
            ),
          ),
          const _SectionLabel('Armazenamento'),
          _SectionCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: const Text('Imagens anexadas'),
                  subtitle: Text(
                    attachmentCount == 1
                        ? '1 imagem salva nas notas'
                        : '$attachmentCount imagens salvas nas notas',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined),
                  title: const Text('Limpar arquivos órfãos'),
                  subtitle: const Text(
                    'Remove imagens que não pertencem a nenhuma nota.',
                  ),
                  enabled: !_cleaning,
                  trailing: _cleaning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _cleanupOrphans,
                ),
              ],
            ),
          ),
          const _SectionLabel('Sobre'),
          _SectionCard(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.edit_note_rounded,
                    color: scheme.primary,
                  ),
                  title: const Text('Notely'),
                  subtitle: const Text('Versão 1.0.0 · 100% offline'),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Suas notas, pastas e imagens ficam salvas apenas neste '
                    'dispositivo, sem contas nem conexão com a internet.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
