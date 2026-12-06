import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/settings_controller.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/create/create_action.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Criar sheet (`spec.md` §5.5). [folder] preselects "Salvar em"
/// (e.g. the Space being viewed).
Future<void> showCreateSheet(
  BuildContext context, {
  CreateKind initialKind = CreateKind.note,
  String? folder,
}) async {
  final route = await showGlassSheet<String>(
    context,
    builder: (_) => CreateSheet(initialKind: initialKind, folder: folder),
  );
  if (route != null && context.mounted) await context.push(route);
}

/// Body of the Criar sheet. Pops with the route of the created entry.
class CreateSheet extends ConsumerStatefulWidget {
  const new({super.key, this.initialKind = CreateKind.note, this.folder});

  final CreateKind initialKind;
  final String? folder;

  @override
  ConsumerState<CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends ConsumerState<CreateSheet> {
  final _title = TextEditingController();
  late CreateKind _kind = widget.initialKind;
  List<FolderMeta> _folders = const [];
  String _folder = '';
  NoteSummary? _connect;
  String _color = linePalette[5];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _folder = widget.folder ?? '';
    _title.addListener(() => setState(() {}));
    unawaited(_loadFolders());
  }

  Future<void> _loadFolders() async {
    final service = await ref.read(vaultServiceProvider.future);
    final folders = await service.queries.allFolders();
    if (mounted) setState(() => _folders = folders);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  FolderMeta? _meta(String path) =>
      _folders.where((f) => f.path == path).firstOrNull;

  bool _isGraph(String path) {
    final type = _meta(path)?.type;
    return type == FolderType.space || type == FolderType.subspace;
  }

  /// Lines need a graph folder; fall back to the first Space.
  String? get _lineFolder {
    if (_isGraph(_folder)) return _folder;
    return _folders
        .where((f) => f.type == FolderType.space)
        .map((f) => f.path)
        .firstOrNull;
  }

  String get _folderLabel {
    if (_kind == CreateKind.line) {
      final folder = _lineFolder;
      return folder == null ? 'Crie um espaço antes' : _meta(folder)!.title;
    }
    if (_folder.isEmpty) {
      return _kind == CreateKind.space ? 'Raiz (novo espaço)' : 'Notas soltas';
    }
    return _meta(_folder)?.title ?? _folder.split('/').last;
  }

  bool get _canSubmit =>
      !_busy &&
      _title.text.trim().isNotEmpty &&
      (_kind != CreateKind.line || _lineFolder != null);

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final service = await ref.read(vaultServiceProvider.future);
      final route = await createEntry(
        service,
        CreateRequest(
          kind: _kind,
          title: _title.text,
          folder: _kind == CreateKind.line ? _lineFolder! : _folder,
          connectTo: _connect?.id,
          color: _color,
          layout: ref.read(settingsProvider).defaultLayout,
        ),
      );
      if (mounted) Navigator.of(context).pop(route);
    } on VaultException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _pickFolder() async {
    final options = <(String, String, int)>[
      if (_kind == CreateKind.space) ('', 'Raiz (novo espaço)', 0),
      if (_kind == CreateKind.note) ('', 'Notas soltas', 0),
      for (final f in _folders)
        if (_kind != CreateKind.line || _isGraph(f.path))
          (f.path, f.title, '/'.allMatches(f.path).length),
    ];
    final picked = await showGlassSheet<String>(
      context,
      builder: (context) => _FolderPicker(
        options: options,
        selected: _kind == CreateKind.line ? _lineFolder : _folder,
      ),
    );
    if (picked != null) setState(() => _folder = picked);
  }

