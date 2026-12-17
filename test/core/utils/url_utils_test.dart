import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/utils/url_utils.dart';

void main() {
  test('normalizeExternalUrl mantém esquemas conhecidos', () {
    expect(normalizeExternalUrl(' http://exemplo.com '), 'http://exemplo.com');
    expect(normalizeExternalUrl('https://exemplo.com'), 'https://exemplo.com');
    expect(normalizeExternalUrl('mailto:eu@exemplo.com'), 'mailto:eu@exemplo.com');
    expect(normalizeExternalUrl('TEL:+5511999999999'), 'TEL:+5511999999999');
  });

  test('normalizeExternalUrl adiciona https quando falta esquema', () {
    expect(normalizeExternalUrl('exemplo.com'), 'https://exemplo.com');
  });

  test('normalizeExternalUrl devolve vazio para entrada vazia', () {
    expect(normalizeExternalUrl('   '), '');
  });
}
