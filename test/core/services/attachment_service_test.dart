import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notely/core/services/attachment_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late AttachmentService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('notely_attachments_test');
    service = AttachmentService(directoryProvider: () async => tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('importImage copia o arquivo e gera nome único com a extensão', () async {
    final source = File(p.join(tempDir.path, 'origem.PNG'));
    await source.writeAsBytes([1, 2, 3]);

    final firstName = await service.importImage(
      sourcePath: source.path,
      mimeType: 'image/png',
    );
    final secondName = await service.importImage(sourcePath: source.path);

    expect(firstName, endsWith('.png'));
    expect(secondName, endsWith('.png'));
    expect(firstName, isNot(secondName));
    expect(await service.exists(firstName), isTrue);
    expect(await service.exists(secondName), isTrue);
    expect(p.basename(firstName), firstName);
  });

  test('importImage usa o mimeType quando a extensão não é de imagem', () async {
    final source = File(p.join(tempDir.path, 'sem_extensao'));
    await source.writeAsBytes([1, 2, 3]);

    final named = await service.importImage(
      sourcePath: source.path,
      mimeType: 'image/webp',
    );
    final fallback = await service.importImage(sourcePath: source.path);

    expect(named, endsWith('.webp'));
    expect(fallback, endsWith('.jpg'));
  });

  test('duplicate copia o anexo e devolve o próprio nome se o arquivo não existir', () async {
    final source = File(p.join(tempDir.path, 'entrada.jpg'));
    await source.writeAsBytes([9, 9, 9]);
    final imported = await service.importImage(sourcePath: source.path);

    final copy = await service.duplicate(imported);
    final missing = await service.duplicate('inexistente.jpg');

    expect(copy, isNot(imported));
    expect(copy, endsWith('.jpg'));
    expect(await service.exists(copy), isTrue);
    expect(missing, 'inexistente.jpg');
  });

  test('delete remove o arquivo e listFileNames lista os presentes', () async {
    final source = File(p.join(tempDir.path, 'foto.jpg'));
    await source.writeAsBytes([1]);
    final imported = await service.importImage(sourcePath: source.path);

    expect(await service.listFileNames(), contains(imported));

    await service.delete(imported);
    await service.delete(imported);

    expect(await service.exists(imported), isFalse);
    expect(await service.listFileNames(), isNot(contains(imported)));
  });

  test('pathFor aponta para dentro da pasta de anexos', () async {
    final path = await service.pathFor('img.jpg');

    expect(p.dirname(path), tempDir.path);
  });
}
