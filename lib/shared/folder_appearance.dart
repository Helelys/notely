import 'package:flutter/material.dart';

/// Ícone selecionável para uma pasta (chave persistida no banco).
class FolderIconOption {
  const FolderIconOption(this.key, this.icon, this.label);

  final String key;
  final IconData icon;
  final String label;
}

const List<FolderIconOption> folderIconOptions = [
  FolderIconOption('folder', Icons.folder_outlined, 'Pasta'),
  FolderIconOption('work', Icons.work_outline_rounded, 'Trabalho'),
  FolderIconOption('home', Icons.home_outlined, 'Casa'),
  FolderIconOption('star', Icons.star_outline_rounded, 'Favoritos'),
  FolderIconOption('school', Icons.school_outlined, 'Estudos'),
  FolderIconOption('book', Icons.menu_book_outlined, 'Leitura'),
  FolderIconOption('shopping', Icons.shopping_bag_outlined, 'Compras'),
  FolderIconOption('fitness', Icons.fitness_center_rounded, 'Saúde'),
  FolderIconOption('idea', Icons.lightbulb_outline_rounded, 'Ideias'),
  FolderIconOption('heart', Icons.favorite_border_rounded, 'Pessoal'),
  FolderIconOption('music', Icons.music_note_outlined, 'Música'),
  FolderIconOption('travel', Icons.flight_takeoff_rounded, 'Viagem'),
];

/// Resolve a chave persistida para o [IconData] correspondente.
IconData folderIconData(String? key) {
  for (final option in folderIconOptions) {
    if (option.key == key) return option.icon;
  }
  return Icons.folder_outlined;
}

/// Cor selecionável para uma pasta (ARGB persistido no banco).
class FolderColorOption {
  const FolderColorOption(this.name, this.value);

  final String name;
  final int value;
}

const List<FolderColorOption> folderColorOptions = [
  FolderColorOption('Azul', 0xFF1E88E5),
  FolderColorOption('Verde', 0xFF43A047),
  FolderColorOption('Laranja', 0xFFFB8C00),
  FolderColorOption('Vermelho', 0xFFE53935),
  FolderColorOption('Roxo', 0xFF8E24AA),
  FolderColorOption('Rosa', 0xFFD81B60),
  FolderColorOption('Verde-água', 0xFF00897B),
  FolderColorOption('Cinza', 0xFF757575),
];

/// Cor efetiva do ícone da pasta (padrão = cor primária do tema).
Color folderIconColor(int? color, ColorScheme colorScheme) {
  return color == null ? colorScheme.primary : Color(color);
}
