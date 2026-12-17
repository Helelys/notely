import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formatting/text_formatters.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers.dart';
import '../../core/repositories/notes_repository.dart';
import '../../core/services/attachment_service.dart';
import '../../core/utils/delta_json_utils.dart';
import '../../core/utils/url_utils.dart';
import '../../shared/feedback.dart';
import '../../shared/note_colors.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/note_color_picker.dart';
import '../folders/application/folder_providers.dart';
import '../folders/widgets/folder_picker_dialog.dart';
import 'editor_styles.dart';
import 'widgets/editor_toolbar.dart';
import 'widgets/local_image_embed_builder.dart';

enum _EditorAction { move, color, delete }

/// Snapshot imutável do conteúdo da nota, usado nas gravações.
class _NoteSnapshot {
  const _NoteSnapshot({
    required this.title,
    required this.deltaJson,
    required this.plainText,
  });

  final String title;
  final String deltaJson;
  final String plainText;

  String get signature => '$title\u0000$deltaJson';

  bool get isEmpty =>
      title.isEmpty &&
      plainText.trim().isEmpty &&
      referencedImageSourcesFromJson(deltaJson).isEmpty;
}

/// Tela de criação/edição de notas com autosave debounced.
class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key, this.noteId, this.initialFolderId});

  /// Nota existente; `null` cria uma nova nota.
  final int? noteId;

  /// Pasta inicial de uma nova nota.
  final int? initialFolderId;

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}


