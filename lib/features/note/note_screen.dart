import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/document_header.dart';
import 'package:lineable/features/common/note_picker.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/common/vault_action.dart';
import 'package:lineable/features/line/line_data.dart';
import 'package:lineable/features/note/format_bar.dart';
import 'package:lineable/features/note/markdown_controller.dart';
import 'package:lineable/features/note/note_session.dart';
import 'package:lineable/features/note/note_sheets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Note screen, "Documento" layout (`spec.md` §5.3): banner, icon, title,
/// property chips, live-preview body and connections. Always editable.
class NoteScreen extends ConsumerStatefulWidget {
  const new({required this.noteId, super.key, this.linePath});

  final String noteId;

  /// When opened from a Line: shows previous/next along it.
  final String? linePath;

  @override
  ConsumerState<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends ConsumerState<NoteScreen> {
  NoteSession? _session;
  VaultService? _service;
  String? _error;
  List<String> _crumbs = const [];
  final _title = TextEditingController();
  final _titleFocus = FocusNode();
  final _bodyFocus = FocusNode();
  List<NoteSummary> _suggestions = const [];
  String? _lastQuery;
  int _request = 0;
  bool _showAllProps = false;

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus) unawaited(_session?.setTitle(_title.text));
    });
    _bodyFocus.addListener(() => setState(() {}));
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final service = await ref.read(vaultServiceProvider.future);
      final path = await service.queries.pathOfNote(widget.noteId);
      if (path == null) {
        setState(() => _error = 'Nota "${widget.noteId}" não encontrada.');
        return;
      }
      final note = await service.repository.readNote(path);
      final crumbs = <String>[];
      final parts = note.meta.folder.split('/').where((p) => p.isNotEmpty);
      var prefix = '';
      for (final part in parts) {
        prefix = prefix.isEmpty ? part : '$prefix/$part';
        crumbs.add((await service.queries.folder(prefix))?.title ?? part);
      }
      if (!mounted) return;
      final session = NoteSession(
        repository: service.repository,
        path: path,
        note: note,
      )..addListener(() => setState(() {}));
      session.body.addListener(_onBodyChanged);
      _title.text = note.meta.title;
      setState(() {
        _service = service;
        _session = session;
        _crumbs = crumbs.isEmpty ? const ['Notas soltas'] : crumbs;
      });
    } on Exception catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _onBodyChanged() {
    final query = _session?.body.wikiQuery;
    if (query == _lastQuery) return;
    _lastQuery = query;
    if (query == null) {
      setState(() => _suggestions = const []);
      return;
    }
    final request = ++_request;
    unawaited(
      _service!.queries.suggestTitles(query).then((results) {
        if (!mounted || request != _request) return;
        setState(
          () => _suggestions = [
            for (final r in results)
              if (r.id != _session!.meta.id) r,
          ],
        );
      }),
    );
  }

  @override
  void dispose() {
    final session = _session;
    if (session != null) {
      unawaited(session.setTitle(_title.text));
      session.dispose();
    }
    _title.dispose();
    _titleFocus.dispose();
    _bodyFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- actions

  Future<void> _guard(Future<void> Function() action) =>
      runVaultAction(context, action);

  Future<void> _editIcon() => _guard(_editIconImpl);

  Future<void> _editIconImpl() async {
    final session = _session!;
    final value = await showTextSheet(
      context,
      title: 'Ícone',
      initial: session.meta.icon ?? '',
      hint: 'Um emoji, ex.: 🏮',
      removeLabel: session.meta.icon == null ? null : 'Remover',
    );
    if (value == null) return;
    await (value.isEmpty
        ? session.updateMeta(remove: {'icon'})
        : session.updateMeta(set: {'icon': value}));
  }

  Future<void> _addProperty() => _guard(_addPropertyImpl);

  Future<void> _addPropertyImpl() async {
    final result = await showPropertySheet(context);
    if (result == null) return;
    final (key, value) = result;
    final session = _session!;
    if (key == 'tags' || key == 'tag') {
      for (final tag in value.split(RegExp(r'[,\s]+'))) {
        await session.addTag(tag);
      }
    } else {
      await session.setProperty(key, parsePropertyValue(value));
    }
  }

  Future<void> _editProperty(String key, Object? current) =>
      _guard(() => _editPropertyImpl(key, current));

  Future<void> _editPropertyImpl(String key, Object? current) async {
    final value = await showTextSheet(
      context,
      title: key,
      initial: current?.toString() ?? '',
      removeLabel: 'Remover',
    );
    if (value == null) return;
    final session = _session!;
    await (value.isEmpty
        ? session.removeProperty(key)
        : session.setProperty(key, parsePropertyValue(value)));
  }

  Future<void> _connect() => _guard(_connectImpl);

  Future<void> _connectImpl() async {
    final session = _session!;
    final picked = await showGlassSheet<NoteSummary>(
      context,
      builder: (_) => NotePickerSheet(exclude: {session.meta.id}),
    );
    if (picked == null) return;
    await session.flush();
    await _service!.repository.connect(session.path, LinkRef(to: picked.id));
    await session.updateMeta();
  }

  Future<void> _pickBanner() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2400,
    );
    if (file == null) return;
    await _session!.setImage('banner', file.name, await file.readAsBytes());
  }

  Future<void> _more() => _guard(_moreImpl);

  Future<void> _moreImpl() async {
    final session = _session!;
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingRow(
            label: session.meta.banner == null
                ? 'Adicionar banner'
                : 'Trocar banner',
            trailing: const Icon(LucideIcons.image, size: 16),
            onTap: () => Navigator.of(context).pop('banner'),
          ),
          if (session.meta.banner != null)
            SettingRow(
              label: 'Remover banner',
              trailing: const Icon(LucideIcons.imageOff, size: 16),
              onTap: () => Navigator.of(context).pop('no-banner'),
            ),
          SettingRow(
            label: session.meta.properties['pinned'] == true
                ? 'Desafixar'
                : 'Fixar',
            trailing: Icon(
              session.meta.properties['pinned'] == true
                  ? LucideIcons.pinOff
                  : LucideIcons.pin,
              size: 16,
            ),
            onTap: () => Navigator.of(context).pop('pin'),
          ),
          SettingRow(
            label: 'Formato e cor do node',
            trailing: const Icon(LucideIcons.hexagon, size: 16),
            onTap: () => Navigator.of(context).pop('appearance'),
          ),
          SettingRow(
            label: 'Mover para a lixeira',
            divider: false,
            trailing: const Icon(
              LucideIcons.trash2,
              size: 16,
              color: Color(0xFFE5484D),
            ),
            onTap: () => Navigator.of(context).pop('delete'),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'banner':
        await _pickBanner();
      case 'no-banner':
        await session.updateMeta(remove: {'banner'});
      case 'pin':
        if (session.meta.properties['pinned'] == true) {
          await session.updateMeta(remove: {'pinned'});
        } else {
          await session.updateMeta(set: {'pinned': true});
        }
      case 'appearance':
        final result = await showAppearanceSheet(
          context,
          shape: session.meta.shape,
          color: session.meta.color,
        );
        if (result == null) return;
        await session.updateMeta(
          set: {
            if (result.shape != null) 'shape': result.shape!.key,
            if (result.color != null) 'color': result.color,
          },
          remove: {
            if (result.shape == null) 'shape',
            if (result.color == null) 'color',
          },
        );
      case 'delete':
        await _delete();
    }
  }

  Future<void> _delete() async {
    final session = _session!;
    // Stop autosave first so a pending flush cannot recreate the file.
    await session.close();
    if (!mounted) return;
    // The session is closed either way, so leave even if trashing failed
    // (the note is then still in the vault, with every edit saved).
    await trashWithUndo(
      context,
      _service!.repository,
      session.path,
      title: session.meta.title,
    );
    if (!mounted) return;
    _session = null;
    session.dispose();
    context.pop();
  }

  // ----------------------------------------------------------------- layout

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) {
      return LineableScaffold(
        body: _error == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _topBar(context, null),
                  Expanded(
                    child: EmptyState(title: 'Ops', message: _error!),
                  ),
                ],
              ),
      );
    }
    return SpaceThemeScope(
      path: session.meta.folder,
      child: Builder(builder: (context) => _loaded(context, session)),
    );
  }

  Widget _loaded(BuildContext context, NoteSession session) {
    final t = context.tokens;
    session.body.setPalette(
      MarkdownPalette(
        text: t.textPrimary,
        muted: t.textSecondary,
        marker: t.textTertiary,
        link: t.accent == LineableTokens.defaultAccent
            ? const Color(0xFF8EA4FF)
            : t.accent,
        codeBackground: t.surface2,
      ),
    );
    final meta = session.meta;
    final editing = _bodyFocus.hasFocus;
    return LineableScaffold(
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _header(context, meta)),
                    if (session.broken || session.saveError != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.screen,
                          0,
                          Space.screen,
                          Space.lg,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _StatusBanner(session: session),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.screen,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: TextField(
                          controller: session.body,
                          focusNode: _bodyFocus,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          cursorColor: t.textPrimary,
                          style: TypeScale.bodyL.copyWith(
                            color: t.textPrimary,
                            height: 1.6,
                            fontFamily: t.bodyFont,
                          ),
                          decoration: InputDecoration.collapsed(
                            hintText: 'Escreva… use [[ para ligar notas',
                            hintStyle: TypeScale.bodyL.copyWith(
                              color: t.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.screen,
                        Space.x3,
                        Space.screen,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _Connections(
                          path: session.path,
                          onAdd: _connect,
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: _topBar(context, session),
                ),
              ],
            ),
          ),
          if (!editing && widget.linePath != null)
            _LineNav(linePath: widget.linePath!, noteId: session.meta.id),
          if (editing)
            FormatBar(
              controller: session.body,
              suggestions: _suggestions,
              onDone: () => FocusScope.of(context).unfocus(),
            ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, NoteSession? session) {
    return Padding(
      padding: const EdgeInsets.all(Space.sm),
      child: GlassTopBar(
        title: session?.meta.title ?? '',
        subtitle: _crumbs.join('  ›  '),
        onBack: () => context.pop(),
        actions: [
          if (session != null)
            MetalIconButton(
              icon: LucideIcons.ellipsis,
              tooltip: 'Mais',
              onPressed: _more,
            ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, NoteMeta meta) {
    final t = context.tokens;
    final titleStyle = TypeScale.titleL.copyWith(
      fontSize: 30,
      height: 1.2,
      fontFamily: t.headingFont,
    );
    return DocumentHeader(
      banner: meta.banner,
      onIconTap: _editIcon,
      icon: meta.icon != null
          ? Text(meta.icon!, style: const TextStyle(fontSize: 26))
          : NodeShapeIcon(
              shape: meta.shape ?? NodeShape.circle,
              color: parseHexColor(meta.color) ?? const Color(0xFF1A1B1E),
              size: 20,
              filled: meta.color != null,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _title,
            focusNode: _titleFocus,
            readOnly: _session?.broken ?? false,
            maxLines: null,
            textInputAction: TextInputAction.done,
            cursorColor: t.textPrimary,
            style: titleStyle.copyWith(color: t.textPrimary),
            decoration: InputDecoration.collapsed(
              hintText: 'Sem título',
              hintStyle: titleStyle.copyWith(color: t.textTertiary),
            ),
            onSubmitted: (_) => _titleFocus.unfocus(),
          ),
          const SizedBox(height: Space.md),
          _properties(context, meta),
        ],
      ),
    );
  }

  Widget _properties(BuildContext context, NoteMeta meta) {
    final t = context.tokens;
    final chips = <Widget>[
      if (meta.date != null)
        MetalChip(
          label: meta.date!,
          height: 28,
          leading: Icon(LucideIcons.calendar, size: 12, color: t.textTertiary),
          onTap: () => _editProperty('date', meta.date),
        ),
      for (final tag in meta.tags)
        MetalChip(
          label: '#$tag',
          height: 28,
          onTap: () => _guard(() async {
            final value = await showTextSheet(
              context,
              title: 'Tag',
              initial: tag,
              removeLabel: 'Remover',
            );
            if (value == null) return;
            await _session!.removeTag(tag);
            if (value.isNotEmpty) await _session!.addTag(value);
          }),
        ),
      for (final entry in meta.properties.entries)
        MetalChip(
          label: '${entry.key}: ${_display(entry.value)}',
          height: 28,
          onTap: () => _editProperty(entry.key, entry.value),
        ),
    ];
    const collapsed = 4;
    final hidden = chips.length - collapsed;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (_showAllProps || hidden <= 0)
          ...chips
        else
          ...chips.take(collapsed),
        if (hidden > 0 && !_showAllProps)
          MetalChip(
            label: '+$hidden',
            height: 28,
            onTap: () => setState(() => _showAllProps = true),
          ),
        MetalChip(
          label: 'Propriedade',
          height: 28,
          leading: Icon(LucideIcons.plus, size: 12, color: t.textTertiary),
          onTap: _addProperty,
        ),
      ],
    );
  }

  static String _display(Object? value) => switch (value) {
    final List<Object?> list => list.join(', '),
    null => '—',
    _ => '$value',
  };
}

class _Connections extends ConsumerWidget {
  const new({required this.path, required this.onAdd});

  final String path;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final connections = ref.watch(connectionsProvider(path)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Conexões',
          trailing: MetalIconButton(
            icon: LucideIcons.plus,
            tooltip: 'Conectar nota',
            size: 34,
            onPressed: onAdd,
          ),
        ),
        const SizedBox(height: Space.sm),
        if (connections.isEmpty)
          Text(
            'Sem conexões. Use [[ no texto ou o botão +.',
            style: TypeScale.caption.copyWith(color: t.textTertiary),
          ),
        for (final c in connections)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: MetalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.md,
              ),
              semanticLabel: c.note.title,
              onTap: () => context.push(Routes.note(c.note.id)),
              child: Row(
                children: [
                  NodeShapeIcon(
                    shape: c.note.shape ?? NodeShape.circle,
                    color: parseHexColor(c.note.color) ?? t.textSecondary,
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text(
                      c.note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TypeScale.body.copyWith(color: t.textPrimary),
                    ),
                  ),
                  Text(
                    c.relation,
                    style: TypeScale.caption.copyWith(color: t.textTertiary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Previous/next along a Line, in its color (`spec.md` §5.3).
class _LineNav extends ConsumerWidget {
  const new({required this.linePath, required this.noteId});

  final String linePath;
  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = ref.watch(lineProvider(linePath)).value;
    if (line == null) return const SizedBox.shrink();
    final t = context.tokens;
    final notes = line.def.sort == 'date' ? byDate(line.notes) : line.notes;
    final i = notes.indexWhere((n) => n.id == noteId);
    if (i < 0) return const SizedBox.shrink();
    final color = parseHexColor(line.def.color) ?? t.accent;
    final prev = i > 0 ? notes[i - 1] : null;
    final next = i < notes.length - 1 ? notes[i + 1] : null;
    void go(NoteSummary note) =>
        context.pushReplacement(Routes.note(note.id, line: linePath));

    Widget side(NoteSummary? note, {required bool forward}) => Expanded(
      child: note == null
          ? const SizedBox()
          : Semantics(
              button: true,
              label: forward
                  ? 'Próxima: ${note.title}'
                  : 'Anterior: ${note.title}',
              child: Pressable(
                onTap: () => go(note),
                child: Row(
                  mainAxisAlignment: forward
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  children: [
                    if (!forward)
                      Icon(LucideIcons.chevronLeft, size: 16, color: color),
                    Flexible(
                      child: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TypeScale.caption.copyWith(color: t.textPrimary),
                      ),
                    ),
                    if (forward)
                      Icon(LucideIcons.chevronRight, size: 16, color: color),
                  ],
                ),
              ),
            ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.sm,
        0,
        Space.sm,
        MediaQuery.paddingOf(context).bottom + Space.sm,
      ),
      child: GlassSurface(
        radius: Radii.lg,
        shadow: false,
        edge: LinearGradient(
          colors: [color.withValues(alpha: 0.7), color.withValues(alpha: 0.2)],
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        child: Row(
          children: [
            side(prev, forward: false),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text(
                '${line.def.title} · ${i + 1}/${notes.length}',
                style: TypeScale.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            side(next, forward: true),
          ],
        ),
      ),
    );
  }
}

/// Warns about broken frontmatter and failed saves (with retry).
class _StatusBanner extends StatelessWidget {
  const new({required this.session});

  final NoteSession session;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final error = session.saveError;
    const danger = Color(0xFFE5484D);
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.1),
        border: Border.all(color: danger.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.triangleAlert, size: 18, color: danger),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              error != null
                  ? 'Não salvo: $error'
                  : 'Frontmatter inválido. O arquivo é editado como texto; '
                        'corrija o YAML entre --- para voltar às propriedades.',
              style: TypeScale.caption.copyWith(color: t.textPrimary),
            ),
          ),
          if (error != null)
            TextButton(
              onPressed: session.flush,
              child: const Text('Tentar de novo'),
            ),
        ],
      ),
    );
  }
}
