import 'package:flutter/material.dart';

/// Opção de cor de nota: fundo pastel no tema claro e acento forte para seleção.
class NoteColorOption {
  const NoteColorOption({
    required this.name,
    required this.value,
    required this.accent,
  });

  final String name;
  final int value;
  final int accent;
}

const List<NoteColorOption> noteColorOptions = [
  NoteColorOption(name: 'Vermelho', value: 0xFFFFE5E5, accent: 0xFFE53935),
  NoteColorOption(name: 'Laranja', value: 0xFFFFEBD6, accent: 0xFFFB8C00),
  NoteColorOption(name: 'Amarelo', value: 0xFFFFF6CC, accent: 0xFFF9A825),
  NoteColorOption(name: 'Verde', value: 0xFFE3F5E1, accent: 0xFF43A047),
  NoteColorOption(name: 'Verde-água', value: 0xFFDDF4F1, accent: 0xFF00897B),
  NoteColorOption(name: 'Azul', value: 0xFFE1EEFF, accent: 0xFF1E88E5),
  NoteColorOption(name: 'Roxo', value: 0xFFEDE4FF, accent: 0xFF8E24AA),
  NoteColorOption(name: 'Rosa', value: 0xFFFCE4F1, accent: 0xFFD81B60),
  NoteColorOption(name: 'Cinza', value: 0xFFECECEC, accent: 0xFF757575),
];

/// Opção de cor correspondente ao valor salvo no banco (ou `null`).
NoteColorOption? noteColorOptionFor(int? value) {
  if (value == null) return null;
  for (final option in noteColorOptions) {
    if (option.value == value) return option;
  }
  return null;
}

/// Fundo do cartão/área de nota conforme a cor salva e o brilho do tema.
Color noteCardBackground({int? color, required Brightness brightness}) {
  if (color == null) {
    return brightness == Brightness.dark
        ? const Color(0xFF20202A)
        : Colors.white;
  }
  final base = Color(color);
  if (brightness == Brightness.light) return base;
  return Color.alphaBlend(base.withValues(alpha: 0.20), const Color(0xFF1B1B24));
}
