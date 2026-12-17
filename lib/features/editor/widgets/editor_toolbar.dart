import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

/// Cor de marca-texto aplicada pelo botão de destaque.
const String editorHighlightColor = '#fff59d';

/// Barra de formatação do editor (negrito, itálico, títulos, listas, etc.).
///
/// Os botões não são exportados pelo flutter_quill, por isso a barra é
/// construída aqui usando [QuillController.formatSelection].
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    super.key,
    required this.controller,
    required this.onInsertImage,
  });

  final QuillController controller;
  final VoidCallback onInsertImage;

  void _toggleInline(Attribute attribute) {
    final attributes = controller.getSelectionStyle().attributes;
    final active = attributes.containsKey(attribute.key);
    controller.formatSelection(
      active ? Attribute.clone(attribute, null) : attribute,
    );
  }

  void _cycleHeader(int? current) {
    final next = switch (current) {
      1 => 2,
      2 => 3,
      3 => null,
      _ => 1,
    };
    controller.formatSelection(
      next == null
          ? Attribute.clone(Attribute.header, null)
          : Attribute.clone(Attribute.header, next),
    );
  }

  void _toggleList(String value) {
    final attributes = controller.getSelectionStyle().attributes;
    final current = attributes[Attribute.list.key]?.value;
    controller.formatSelection(
      current == value
          ? Attribute.clone(Attribute.list, null)
          : Attribute.clone(Attribute.list, value),
    );
  }

  void _toggleHighlight(bool active) {
    controller.formatSelection(
      active
          ? Attribute.clone(Attribute.background, null)
          : Attribute.clone(Attribute.background, editorHighlightColor),
    );
  }

  String _headerLabel(Object? header) {
    if (header is int && header >= 1 && header <= 3) return 'H$header';
    return 'H';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 50,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final attributes = controller.getSelectionStyle().attributes;
                final header = attributes[Attribute.header.key]?.value;
                final list = attributes[Attribute.list.key]?.value;
                final highlightActive =
                    attributes.containsKey(Attribute.background.key);
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    _ToolbarIconButton(
                      icon: Icons.format_bold_rounded,
                      tooltip: 'Negrito',
                      selected: attributes.containsKey(Attribute.bold.key),
                      onPressed: () => _toggleInline(Attribute.bold),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.format_italic_rounded,
                      tooltip: 'Itálico',
                      selected: attributes.containsKey(Attribute.italic.key),
                      onPressed: () => _toggleInline(Attribute.italic),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.format_underlined_rounded,
                      tooltip: 'Sublinhado',
                      selected: attributes.containsKey(Attribute.underline.key),
                      onPressed: () => _toggleInline(Attribute.underline),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.strikethrough_s_rounded,
                      tooltip: 'Tachado',
                      selected:
                          attributes.containsKey(Attribute.strikeThrough.key),
                      onPressed: () => _toggleInline(Attribute.strikeThrough),
                    ),
                    const _ToolbarDivider(),
                    _ToolbarTextButton(
                      label: _headerLabel(header),
                      tooltip: 'Título (toque para alternar)',
                      selected: header != null,
                      onPressed: () =>
                          _cycleHeader(header is int ? header : null),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.format_list_bulleted_rounded,
                      tooltip: 'Lista com marcadores',
                      selected: list == 'bullet',
                      onPressed: () => _toggleList('bullet'),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.format_list_numbered_rounded,
                      tooltip: 'Lista numerada',
                      selected: list == 'ordered',
                      onPressed: () => _toggleList('ordered'),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.format_quote_rounded,
                      tooltip: 'Citação',
                      selected:
                          attributes.containsKey(Attribute.blockQuote.key),
                      onPressed: () => _toggleInline(Attribute.blockQuote),
                    ),
                    const _ToolbarDivider(),
                    _ToolbarIconButton(
                      icon: Icons.border_color_outlined,
                      tooltip: 'Marca-texto',
                      selected: highlightActive,
                      onPressed: () => _toggleHighlight(highlightActive),
                    ),
                    _ToolbarIconButton(
                      icon: Icons.image_outlined,
                      tooltip: 'Inserir imagem',
                      selected: false,
                      onPressed: onInsertImage,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        style: IconButton.styleFrom(
          backgroundColor:
              selected ? scheme.primaryContainer : Colors.transparent,
          foregroundColor:
              selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          minimumSize: const Size(40, 40),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class _ToolbarTextButton extends StatelessWidget {
  const _ToolbarTextButton({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: tooltip,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            backgroundColor:
                selected ? scheme.primaryContainer : Colors.transparent,
            foregroundColor:
                selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
            minimumSize: const Size(40, 40),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: VerticalDivider(
        width: 1,
        thickness: 1,
        color: scheme.outlineVariant.withValues(alpha: 0.7),
      ),
    );
  }
}
