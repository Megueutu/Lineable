import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/note_picker.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/common/vault_action.dart';
import 'package:lineable/features/create/create_action.dart';
import 'package:lineable/features/create/create_sheet.dart';
import 'package:lineable/features/folder/folder_widgets.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:lineable/features/note/note_sheets.dart';
import 'package:lineable/features/space/space_graph.dart';
import 'package:lineable/features/space/theme_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How a Space is shown.
enum SpaceView { graph, list }

/// Espaço (`spec.md` §5.2), also used for Sub-espaços. The graph view lands
/// with the graph engine; the list view shows the same children.
class SpaceScreen extends ConsumerWidget {
  const new({required this.spaceId, super.key, this.initialLine});

  /// Folder path of the Space.
  final String spaceId;

  /// Line id to focus on open ("Ver no grafo").
  final String? initialLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SpaceThemeScope(
    path: spaceId,
    child: _SpaceBody(path: spaceId, initialLine: initialLine),
  );
}

class _SpaceBody extends ConsumerStatefulWidget {
  const new({required this.path, this.initialLine});

  final String path;
  final String? initialLine;

  @override
  ConsumerState<_SpaceBody> createState() => _SpaceBodyState();
}

class _SpaceBodyState extends ConsumerState<_SpaceBody> {
  SpaceView _view = SpaceView.graph;
  ChildSort _sort = ChildSort.name;
  GraphController? _graph;
  GraphNode? _selected;
  late String? _pendingLine = widget.initialLine;

