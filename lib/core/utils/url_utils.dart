/// Normaliza URLs digitadas pelo usuário antes de abri-las externamente.
///
/// Mantém esquemas conhecidos (`http`, `https`, `mailto`, `tel`) e adiciona
/// `https://` quando o texto não possui esquema.
String normalizeExternalUrl(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  final lowered = trimmed.toLowerCase();
  if (lowered.startsWith('http://') ||
      lowered.startsWith('https://') ||
      lowered.startsWith('mailto:') ||
      lowered.startsWith('tel:')) {
    return trimmed;
  }
  return 'https://$trimmed';
}