  Future<void> _pickConnection() async {
    final picked = await showGlassSheet<NoteSummary>(
      context,
      builder: (context) => const _NotePicker(),
    );
    if (picked != null) setState(() => _connect = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: MetalSegmented<CreateKind>(
            values: CreateKind.values,
            selected: _kind,
            labelOf: (k) => k.label,
            onChanged: (k) => setState(() => _kind = k),
          ),
        ),
        const SizedBox(height: Space.lg),
        TextField(
          controller: _title,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          cursorColor: t.textPrimary,
          style: TypeScale.titleL.copyWith(color: t.textPrimary),
          decoration: InputDecoration.collapsed(
            hintText: switch (_kind) {
              CreateKind.note => 'Título da nota',
              CreateKind.space => 'Nome do espaço',
              CreateKind.line => 'Nome da line',
            },
            hintStyle: TypeScale.titleL.copyWith(color: t.textTertiary),
          ),
        ),
        const SizedBox(height: Space.lg),
        _PickerRow(
          icon: LucideIcons.folder,
          label: 'Salvar em',
          value: _folderLabel,
          onTap: _pickFolder,
        ),
        if (_kind == CreateKind.note)
          _PickerRow(
            icon: LucideIcons.link2,
            label: 'Conectar a',
            value: _connect?.title ?? 'Nenhuma',
            onTap: _pickConnection,
            onClear: _connect == null
                ? null
                : () => setState(() => _connect = null),
          ),
        if (_kind == CreateKind.line) ...[
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final hex in linePalette)
                Semantics(
                  button: true,
                  selected: hex == _color,
                  label: 'Cor $hex',
                  child: Pressable(
                    onTap: () => setState(() => _color = hex),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: hex == _color
                              ? t.textPrimary
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ColorDot(color: parseHexColor(hex)!, size: 20),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: Space.md),
          Text(
            _error!,
            style: TypeScale.caption.copyWith(color: const Color(0xFFE5484D)),
          ),
        ],
        const SizedBox(height: Space.xl),
        MetalButton(
          label: 'Criar ${_kind.label.toLowerCase()}',
          icon: LucideIcons.plus,
          expand: true,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }
}

class _PickerRow extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.borderSubtle)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: t.textTertiary),
              const SizedBox(width: Space.md),
              Text(
                label,
                style: TypeScale.body.copyWith(color: t.textSecondary),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TypeScale.body.copyWith(color: t.textPrimary),
                ),
              ),
              if (onClear != null)
                MetalIconButton(
                  icon: LucideIcons.x,
                  tooltip: 'Remover',
                  size: 32,
                  onPressed: onClear,
                )
              else
                Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderPicker extends StatelessWidget {
  const new({required this.options, required this.selected});

  final List<(String, String, int)> options;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Salvar em'),
          const SizedBox(height: Space.sm),
          if (options.isEmpty)
            const EmptyState(
              title: 'Nenhum espaço',
              message: 'Crie um espaço para guardar lines.',
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (path, title, depth) in options)
                  Pressable(
                    onTap: () => Navigator.of(context).pop(path),
                    child: Container(
                      height: 46,
                      padding: EdgeInsets.only(left: depth * Space.lg),
                      child: Row(
                        children: [
                          Icon(
                            depth == 0 && path.isNotEmpty
                                ? LucideIcons.waypoints
                                : LucideIcons.folder,
                            size: 16,
                            color: t.textTertiary,
                          ),
                          const SizedBox(width: Space.md),
                          Expanded(
                            child: Text(
                              title,
                              style: TypeScale.body.copyWith(
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                          if (path == selected)
                            Icon(
                              LucideIcons.check,
                              size: 16,
                              color: t.textPrimary,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotePicker extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_NotePicker> createState() => _NotePickerState();
}

class _NotePickerState extends ConsumerState<_NotePicker> {
  final _query = TextEditingController();
  List<NoteSummary> _results = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_search(''));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String text) async {
    final request = ++_request;
    final service = await ref.read(vaultServiceProvider.future);
    final results = await service.queries.suggestTitles(text, limit: 20);
    if (mounted && request == _request) setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchField(
            controller: _query,
            hint: 'Buscar nota',
            autofocus: true,
            onChanged: _search,
          ),
          const SizedBox(height: Space.sm),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, i) => NoteRow(
                title: _results[i].title,
                subtitle: _results[i].folder.isEmpty
                    ? 'Solta'
                    : _results[i].folder,
                shape: _results[i].shape ?? NodeShape.circle,
                color: _results[i].color,
                divider: i < _results.length - 1,
                onTap: () => Navigator.of(context).pop(_results[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