class _EditorPageState extends ConsumerState<EditorPage>
    with WidgetsBindingObserver {
  static const Duration _autosaveDelay = Duration(milliseconds: 600);
  static const int _maxTitleLength = 120;

  late final NotesRepository _notesRepository;
  late final AttachmentService _attachmentService;

  final TextEditingController _titleController = TextEditingController();
  final FocusNode _editorFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  QuillController? _controller;
  Timer? _autosaveTimer;
  _NoteSnapshot? _queuedSnapshot;

  int? _noteId;
  int? _folderId;
  bool _isFavorite = false;
  bool _isPinned = false;
  int? _noteColor;

  bool _loading = true;
  bool _notFound = false;
  bool _deleted = false;
  bool _saving = false;
  bool _editorFocused = false;
  String _savedSignature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notesRepository = ref.read(notesRepositoryProvider);
    _attachmentService = ref.read(attachmentServiceProvider);
    _noteId = widget.noteId;
    _folderId = widget.initialFolderId;
    _titleController.addListener(_scheduleAutosave);
    _editorFocusNode.addListener(_onFocusChanged);
    unawaited(_loadNote());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _titleController.removeListener(_scheduleAutosave);
    _editorFocusNode.removeListener(_onFocusChanged);
    _autosaveTimer?.cancel();

    // Garante a gravação das alterações pendentes antes de descartar o
    // controller (o snapshot é capturado de forma síncrona).
    if (!_deleted && !_notFound) {
      final snapshot = _captureSnapshot();
      if (snapshot != null &&
          snapshot.signature != _savedSignature &&
          !(snapshot.isEmpty && _noteId == null)) {
        unawaited(_persist(snapshot));
      }
    }

    _controller?.removeListener(_onDocumentChanged);
    _controller?.dispose();
    _controller = null;
    _titleController.dispose();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(_saveNow());
    }
  }

  void _onFocusChanged() {
    final focused = _editorFocusNode.hasFocus;
    if (focused == _editorFocused || !mounted) return;
    setState(() => _editorFocused = focused);
  }

  Future<void> _loadNote() async {
    final id = widget.noteId;
    if (id == null) {
      _initController(Document());
      return;
    }
    try {
      final note = await _notesRepository.getNote(id);
      if (!mounted) return;
      if (note == null) {
        setState(() {
          _loading = false;
          _notFound = true;
        });
        return;
      }
      _titleController.text = note.title;
      _folderId = note.folderId;
      _isFavorite = note.isFavorite;
      _isPinned = note.isPinned;
      _noteColor = note.color;
      _initController(_documentFromJson(note.deltaJson));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _notFound = true;
      });
    }
  }

  /// Monta o documento a partir do delta salvo, tolerando conteúdo inválido.
  Document _documentFromJson(String deltaJson) {
    final ops = decodeDeltaJson(deltaJson);
    if (ops.isEmpty) return Document();
    final lastInsert = ops.last['insert'];
    final normalized = lastInsert is String && lastInsert.endsWith('\n')
        ? ops
        : <Map<String, dynamic>>[
            ...ops,
            <String, dynamic>{'insert': '\n'},
          ];
    try {
      return Document.fromJson(normalized);
    } catch (_) {
      return Document();
    }
  }

  void _initController(Document document) {
    final controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    );
    controller.addListener(_onDocumentChanged);
    if (!mounted) {
      controller.dispose();
      return;
    }
    setState(() {
      _controller = controller;
      _loading = false;
    });
    final snapshot = _captureSnapshot();
    if (snapshot != null) _savedSignature = snapshot.signature;
  }

  void _onDocumentChanged() {
    if (_loading) return;
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    if (_loading || _deleted || _notFound) return;
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(_autosaveDelay, () {
      _autosaveTimer = null;
      unawaited(_saveNow());
    });
  }

  /// Captura o estado atual do editor de forma síncrona.
  _NoteSnapshot? _captureSnapshot() {
    final controller = _controller;
    if (controller == null) return null;
    final document = controller.document;
    final deltaJson = encodeDeltaJson(
      document.toDelta().toJson().cast<Map<String, dynamic>>(),
    );
    return _NoteSnapshot(
      title: _titleController.text.trim(),
      deltaJson: deltaJson,
      plainText: document.toPlainText().trim(),
    );
  }

  Future<void> _saveNow() async {
    _autosaveTimer?.cancel();
    _autosaveTimer = null;
    if (_deleted || _notFound || _loading) return;
    final snapshot = _captureSnapshot();
    if (snapshot == null) return;
    await _persist(snapshot);
  }

  /// Grava o snapshot, serializando gravações concorrentes e mantendo apenas o
  /// mais recente na fila.
  Future<void> _persist(_NoteSnapshot snapshot) async {
    if (snapshot.signature == _savedSignature) return;
    if (snapshot.isEmpty && _noteId == null) return;
    if (_saving) {
      _queuedSnapshot = snapshot;
      return;
    }
    _saving = true;
    var current = snapshot;
    try {
      while (true) {
        await _writeSnapshot(current);
        _savedSignature = current.signature;
        final queued = _queuedSnapshot;
        _queuedSnapshot = null;
        if (queued == null || queued.signature == _savedSignature) break;
        current = queued;
      }
    } catch (_) {
      // Falhas de gravação são silenciosas: a próxima edição tenta novamente.
    } finally {
      _saving = false;
    }
  }

  Future<void> _writeSnapshot(_NoteSnapshot snapshot) async {
    var id = _noteId;
    if (id == null) {
      id = await _notesRepository.createNote(
        folderId: _folderId,
        title: snapshot.title,
        deltaJson: snapshot.deltaJson,
        plainText: snapshot.plainText,
        color: _noteColor,
      );
      _noteId = id;
    } else {
      await _notesRepository.updateContent(
        id,
        title: snapshot.title,
        deltaJson: snapshot.deltaJson,
        plainText: snapshot.plainText,
      );
    }
    await _notesRepository.syncAttachments(
      id,
      referencedImageSourcesFromJson(snapshot.deltaJson)
          .where(isLocalAttachmentSource),
    );
  }

  /// Garante que a nota exista no banco antes de uma ação da barra superior.
  Future<int?> _ensureNoteId() async {
    await _saveNow();
    return _noteId;
  }

  Future<void> _toggleFavorite() async {
    final id = await _ensureNoteId();
    if (id == null || !mounted) return;
    final next = !_isFavorite;
    await _notesRepository.setFavorite(id, next);
    if (!mounted) return;
    setState(() => _isFavorite = next);
  }

  Future<void> _togglePinned() async {
    final id = await _ensureNoteId();
    if (id == null || !mounted) return;
    final next = !_isPinned;
    await _notesRepository.setPinned(id, next);
    if (!mounted) return;
    setState(() => _isPinned = next);
  }

  Future<void> _changeColor() async {
    // Persiste o conteúdo pendente (criando a nota, se houver conteúdo), mas
    // não exige que a nota já exista: notas novas guardam a cor no estado e a
    // gravam junto com a criação.
    await _ensureNoteId();
    if (!mounted) return;
    await showNoteColorPicker(
      context,
      selectedColor: _noteColor,
      onSelected: (color) {
        unawaited(_applyColor(color));
      },
    );
  }

  /// Aplica a cor imediatamente na tela e persiste quando a nota já existe.
  Future<void> _applyColor(int? color) async {
    if (!mounted) return;
    final previous = _noteColor;
    setState(() => _noteColor = color);
    final id = _noteId;
    if (id == null) return;
    try {
      await _notesRepository.setColor(id, color);
    } catch (_) {
      if (!mounted) return;
      setState(() => _noteColor = previous);
      showAppSnackBar(context, 'Não foi possível salvar a cor da nota.');
    }
  }

  Future<void> _moveToFolder() async {
    final id = await _ensureNoteId();
    if (id == null || !mounted) return;
    final folders = await ref.read(foldersRepositoryProvider).getAll();
    if (!mounted) return;
    final result = await showFolderPickerDialog(
      context,
      folders: folders,
      rootLabel: 'Sem pasta',
      selectedFolderId: _folderId,
      title: 'Mover nota',
    );
    if (result == null || result.folderId == _folderId) return;
    await _notesRepository.moveToFolder([id], result.folderId);
    if (!mounted) return;
    setState(() => _folderId = result.folderId);
    showAppSnackBar(
      context,
      result.folderId == null
          ? 'Nota movida para "Sem pasta".'
          : 'Nota movida de pasta.',
    );
  }

  Future<void> _deleteNote() async {
    final id = _noteId;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Excluir nota',
      message: id == null
          ? 'Descartar esta nota? Esta ação não pode ser desfeita.'
          : 'Excluir "${displayNoteTitle(_titleController.text)}"? '
              'Esta ação não pode ser desfeita.',
    );
    if (!confirmed) return;

    _autosaveTimer?.cancel();
    _autosaveTimer = null;
    _deleted = true;
    if (id != null) {
      try {
        await _notesRepository.deleteNotes([id]);
      } catch (_) {
        _deleted = false;
        if (mounted) {
          showAppSnackBar(context, 'Não foi possível excluir a nota.');
        }
        return;
      }
      _noteId = null;
    }
    if (!mounted) return;
    showAppSnackBar(
      context,
      id == null ? 'Nota descartada.' : 'Nota excluída.',
    );
    _close();
  }

  Future<void> _onInsertImage() async {
    final controller = _controller;
    if (controller == null) return;

    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Não foi possível abrir a galeria.');
      }
      return;
    }
    if (picked == null) return;

    final String fileName;
    try {
      fileName = await _attachmentService.importImage(
        sourcePath: picked.path,
        mimeType: picked.mimeType,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Não foi possível salvar a imagem.');
      }
      return;
    }
    if (!mounted) return;

    final selection = controller.selection;
    final index =
        selection.isValid ? selection.end : controller.document.length - 1;
    controller.replaceText(index, 0, BlockEmbed.image(fileName), null);
    await _saveNow();
  }

  Future<void> _handleLaunchUrl(String url) async {
    final normalized = normalizeExternalUrl(url);
    final uri = normalized.isEmpty ? null : Uri.tryParse(normalized);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      showAppSnackBar(context, 'Não foi possível abrir o link.');
    }
  }

  void _handleAction(_EditorAction action) {
    switch (action) {
      case _EditorAction.move:
        unawaited(_moveToFolder());
      case _EditorAction.color:
        unawaited(_changeColor());
      case _EditorAction.delete:
        unawaited(_deleteNote());
    }
  }

  void _close() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final theme = Theme.of(context);
    // Sem cor personalizada, mantém a aparência padrão do tema atual.
    final noteBackground = _noteColor == null
        ? null
        : noteCardBackground(color: _noteColor, brightness: theme.brightness);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _saveNow();
        if (!mounted) return;
        _close();
      },
      child: Scaffold(
        backgroundColor: noteBackground,
        appBar: _buildAppBar(context, backgroundColor: noteBackground),
        body: _buildBody(context, settings),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context, {
    Color? backgroundColor,
  }) {
    final controller = _controller;
    final scheme = Theme.of(context).colorScheme;
    final folderLabel = ref.watch(folderLabelProvider(_folderId));
    return AppBar(
      backgroundColor: backgroundColor,
      titleSpacing: 4,
      title: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed:
              controller == null ? null : () => unawaited(_moveToFolder()),
          icon: const Icon(Icons.folder_outlined, size: 18),
          label: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Text(
              folderLabel.isEmpty ? 'Sem pasta' : folderLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
      actions: [
        if (controller != null) ...[
          IconButton(
            tooltip: _isFavorite ? 'Remover dos favoritos' : 'Favoritar',
            onPressed: () => unawaited(_toggleFavorite()),
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isFavorite ? const Color(0xFFF4B400) : null,
            ),
          ),
          IconButton(
            tooltip: _isPinned ? 'Desafixar' : 'Fixar',
            onPressed: () => unawaited(_togglePinned()),
            icon: Icon(
              _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            ),
          ),
          PopupMenuButton<_EditorAction>(
            tooltip: 'Mais opções',
            onSelected: _handleAction,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _EditorAction.color,
                child: _menuRow(Icons.palette_outlined, 'Cor da nota'),
              ),
              PopupMenuItem(
                value: _EditorAction.move,
                child: _menuRow(
                  Icons.drive_file_move_outlined,
                  'Mover para pasta',
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: _EditorAction.delete,
                child: _menuRow(
                  Icons.delete_outline_rounded,
                  'Excluir',
                  color: scheme.error,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _menuRow(IconData icon, String label, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Text(label, style: color == null ? null : TextStyle(color: color)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, AppSettings settings) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_notFound) {
      return EmptyState(
        icon: Icons.note_alt_outlined,
        title: 'Nota não encontrada',
        description: 'Ela pode ter sido excluída ou movida.',
        actionLabel: 'Voltar',
        actionIcon: Icons.arrow_back_rounded,
        onAction: _close,
      );
    }
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final showToolbar = settings.toolbarAlwaysVisible || _editorFocused;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: TextField(
            controller: _titleController,
            maxLength: _maxTitleLength,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            decoration: const InputDecoration(
              hintText: 'Título',
              border: InputBorder.none,
              counterText: '',
              isDense: true,
            ),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
        Expanded(
          child: QuillEditor(
            controller: controller,
            focusNode: _editorFocusNode,
            scrollController: _scrollController,
            config: QuillEditorConfig(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              placeholder: 'Comece a escrever...',
              expands: true,
              autoFocus: false,
              customStyles: buildEditorDefaultStyles(context),
              embedBuilders: [
                LocalImageEmbedBuilder(attachmentService: _attachmentService),
              ],
              unknownEmbedBuilder: const UnknownEmbedBuilder(),
              onLaunchUrl: (url) => unawaited(_handleLaunchUrl(url)),
            ),
          ),
        ),
        if (showToolbar)
          EditorToolbar(
            controller: controller,
            onInsertImage: () => unawaited(_onInsertImage()),
          ),
      ],
    );
  }
}
