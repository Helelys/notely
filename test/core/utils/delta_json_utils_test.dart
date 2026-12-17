import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/utils/delta_json_utils.dart';

void main() {
  group('decodeDeltaJson / encodeDeltaJson', () {
    test('faz ida e volta preservando operadores', () {
      final delta = [
        {'insert': 'Olá\n'},
        {
          'insert': {'image': 'img_1.jpg'},
        },
      ];

      final decoded = decodeDeltaJson(encodeDeltaJson(delta));

      expect(decoded, delta);
    });

    test('retorna vazio para conteúdo vazio, inválido ou não-lista', () {
      expect(decodeDeltaJson(''), isEmpty);
      expect(decodeDeltaJson('   '), isEmpty);
      expect(decodeDeltaJson('{não é json'), isEmpty);
      expect(decodeDeltaJson('{"insert": "texto"}'), isEmpty);
    });

    test('ignora operadores que não são mapas', () {
      expect(decodeDeltaJson('["texto", {"insert": "ok\\n"}]'), [
        {'insert': 'ok\n'},
      ]);
    });
  });

  group('referencedImageSources', () {
    test('extrai apenas nomes de imagens não vazios', () {
      final delta = [
        {'insert': 'texto'},
        {
          'insert': {'image': 'img_1.jpg'},
        },
        {
          'insert': {'image': ''},
        },
        {
          'insert': {'image': 'img_2.png'},
        },
        {
          'insert': {'video': 'x.mp4'},
        },
      ];

      expect(referencedImageSources(delta), ['img_1.jpg', 'img_2.png']);
    });

    test('lê a partir do JSON armazenado', () {
      final json = encodeDeltaJson([
        {
          'insert': {'image': 'img_9.webp'},
        },
      ]);

      expect(referencedImageSourcesFromJson(json), ['img_9.webp']);
    });
  });

  group('isLocalAttachmentSource', () {
    test('aceita nome de arquivo simples', () {
      expect(isLocalAttachmentSource('img_1.jpg'), isTrue);
    });

    test('rejeita URLs, data:, file:, caminhos e vazio', () {
      expect(isLocalAttachmentSource(''), isFalse);
      expect(isLocalAttachmentSource('   '), isFalse);
      expect(isLocalAttachmentSource('https://exemplo.com/a.jpg'), isFalse);
      expect(isLocalAttachmentSource('data:image/png;base64,AAA'), isFalse);
      expect(isLocalAttachmentSource('file:///a.jpg'), isFalse);
      expect(isLocalAttachmentSource('/tmp/img.jpg'), isFalse);
      expect(isLocalAttachmentSource(r'C:\imgs\img.jpg'), isFalse);
    });
  });

  test('rewriteImageSources troca origens e preserva o restante', () {
    final delta = [
      {'insert': 'Olá\n'},
      {
        'insert': {'image': 'antiga.jpg'},
        'attributes': {'align': 'center'},
      },
    ];

    final rewritten = rewriteImageSources(delta, (src) => 'nova_$src');

    expect(rewritten[0], {'insert': 'Olá\n'});
    expect(rewritten[1], {
      'insert': {'image': 'nova_antiga.jpg'},
      'attributes': {'align': 'center'},
    });
    expect(delta[1]['insert'], {'image': 'antiga.jpg'});
  });
}