  void _onController(GraphController? c) {
    _graph = c;
    final pending = _pendingLine;
    if (c == null || pending == null) return;
    final index = c.scene.lines.indexWhere((l) => l.key == pending);
    if (index >= 0) {
      _pendingLine = null;
      c.focusedLine = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _addToLine(GraphNode node) async {
    final service = await ref.read(vaultServiceProvider.future);
    final data = await service.queries.graph(widget.path);
    final manual = [
      for (final l in data?.lines ?? const <ResolvedLine>[])
        if (l.def.mode == LineMode.manual) l.def,
    ];
    if (!mounted) return;
    if (manual.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crie uma line manual neste espaço.')),
      );
      return;
    }
    final line = await showGlassSheet<LineDef>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Adicionar à line'),
          for (final def in manual)
            SettingRow(
              label: def.title,
              trailing: def.nodes.contains(node.key)
                  ? const Icon(LucideIcons.check, size: 16)
                  : ColorDot(
                      color: parseHexColor(def.color) ?? context.tokens.accent,
                    ),
              onTap: () => Navigator.of(context).pop(def),
            ),
        ],
      ),
    );
    if (line == null || line.nodes.contains(node.key)) return;
    await service.repository.addToLine(line.path, node.key);
  }

  FolderActions get _actions => FolderActions(ref, widget.path);

  Future<void> _more(FolderMeta meta) =>
      runVaultAction(context, () => _moreImpl(meta));

  Future<void> _moreImpl(FolderMeta meta) async {
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, icon) in [
            ('theme', 'Tema do espaço', LucideIcons.palette),
            ('title', 'Renomear', LucideIcons.pencil),
            ('description', 'Editar descrição', LucideIcons.alignLeft),
            ('icon', 'Ícone', LucideIcons.smile),
            ('line', 'Nova line', LucideIcons.gitCommitHorizontal),
            ('trash', 'Mover para a lixeira', LucideIcons.trash2),
          ])
            SettingRow(
              label: label,
              trailing: Icon(icon, size: 16),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'theme':
        final yaml = await showThemeSheet(
          context,
          own: meta.theme,
          isSubspace: meta.type == FolderType.subspace,
        );
        if (yaml != null) await _actions.setTheme(yaml);
      case 'title':
        await _actions.editTitle(context, meta.title);
      case 'description':
        await _actions.editDescription(context, meta.description);
      case 'icon':
        await _actions.editIcon(context, meta.icon);
      case 'line':
        await showCreateSheet(
          context,
          initialKind: CreateKind.line,
          folder: widget.path,
        );
      case 'trash':
        await _trashSelf(meta);
    }
  }

  Future<void> _trashSelf(FolderMeta meta) async {
    final service = await ref.read(vaultServiceProvider.future);
    if (!mounted) return;
    final trashed = await trashWithUndo(
      context,
      service.repository,
      widget.path,
      title: meta.title,
      isFolder: true,
    );
    if (trashed && mounted) context.pop();
  }

  void _openNode(GraphNode node) {
    if (isFolderNode(node)) {
      final route = node.kind == NodeKind.static
          ? Routes.folder(node.path)
          : Routes.space(node.path);
      context.push(route).ignore();
    } else {
      context.push(Routes.note(node.key)).ignore();
    }
  }

  Future<void> _connectFrom(GraphNode node) async {
    final picked = await showGlassSheet<NoteSummary>(
      context,
      builder: (_) => NotePickerSheet(exclude: {node.key}),
    );
    if (picked == null) return;
    final service = await ref.read(vaultServiceProvider.future);
    await service.repository.connect(node.path, LinkRef(to: picked.id));
  }

  Future<void> _disconnectFrom(GraphNode node) async {
    final service = await ref.read(vaultServiceProvider.future);
    final note = await service.repository.readNote(node.path);
    if (!mounted) return;
    if (note.meta.links.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sem conexões de canvas. Links [[ ]] se editam no texto.',
          ),
        ),
      );
      return;
    }
    final target = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Desconectar de'),
          for (final link in note.meta.links)
            SettingRow(
              label: link.label == null
                  ? link.to
                  : '${link.to} · ${link.label}',
              trailing: const Icon(LucideIcons.unlink, size: 16),
              onTap: () => Navigator.of(context).pop(link.to),
            ),
        ],
      ),
    );
    if (target != null) {
      await service.repository.disconnect(node.path, target);
    }
  }

  Future<void> _nodeMenu(GraphNode node) =>
      runVaultAction(context, () => _nodeMenuImpl(node));

  Future<void> _nodeMenuImpl(GraphNode node) async {
    final isNote = node.kind == NodeKind.note;
    final action = await showGlassSheet<String>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(node.title),
          for (final (key, label, icon) in [
            ('open', 'Abrir', LucideIcons.arrowUpRight),
            if (isNote) ('connect', 'Conectar a…', LucideIcons.link2),
            if (isNote) ('disconnect', 'Desconectar…', LucideIcons.unlink),
            if (isNote) ('look', 'Formato e cor', LucideIcons.hexagon),
            if (isNote)
              ('line', 'Adicionar à line…', LucideIcons.gitCommitHorizontal),
            if (isNote) ('pin', 'Fixar / desafixar', LucideIcons.pin),
            ('trash', 'Mover para a lixeira', LucideIcons.trash2),
          ])
            SettingRow(
              label: label,
              trailing: Icon(icon, size: 16),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'open':
        _openNode(node);
      case 'connect':
        await _connectFrom(node);
      case 'disconnect':
        await _disconnectFrom(node);
      case 'line':
        await _addToLine(node);
      case 'pin':
        final service = await ref.read(vaultServiceProvider.future);
        final note = await service.repository.readNote(node.path);
        final pinned = note.meta.properties['pinned'] == true;
        await service.repository.updateNote(
          node.path,
          set: pinned ? const {} : const {'pinned': true},
          remove: pinned ? const {'pinned'} : const {},
        );
      case 'trash':
        final service = await ref.read(vaultServiceProvider.future);
        if (!mounted) return;
        await trashWithUndo(
          context,
          service.repository,
          node.path,
          title: node.title,
          isFolder: !isNote,
        );
      case 'look':
        final service = await ref.read(vaultServiceProvider.future);
        final note = await service.repository.readNote(node.path);
        if (!mounted) return;
        final result = await showAppearanceSheet(
          context,
          shape: note.meta.shape,
          color: note.meta.color,
        );
        if (result == null) return;
        await service.repository.updateNote(
          node.path,
          set: {
            if (result.shape != null) 'shape': result.shape!.key,
            if (result.color != null) 'color': result.color,
          },
          remove: {
            if (result.shape == null) 'shape',
            if (result.color == null) 'color',
          },
        );
    }
  }

  Future<void> _layoutMenu(FolderMeta meta) =>
      runVaultAction(context, () => _layoutMenuImpl(meta));

  Future<void> _layoutMenuImpl(FolderMeta meta) async {
    final choice = await showGlassSheet<Object>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Layout'),
          for (final (layout, label, icon) in [
            (GraphLayout.force, 'Força', LucideIcons.atom),
            (GraphLayout.tree, 'Árvore', LucideIcons.network),
            (GraphLayout.radial, 'Radial', LucideIcons.orbit),
          ])
            SettingRow(
              label: label,
              trailing: Icon(
                meta.layout == layout ? LucideIcons.check : icon,
                size: 16,
              ),
              onTap: () => Navigator.of(context).pop(layout),
            ),
          SettingRow(
            label: 'Reorganizar',
            divider: false,
            trailing: const Icon(LucideIcons.refreshCw, size: 16),
            onTap: () => Navigator.of(context).pop('reheat'),
          ),
        ],
      ),
    );
    if (choice is GraphLayout && choice != meta.layout) {
      await _actions.setLayout(choice);
    } else if (choice == 'reheat') {
      _graph?.engine.reheat();
    }
  }

  void _toggleLine(FolderChild line) {
    final c = _graph;
    if (c == null) return;
    final id = idOfNotePath(line.path);
    final index = c.scene.lines.indexWhere((l) => l.key == id);
    if (index < 0) return;
    setState(() => c.focusedLine = c.focusedLine == index ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final meta = ref.watch(folderProvider(widget.path)).value;
    final all = ref.watch(childrenProvider(widget.path)).value ?? const [];
    final lines = [
      for (final c in all)
        if (c.kind == 'line') c,
    ];
    final children = sortChildren([
      for (final c in all)
        if (c.kind != 'line') c,
    ], _sort);
    final crumbs = ref.watch(breadcrumbProvider(widget.path)).value ?? const [];
    return LineableScaffold(
      floating: _BottomBar(
        lines: lines,
        focused: _focusedLineId(),
        onLineTap: _view == SpaceView.graph ? _toggleLine : null,
        onLayout: meta == null || _view != SpaceView.graph
            ? null
            : () => _layoutMenu(meta),
        onCreate: () => showCreateSheet(context, folder: widget.path),
      ),
      body: Stack(
        children: [
          if (_view == SpaceView.list)
            _list(context, meta, children)
          else
            SpaceGraph(
              path: widget.path,
              onController: _onController,
              onNodeTap: (node) => setState(() => _selected = node),
              onBackgroundTap: () => setState(() => _selected = null),
              onNodeLongPress: (node, _) => _nodeMenu(node),
            ),
          if (_view == SpaceView.graph && _focusedLineId() != null)
            Positioned(
              left: Space.md,
              right: Space.md,
              top: MediaQuery.paddingOf(context).top + 76,
              child: _FocusCard(
                line: _graph!.scene.lines[_graph!.focusedLine!],
                title:
                    lines
                        .where((l) => idOfNotePath(l.path) == _focusedLineId())
                        .firstOrNull
                        ?.title ??
                    '',
                onTimeline: () {
                  final line = lines.firstWhere(
                    (l) => idOfNotePath(l.path) == _focusedLineId(),
                  );
                  context.push(Routes.line(line.path)).ignore();
                },
                onClose: () => setState(() => _graph?.focusedLine = null),
              ),
            ),
          if (_view == SpaceView.graph && _selected != null)
            Positioned(
              left: Space.md,
              right: Space.md,
              bottom: MediaQuery.paddingOf(context).bottom + 96,
              child: _NodeCard(
                node: _selected!,
                onOpen: () => _openNode(_selected!),
                onConnect: _selected!.kind == NodeKind.note
                    ? () => _connectFrom(_selected!)
                    : null,
                onClose: () => setState(() {
                  _selected = null;
                  _graph?.selected = null;
                }),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Padding(
              padding: const EdgeInsets.all(Space.sm),
              child: GlassTopBar(
                title: meta?.title ?? '',
                subtitle: [
                  'Espaços',
                  ...crumbs.map((c) => c.$2),
                ].take(crumbs.length).join('  ›  '),
                onBack: () => context.pop(),
                actions: [
                  MetalSegmented<SpaceView>(
                    values: SpaceView.values,
                    selected: _view,
                    iconOf: (v) => v == SpaceView.graph
                        ? LucideIcons.waypoints
                        : LucideIcons.list,
                    tooltipOf: (v) => v == SpaceView.graph ? 'Grafo' : 'Lista',
                    onChanged: (v) => setState(() => _view = v),
                  ),
                  if (meta != null)
                    MetalIconButton(
                      icon: LucideIcons.ellipsis,
                      tooltip: 'Mais',
                      onPressed: () => _more(meta),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _focusedLineId() {
    final c = _graph;
    final f = c?.focusedLine;
    return f == null ? null : c!.scene.lines[f].key;
  }

  Widget _list(
    BuildContext context,
    FolderMeta? meta,
    List<FolderChild> children,
  ) {
    final t = context.tokens;
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 92)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (meta != null && meta.description.isNotEmpty) ...[
                  Text(
                    meta.description,
                    style: TypeScale.body.copyWith(
                      color: t.textSecondary,
                      fontFamily: t.bodyFont,
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                ],
                SectionHeader(
                  '${children.length} itens',
                  trailing: ChoiceChips<ChildSort>(
                    values: ChildSort.values,
                    labelOf: (s) => s.label,
                    selected: _sort,
                    onSelected: (s) => setState(() => _sort = s),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (children.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              title: 'Espaço vazio',
              message: 'Crie notas, pastas e sub-espaços com o botão +.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            sliver: SliverList.builder(
              itemCount: children.length,
              itemBuilder: (context, i) => ChildRow(
                child: children[i],
                divider: i < children.length - 1,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 150)),
      ],
    );
  }
}

/// Floating bar: Line chips (tap = focus), layout and metal "+"
/// (`spec.md` §5.2).
class _BottomBar extends StatelessWidget {
  const new({
    required this.lines,
    required this.onCreate,
    this.focused,
    this.onLineTap,
    this.onLayout,
  });

  final List<FolderChild> lines;
  final String? focused;
  final ValueChanged<FolderChild>? onLineTap;
  final VoidCallback? onLayout;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: 26,
      padding: const EdgeInsets.all(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lines.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 160,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final line in lines) ...[
                      LineChip(
                        title: line.title,
                        color: line.color,
                        focused: idOfNotePath(line.path) == focused,
                        onTap: onLineTap == null
                            ? null
                            : () => onLineTap!(line),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ),
          if (onLayout != null)
            MetalIconButton(
              icon: LucideIcons.layoutGrid,
              tooltip: 'Layout',
              onPressed: onLayout,
            ),
          MetalIconButton(
            icon: LucideIcons.plus,
            tooltip: 'Criar',
            primary: true,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

/// "Foco: (Line) · n nodes" with Timeline and close (`spec.md` §5.2).
class _FocusCard extends StatelessWidget {
  const new({
    required this.line,
    required this.title,
    required this.onTimeline,
    required this.onClose,
  });

  final SceneLine line;
  final String title;
  final VoidCallback onTimeline;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GlassSurface(
      radius: Radii.lg,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(Space.md, 4, 4, 4),
      child: Row(
        children: [
          ColorDot(color: line.color, glow: true),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Foco: ',
                    style: TextStyle(color: t.textTertiary),
                  ),
                  TextSpan(text: title),
                  TextSpan(
                    text: ' · ${line.nodes.length} nodes',
                    style: TextStyle(color: t.textTertiary),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TypeScale.label.copyWith(color: t.textPrimary),
            ),
          ),
          MetalButton.secondary(
            label: 'Timeline',
            icon: LucideIcons.gitCommitVertical,
            height: 34,
            onPressed: onTimeline,
          ),
          MetalIconButton(
            icon: LucideIcons.x,
            tooltip: 'Sair do foco',
            size: 36,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Summary of the tapped node with quick actions.
class _NodeCard extends StatelessWidget {
  const new({
    required this.node,
    required this.onOpen,
    required this.onClose,
    this.onConnect,
  });

  final GraphNode node;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final VoidCallback? onConnect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final kind = switch (node.kind) {
      NodeKind.note => 'Nota',
      NodeKind.reference => 'Nota de outro espaço',
      NodeKind.subspace => 'Sub-espaço',
      NodeKind.static => 'Pasta',
    };
    return GlassSurface(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, 6, Space.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  kind,
                  style: TypeScale.caption.copyWith(color: t.textTertiary),
                ),
                Text(
                  node.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TypeScale.titleM.copyWith(
                    color: t.textPrimary,
                    fontFamily: t.headingFont,
                  ),
                ),
              ],
            ),
          ),
          if (onConnect != null)
            MetalIconButton(
              icon: LucideIcons.link2,
              tooltip: 'Conectar',
              onPressed: onConnect,
            ),
          MetalButton(label: 'Abrir', onPressed: onOpen, height: 38),
          MetalIconButton(
            icon: LucideIcons.x,
            tooltip: 'Fechar',
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
