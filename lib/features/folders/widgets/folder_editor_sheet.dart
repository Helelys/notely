import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/folder_tree.dart';
import '../../../shared/folder_appearance.dart';
import 'folder_picker_dialog.dart';

/// Dados preenchidos na folha de criação/edição de pasta.
class FolderEditorResult {
  const FolderEditorResult({
    required this.name,
    required this.color,
    required this.icon,
    required this.parentId,
  });

  final String name;
  final int? color;
  final String? icon;

  /// Pasta pai escolhida na criação (`null` = raiz). Ignorado na edição.
  final int? parentId;
}

/// Abre a folha de criação/edição de pasta e retorna o resultado (ou `null`).
Future<FolderEditorResult?> showFolderEditorSheet(
  BuildContext context, {
  required List<Folder> folders,
  Folder? folder,
  int? initialParentId,
}) {
  return showModalBottomSheet<FolderEditorResult>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _FolderEditorSheet(
        folders: folders,
        folder: folder,
        initialParentId: initialParentId,
      ),
    ),
  );
}

class _FolderEditorSheet extends StatefulWidget {
  const _FolderEditorSheet({
    required this.folders,
    this.folder,
    this.initialParentId,
  });

  final List<Folder> folders;
  final Folder? folder;
  final int? initialParentId;

  @override
  State<_FolderEditorSheet> createState() => _FolderEditorSheetState();
}

class _FolderEditorSheetState extends State<_FolderEditorSheet> {
  late final TextEditingController _nameController;
  late int? _color;
  late String _icon;
  late int? _parentId;
  String? _error;

  bool get _isEditing => widget.folder != null;

  @override
  void initState() {
    super.initState();
    final folder = widget.folder;
    _nameController = TextEditingController(text: folder?.name ?? '');
    _color = folder?.color;
    _icon = folder?.icon ?? folderIconOptions.first.key;
    _parentId = widget.initialParentId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Informe um nome para a pasta.');
      return;
    }
    Navigator.of(context).pop(
      FolderEditorResult(
        name: name,
        color: _color,
        icon: _icon,
        parentId: _isEditing ? null : _parentId,
      ),
    );
  }

  Future<void> _pickParent() async {
    final folder = widget.folder;
    final excluded = folder == null
        ? const <int>{}
        : folderSubtreeIds(widget.folders, folder.id);
    final result = await showFolderPickerDialog(
      context,
      folders: widget.folders,
      rootLabel: 'Nenhuma (raiz)',
      selectedFolderId: _parentId,
      excludedFolderIds: excluded,
      title: 'Pasta pai',
    );
    if (!mounted || result == null) return;
    setState(() => _parentId = result.folderId);
  }

  String get _parentLabel {
    final label = folderPathLabel(widget.folders, _parentId);
    return label.isEmpty ? 'Nenhuma (raiz)' : label;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sectionStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant,
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Editar pasta' : 'Nova pasta',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: 'Nome da pasta',
                counterText: '',
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 16),
            Text('Ícone', style: sectionStyle),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: folderIconOptions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final option = folderIconOptions[index];
                  final selected = _icon == option.key;
                  return Tooltip(
                    message: option.label,
                    child: InkWell(
                      onTap: () => setState(() => _icon = option.key),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primaryContainer
                              : scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          option.icon,
                          size: 20,
                          color: selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text('Cor', style: sectionStyle),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _ColorDot(
                    color: null,
                    selected: _color == null,
                    onTap: () => setState(() => _color = null),
                  ),
                  for (final option in folderColorOptions)
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: _ColorDot(
                        color: Color(option.value),
                        selected: _color == option.value,
                        onTap: () => setState(() => _color = option.value),
                      ),
                    ),
                ],
              ),
            ),
            if (!_isEditing) ...[
              const SizedBox(height: 16),
              Text('Pasta pai', style: sectionStyle),
              const SizedBox(height: 10),
              InkWell(
                onTap: _pickParent,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _parentLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _submit,
                    child: Text(_isEditing ? 'Salvar' : 'Criar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color;
    final foreground = fill == null
        ? scheme.onSurfaceVariant
        : ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
            ? Colors.white
            : Colors.black87;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: fill ?? scheme.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? scheme.primary
                : (fill == null ? scheme.outlineVariant : Colors.transparent),
            width: selected ? 3 : 1,
          ),
        ),
        child: selected
            ? Icon(Icons.check_rounded, size: 18, color: foreground)
            : (fill == null
                ? Icon(
                    Icons.format_color_reset_outlined,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  )
                : null),
      ),
    );
  }
}

