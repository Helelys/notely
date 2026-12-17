import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../core/services/attachment_service.dart';
import '../../../core/utils/delta_json_utils.dart';

/// Renderiza embeds de imagem do editor.
///
/// Imagens inseridas pelo app são guardadas como **nome de arquivo** dentro da
/// pasta privada de anexos e resolvidas por [AttachmentService.pathFor]. URLs e
/// caminhos externos continuam funcionando normalmente.
class LocalImageEmbedBuilder extends EmbedBuilder {
  const LocalImageEmbedBuilder({required this.attachmentService});

  final AttachmentService attachmentService;

  @override
  String get key => imageEmbedType;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final data = embedContext.node.value.data;
    final source = data is String ? data.trim() : '';
    return _EmbedImage(source: source, attachmentService: attachmentService);
  }
}

/// Placeholder exibido para embeds desconhecidos (ex.: vídeos), evitando que o
/// conteúdo seja perdido ao abrir a nota.
class UnknownEmbedBuilder extends EmbedBuilder {
  const UnknownEmbedBuilder();

  @override
  String get key => 'unknown';

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final type = embedContext.node.value.type;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.insert_drive_file_outlined,
          size: 18,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          'Conteúdo não suportado ($type)',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        ),
      ],
    );
  }
}

class _EmbedImage extends StatefulWidget {
  const _EmbedImage({required this.source, required this.attachmentService});

  final String source;
  final AttachmentService attachmentService;

  @override
  State<_EmbedImage> createState() => _EmbedImageState();
}

class _EmbedImageState extends State<_EmbedImage> {
  Future<String>? _localPathFuture;

  @override
  void initState() {
    super.initState();
    _resolveSource();
  }

  @override
  void didUpdateWidget(covariant _EmbedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) _resolveSource();
  }

  void _resolveSource() {
    final source = widget.source;
    _localPathFuture = isLocalAttachmentSource(source)
        ? widget.attachmentService.pathFor(source)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    if (source.isEmpty) return const _MissingImage();

    final future = _localPathFuture;
    if (future == null) return _buildExternal(source);

    return FutureBuilder<String>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const _MissingImage();
        final path = snapshot.data;
        if (path == null) {
          return const SizedBox(
            height: 120,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        return _buildFile(path);
      },
    );
  }

  Widget _buildFile(String path) {
    return Image.file(
      File(path),
      width: double.infinity,
      fit: BoxFit.fitWidth,
      errorBuilder: (context, error, stackTrace) => const _MissingImage(),
    );
  }

  Widget _buildExternal(String source) {
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return Image.network(
        source,
        width: double.infinity,
        fit: BoxFit.fitWidth,
        errorBuilder: (context, error, stackTrace) => const _MissingImage(),
      );
    }
    var path = source;
    if (path.startsWith('file://')) {
      path = Uri.parse(path).toFilePath();
    }
    final isFilePath = path.startsWith('/') ||
        RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(path);
    if (isFilePath) return _buildFile(path);
    return const _MissingImage();
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(height: 6),
          Text(
            'Imagem indisponível',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
