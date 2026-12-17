import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/formatting/text_formatters.dart';

void main() {
  test('displayNoteTitle usa fallback para título vazio', () {
    expect(displayNoteTitle('  '), 'Sem título');
    expect(displayNoteTitle('  Compras  '), 'Compras');
  });

  test('excerptFromPlainText colapsa espaços e remove objeto de imagem', () {
    expect(
      excerptFromPlainText('  Linha 1\n\n\uFFFC  linha   2  '),
      'Linha 1 linha 2',
    );
  });

  test('excerptFromPlainText devolve texto vazio quando não há conteúdo', () {
    expect(excerptFromPlainText('  \n\uFFFC '), '');
  });

  test('excerptFromPlainText trunca em limite de palavra e adiciona reticências', () {
    final text = List.generate(60, (i) => 'palavra$i').join(' ');

    final excerpt = excerptFromPlainText(text, maxLength: 40);

    expect(excerpt.endsWith('…'), isTrue);
    expect(excerpt.length, lessThanOrEqualTo(41));
    expect(excerpt.startsWith('palavra0 palavra1'), isTrue);
    expect(text.startsWith(excerpt.substring(0, excerpt.length - 1).trimRight()), isTrue);
  });

  test('excerptFromPlainText mantém texto curto intacto', () {
    expect(excerptFromPlainText('texto curto'), 'texto curto');
  });
}
