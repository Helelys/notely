import 'package:flutter/material.dart';

import '../note_colors.dart';

/// Abre a folha de seleção de cor da nota.
///
/// [onSelected] recebe `null` quando o usuário escolhe a cor padrão.
Future<void> showNoteColorPicker(
  BuildContext context, {
  required int? selectedColor,
  required ValueChanged<int?> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final scheme = theme.colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cor da nota',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 14,
                children: [
                  _ColorSwatch(
                    label: 'Padrão',
                    color: scheme.surface,
                    borderColor: scheme.outlineVariant,
                    icon: Icons.format_color_reset_outlined,
                    selected: selectedColor == null,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onSelected(null);
                    },
                  ),
                  for (final option in noteColorOptions)
                    _ColorSwatch(
                      label: option.name,
                      color: Color(option.value),
                      accent: Color(option.accent),
                      selected: selectedColor == option.value,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onSelected(option.value);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.accent,
    this.borderColor,
    this.icon,
  });

  final String label;
  final Color color;
  final Color? accent;
  final Color? borderColor;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlight = accent ?? scheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 58,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? highlight : (borderColor ?? scheme.outlineVariant),
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, size: 20, color: highlight)
                  : (icon != null
                      ? Icon(icon, size: 18, color: scheme.onSurfaceVariant)
                      : null),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
