import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const Set<String> _allowedImageExtensions = {
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
  '.bmp',
  '.heic',
  '.heif',
};

/// Gerencia os arquivos de imagem copiados para o armazenamento privado do app.
class AttachmentService {
  AttachmentService({this._directoryProvider});

  final Future<Directory> Function()? _directoryProvider;
  final Random _random = Random();

  Future<Directory>? _directoryFuture;

  /// Pasta de anexos (criada sob demanda).
  Future<Directory> directory() {
    final cached = _directoryFuture;
    if (cached != null) return cached;
    final future = _resolveDirectory();
    _directoryFuture = future;
    return future;
  }

  Future<Directory> _resolveDirectory() async {
    final provider = _directoryProvider ?? _defaultDirectoryProvider;
    final dir = await provider();
    await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> _defaultDirectoryProvider() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory(p.join(documents.path, 'attachments'));
  }

  Future<String> pathFor(String fileName) async {
    final dir = await directory();
    return p.join(dir.path, fileName);
  }

  Future<File> fileFor(String fileName) async => File(await pathFor(fileName));

  Future<bool> exists(String fileName) async {
    return (await fileFor(fileName)).exists();
  }

  /// Copia a imagem escolhida para a pasta de anexos e retorna o novo nome.
  Future<String> importImage({
    required String sourcePath,
    String? mimeType,
  }) async {
    final dir = await directory();
    final fileName = _uniqueName(_extensionOf(sourcePath, mimeType));
    final destination = File(p.join(dir.path, fileName));
    await destination.parent.create(recursive: true);
    await File(sourcePath).copy(destination.path);
    return fileName;
  }

  /// Duplica um anexo já armazenado (usado ao duplicar notas).
  ///
  /// Se o arquivo original não existir, retorna o próprio nome de origem.
  Future<String> duplicate(String sourceFileName) async {
    final dir = await directory();
    final source = File(p.join(dir.path, sourceFileName));
    if (!await source.exists()) return sourceFileName;
    final extension = p.extension(sourceFileName).toLowerCase();
    final fileName = _uniqueName(
      _allowedImageExtensions.contains(extension) ? extension : '.jpg',
    );
    await source.copy(p.join(dir.path, fileName));
    return fileName;
  }

  Future<void> delete(String fileName) async {
    final file = await fileFor(fileName);
    if (await file.exists()) await file.delete();
  }

  /// Nomes de todos os arquivos presentes na pasta de anexos.
  Future<Set<String>> listFileNames() async {
    final dir = await directory();
    if (!await dir.exists()) return const {};
    final result = <String>{};
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) result.add(p.basename(entity.path));
    }
    return result;
  }

  String _uniqueName(String extension) {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = _random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0');
    return 'img_${stamp}_$suffix$extension';
  }

  String _extensionOf(String sourcePath, String? mimeType) {
    final fromPath = p.extension(sourcePath).toLowerCase();
    if (_allowedImageExtensions.contains(fromPath)) return fromPath;
    return _extensionFromMime(mimeType) ?? '.jpg';
  }

  String? _extensionFromMime(String? mimeType) {
    switch (mimeType?.toLowerCase()) {
      case 'image/png':
        return '.png';
      case 'image/webp':
        return '.webp';
      case 'image/gif':
        return '.gif';
      case 'image/jpeg':
      case 'image/jpg':
        return '.jpg';
      default:
        return null;
    }
  }
}
