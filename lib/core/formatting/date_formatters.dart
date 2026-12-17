const List<String> _monthAbbreviations = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// Formata datas de notas de forma amigável em pt-BR:
/// `Hoje, 14:30`, `Ontem, 09:05`, `12 de mar` ou `05/03/2024`.
String formatNoteDate(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final today = DateTime(reference.year, reference.month, reference.day);
  final difference = today.difference(day).inDays;
  final time = '${_two(date.hour)}:${_two(date.minute)}';

  if (difference == 0) return 'Hoje, $time';
  if (difference == 1) return 'Ontem, $time';
  if (date.year == reference.year) {
    return '${date.day} de ${_monthAbbreviations[date.month - 1]}';
  }
  return '${_two(date.day)}/${_two(date.month)}/${date.year}';
}

/// Data e hora completas: `05/03/2024 às 09:05`.
String formatFullDateTime(DateTime date) {
  return '${_two(date.day)}/${_two(date.month)}/${date.year} '
      'às ${_two(date.hour)}:${_two(date.minute)}';
}
